#!/usr/bin/env python3
"""Bounded, evidence-based RadioID reconciliation outside the Live request path."""
import csv, datetime as dt, fcntl, ipaddress, json, os, re, sqlite3, subprocess, sys, tempfile, time, urllib.parse, urllib.request
from xml.etree import ElementTree as ET
from radioid_profiles import store_profile
from radioid_delta import save_locked, directory_lock, LOCK as CONTROL_LOCK
META=os.environ.get('XLX_RADIOID_META','/var/lib/xlx026-dmr-meta/metadata.json')
XML='/var/log/xlxd.xml'
CSV='/xlxd/users_db/users_base.csv'
DB='/xlxd/users_db/users.db'
ALIAS='/var/lib/xlx026-identity/radioid-aliases.json'
STATE='/var/lib/xlx026-identity/reconcile-state.json'
LOCK='/run/lock/xlx026-radioid-reconcile.lock'
CALL=re.compile(r'^[A-Z0-9]{3,8}$')

def load(path,default):
    try:
        with open(path) as f: return json.load(f)
    except (OSError,ValueError): return default

def atomic(path,obj):
    os.makedirs(os.path.dirname(path),exist_ok=True)
    fd,tmp=tempfile.mkstemp(dir=os.path.dirname(path),prefix='.radioid-')
    try:
        with os.fdopen(fd,'w') as f:
            json.dump(obj,f,ensure_ascii=False,separators=(',',':'));f.flush();os.fsync(f.fileno())
        os.chmod(tmp,0o644 if path==ALIAS else 0o600)
        os.replace(tmp,path)
    finally:
        if os.path.exists(tmp):os.unlink(tmp)

def candidates(meta,xml,now):
    by_ip={}
    for k,v in meta.get('devices',{}).items():
        if not isinstance(v,dict) or not str(k).isdigit() or not re.fullmatch(r'\d{7}',str(k)):continue
        ip=v.get('source_ip')
        try: ipaddress.ip_address(ip)
        except (ValueError,TypeError):continue
        try:seen=dt.datetime.fromisoformat(v['last_seen'].replace('Z','+00:00')).timestamp()
        except (KeyError,ValueError,TypeError):continue
        if seen>now+60 or now-seen>86400:continue
        by_ip.setdefault(ip,[]).append(str(k))
    # A shared NAT address cannot prove one numeric identity: skip it.
    unique={ip:ids[0] for ip,ids in by_ip.items() if len(set(ids))==1}
    out={}
    for fragment in re.findall(r'<NODE>.*?</NODE>',xml,re.S|re.I):
        try:node=ET.fromstring(fragment)
        except ET.ParseError:continue
        raw=(node.findtext('Callsign') or '').strip().upper()
        call=raw.split()[0] if raw else ''
        ip=(node.findtext('IP') or '').strip()
        proto=(node.findtext('Protocol') or '').upper()
        rid=unique.get(ip)
        if rid and CALL.fullmatch(call) and 'DMR' in proto:
            if call in out and out[call]!=rid:out[call]=None
            elif call not in out:out[call]=rid
    return {call:rid for call,rid in out.items() if rid}

def local_row(rid):
    with open(CSV,encoding='utf-8',errors='strict',newline='') as f:
        rows=[r for r in csv.reader(f) if len(r)>=7 and r[0].strip()==rid]
    return rows[0] if len(rows)==1 else None

def official(rid):
    qs=urllib.parse.urlencode({'id':rid,'id_sel':'=','page':1,'per_page':2})
    req=urllib.request.Request('https://radioid.net/api/users?'+qs,headers={
        'Accept':'application/json','User-Agent':'XLX026-Identity-Reconcile/1.0 (+https://xlx026.net)'})
    with urllib.request.urlopen(req,timeout=5) as resp:
        data=json.load(resp)
    matches=[r for r in data.get('results',[]) if str(r.get('radio_id',r.get('id','')))==rid]
    if len(matches)!=1:raise ValueError('RadioID ID ambiguous or missing')
    row=matches[0];call=str(row.get('callsign','')).strip().upper()
    if not CALL.fullmatch(call):raise ValueError('RadioID callsign invalid')
    return row,call

def safe_text(value):
    s=str(value or '').strip().replace('\n',' ').replace('\r',' ')
    return s if len(s)<=80 and ',' not in s else ''

POLICY='/var/lib/xlx-user-directory/radioid-local.db'


def manual_policy():
    """A missing patch registry means no decisions yet. An unreadable one is an error."""
    if not os.path.exists(POLICY):
        return {}, set(), set()
    with sqlite3.connect('file:'+POLICY+'?mode=ro',uri=True) as db:
        records = {str(c).upper(): str(i or '') for c,i in db.execute(
            'SELECT callsign,dmrid FROM local_records')}
        deleted = {(str(c).upper(),str(i or '')) for c,i in db.execute(
            'SELECT callsign,dmrid FROM local_deletions')}
    return records, set(records.values())-{''}, deleted


def protected(policy, call, rid):
    records, ids, deleted = policy
    return call in records or rid in ids or (call,'') in deleted or (call,rid) in deleted


def remove_manual_aliases(aliases, policy, dry):
    if not any(policy): return
    changed = False
    for old, item in list(aliases.items()):
        if not isinstance(item,dict): continue
        rid = str(item.get('id',''))
        if protected(policy,old,rid) or protected(policy,str(item.get('callsign','')),rid):
            del aliases[old]
            changed = True
    if changed and not dry: atomic(ALIAS, aliases)


def update_one(observed, rid, aliases, dry=False, verified=None):
    if protected(manual_policy(), observed, rid): return 'manual'
    row, current = verified if verified is not None else official(rid)
    with directory_lock(CONTROL_LOCK):
        policy = manual_policy()
        if protected(policy, observed, rid) or protected(policy, current, rid): return 'manual'
        return update_locked(observed,rid,aliases,dry,verified,row,current,policy)


def update_locked(observed,rid,aliases,dry,verified,row,current,policy):
    existing = local_row(rid)
    before = existing[1].strip().upper() if existing else None
    if before and protected(policy,before,rid): return 'manual'
    with sqlite3.connect('file:'+DB+'?mode=ro',uri=True) as db:
        found = db.execute('SELECT name,city_state FROM users WHERE callsign=?',(current,)).fetchone()
    update = before != current or not found
    if dry:
        return 'would_update_'+observed+'_to_'+current if update or current != observed else 'already_current'
    if update:
        save_locked(row, expected_old=before if before != current else None)
        with sqlite3.connect('file:'+DB+'?mode=ro',uri=True) as db:
            found = db.execute('SELECT name,city_state FROM users WHERE callsign=?',(current,)).fetchone()
    if not found:
        raise RuntimeError('verified SQL entry not visible')
    changed = False
    # Reassignment/second rename: revise previous aliases for this exact ID.
    old_calls = {key for key, value in aliases.items()
                 if isinstance(value,dict) and str(value.get('id'))==rid}
    old_calls.update(c for c in (before, observed) if c)
    if current in aliases:
        del aliases[current]
        changed = True
    old_calls.discard(current)
    if old_calls:
        # A different ID still registered with an old callsign makes a global alias unsafe.
        with open(CSV,encoding='utf-8',newline='') as source:
            in_use = {r[1].strip().upper() for r in csv.reader(source)
                      if len(r)>=2 and r[1].strip().upper() in old_calls and r[0].strip()!=rid}
        for call in old_calls:
            if call in in_use or protected(policy,call,rid):
                if call in aliases:
                    del aliases[call]
                    changed = True
                continue
            record = {'id':rid,'callsign':current,'name':found[0],'location':found[1]}
            if aliases.get(call) != record:
                aliases[call] = record
                changed = True
    if changed:
        atomic(ALIAS,aliases)
    if update or changed:
        store_profile(row)
    return 'updated_'+observed+'_to_'+current if update or changed else 'already_current'


def observed_calls(xml):
    """Recent transmitting identities first, then connected nodes; no IP guessing."""
    calls=[]
    fragments=re.findall(r'<STATION>.*?</STATION>',xml,re.S|re.I)[:200]
    fragments+=re.findall(r'<NODE>.*?</NODE>',xml,re.S|re.I)[:300]
    for fragment in fragments:
        # XLXD STATION has legacy tags with spaces, so it is not strict XML.
        match=re.search(r'<Callsign>\s*([^<]+)</Callsign>',fragment,re.I)
        call=match.group(1).strip().upper().split()[0] if match else ''
        if CALL.fullmatch(call) and re.search(r'\d',call) and not call.startswith(('XLX','XRF','REF','DCS','YSF','FCS')) and call not in calls:
            calls.append(call)
    return calls

def reconcile_new_calls(xml, now, state, dry=False):
    """One bounded lookup per tick, with outcome-specific retry after failure."""
    if now-float(state.get('_new_calls_last',0))<15:return 'rate_limited'
    outcomes=state.get('lookup_results',{})
    if not isinstance(outcomes,dict):outcomes={}
    # Bound the private state; legacy 24h attempt markers no longer mean success.
    outcomes={k:v for k,v in outcomes.items() if isinstance(v,dict) and now-float(v.get('attempt_at',0))<7*86400}
    outcomes=dict(sorted(outcomes.items(),key=lambda item:float(item[1].get('attempt_at',0)),reverse=True)[:1024])
    policy=manual_policy()
    with sqlite3.connect('file:'+DB+'?mode=ro',uri=True,timeout=3) as db:
        for call in observed_calls(xml):
            if protected(policy, call, ''):continue
            previous=outcomes.get(call,{})
            if now<float(previous.get('next_retry',0)):continue
            local=db.execute('SELECT name,city_state FROM users WHERE callsign=? LIMIT 1',(call,)).fetchone()
            unavailable={'','Não informado','Não informada','—','-'}
            if local and all(str(v or '').strip() not in unavailable for v in local) and previous.get('status') not in ('profile_failed','lookup_failed'):continue
            attempts=min(8,int(previous.get('attempts',0))+1)
            def finish(status,delay):
                if not dry:
                    outcomes[call]={'status':status,'attempt_at':now,'next_retry':now+delay,'attempts':attempts}
                    state['lookup_results']=outcomes
                    atomic(STATE,state)
                return status+'_'+call
            if not dry:
                state['_new_calls_last']=now
                finish('pending',60)
            try:
                query=urllib.parse.urlencode({'callsign':call,'callsign_sel':'=','page':1,'per_page':5})
                req=urllib.request.Request('https://radioid.net/api/users?'+query,headers={
                    'Accept':'application/json','User-Agent':'XLX026-Identity/1.1 (+https://xlx026.net)'})
                with urllib.request.urlopen(req,timeout=5) as response: data=json.load(response)
                rows=[r for r in data.get('results',[]) if isinstance(r,dict) and str(r.get('callsign','')).strip().upper()==call]
                if not rows:return finish('not_found',3600)
                if len(rows)!=1:return finish('ambiguous',900)
                row=rows[0];rid=str(row.get('radio_id',row.get('id','')))
                if not re.fullmatch(r'\d{7}',rid):return finish('invalid_id',900)
                values=[safe_text(row.get('fname') or row.get('name'))]+[safe_text(row.get(key)) for key in ('surname','city','state','country')]
                if not (values[0] and values[2] and values[3] and values[4]):return finish('incomplete',300)
                if dry:return 'would_add_'+call
                if update_one(call,rid,load(ALIAS,{}),verified=(row,call))=='manual':
                    return finish('manual',3600)
                with sqlite3.connect('file:'+DB+'?mode=ro',uri=True,timeout=3) as check:
                    saved=check.execute('SELECT name,city_state FROM users WHERE callsign=? LIMIT 1',(call,)).fetchone()
                    if not saved or not all(str(v or '').strip() for v in saved):
                        raise RuntimeError('saved record not visible')
                return finish('added',86400)
            except Exception as exc:
                print('CHECK new RadioID '+call+': '+type(exc).__name__,file=sys.stderr,flush=True)
                return finish('lookup_failed',min(900,60*(2**min(attempts-1,4))))
    return None

def main():
    dry='--dry-run' in sys.argv
    with open(LOCK,'a+') as lock:
        try:fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
        except BlockingIOError:return 0
        meta=load(META,{});now=time.time()
        with open(XML,encoding='utf-8',errors='replace') as f:xml=f.read()
        matches=candidates(meta,xml,now)
        try:
            with directory_lock(CONTROL_LOCK):
                aliases=load(ALIAS,{})
                policy=manual_policy()
                remove_manual_aliases(aliases,policy,dry)
        except BlockingIOError:return 0
        state=load(STATE,{})
        numeric_attempted=False
        for old,rid in matches.items():
            if protected(policy,old,rid): continue
            key=old+':'+rid
            if now-float(state.get(key,0))<300:continue
            if not dry:state[key]=now;atomic(STATE,state)
            outcome=None
            try:
                outcome=update_one(old,rid,aliases,dry)
                if not dry:
                    state[key]=now+3300;atomic(STATE,state)
                print(outcome,flush=True)
            except Exception as e:print('CHECK '+old+' ID '+rid+': '+str(e),file=sys.stderr,flush=True)
            # One external lookup per run; next scheduled tick handles others.
            numeric_attempted=True
            break
        if not numeric_attempted:
            outcome=reconcile_new_calls(xml,now,state,dry)
            if outcome and outcome!="rate_limited":print(outcome,flush=True)
    return 0
if __name__=='__main__':raise SystemExit(main())
