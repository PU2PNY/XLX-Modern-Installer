#!/usr/bin/env python3
import os,re,json,sqlite3,subprocess,hashlib,tempfile,time
from pathlib import Path
from datetime import datetime,timedelta
from collections import Counter

D=Path(os.getenv("XLX_RANK_DIR","/var/lib/xlx026-ranking"))
DB=D/"ranking.sqlite3"
OUT=D/"ranking.json"
OPEN_LEGACY=re.compile(
    r"Opening stream on module\s+(\S+)\s+for client\s+(\S+)(?:\s+\S+)?\s+with sid\s+(\d+)",
    re.I,
)
OPEN_CURRENT=re.compile(
    r"Opening stream on module\s+(\S+)\s+for\s+(\S+)(?:\s+\S+)?\s*/.*?\bwith sid\s+(\d+)",
    re.I,
)
CLOSE=re.compile(r"Closing stream of module\s+(\S+)",re.I)
CONNECTION_OPEN = re.compile(
    r"^New client\s+(?P<callsign>\S+)(?:\s+(?P<suffix>\S+))?\s+at\s+"
    r"(?P<endpoint>\S+)\s+added with protocol\s+(?P<protocol>\S+)"
    r"(?:\s+on module\s+(?P<module>\S+))?$",
    re.I,
)
CONNECTION_CLOSE = re.compile(
    r"^Client\s+(?P<callsign>\S+)(?:\s+(?P<suffix>\S+))?\s+at\s+"
    r"(?P<endpoint>\S+)\s+removed with protocol\s+(?P<protocol>\S+)"
    r"(?:\s+on module\s+(?P<module>\S+))?$",
    re.I,
)

def parse_open(msg):
    """Parse legacy and current XLXD opening-stream journal formats."""
    m=OPEN_LEGACY.search(msg) or OPEN_CURRENT.search(msg)
    if not m:
        return None
    return m.group(1).upper(),m.group(2).upper(),m.group(3)


def first_journal():
    p=subprocess.Popen(["journalctl","-u","xlxd","--no-pager","-o","json"],
      stdout=subprocess.PIPE,text=True)
    try:
        line=p.stdout.readline()
        if not line:return None
        return int(json.loads(line)["__REALTIME_TIMESTAMP"])//1000000
    finally:
        p.terminate()

def journal(since,self_addresses=None,connection_since=None):
    tz=datetime.now().astimezone().tzinfo
    text=datetime.fromtimestamp(max(0,since-7200),tz).strftime("%Y-%m-%d %H:%M:%S")
    p=subprocess.Popen(["journalctl","-u","xlxd","--since",text,"--no-pager","-o","json"],
      stdout=subprocess.PIPE,text=True)
    active={}; result=[]; connection_result=[]
    self_addresses=self_addresses or set()
    connection_since=since if connection_since is None else connection_since
    for line in p.stdout:
        try:o=json.loads(line)
        except:continue
        msg=str(o.get("MESSAGE",""))
        try:micro=int(o["__REALTIME_TIMESTAMP"])
        except:continue
        ts=micro/1000000
        if ts>=connection_since:
            event=parse_connection(msg,micro,self_addresses)
            if event:connection_result.append(event)
        opened=parse_open(msg)
        if opened:
            mod,call,sid=opened
            active[mod]=(ts,micro,call,sid)
            continue
        m=CLOSE.search(msg)
        if m:
            mod=m.group(1).upper()
            x=active.pop(mod,None)
            if not x:continue
            dur=int(round(ts-x[0]))
            if dur<0 or dur>7200:continue
            key=f"{x[1]}|{mod}|{x[2]}|{x[3]}"
            result.append((hashlib.sha1(key.encode()).hexdigest(),
              int(x[0]),int(ts),dur,x[2],mod,x[3]))
    p.wait()
    if p.returncode: raise RuntimeError("journalctl falhou")
    return result,connection_result

def xlxd_self_addresses():
    addresses=set()
    for path in (
        "/etc/systemd/system/xlxd.service",
        "/lib/systemd/system/xlxd.service",
        "/usr/lib/systemd/system/xlxd.service",
    ):
        try:
            raw=Path(path).read_text(encoding="utf-8",errors="replace")
        except OSError:
            continue
        m=re.search(
            r"^\s*ExecStart=.*?\s+XLX[A-Z0-9]{3}\s+([^\s]+)\s+[^\s]+",
            raw,re.I|re.M
        )
        if m:
            addresses.add(m.group(1).strip("[]"))
    return addresses


def parse_connection(msg,micro,self_addresses=()):
    for event_type,pattern in (
        ("connected",CONNECTION_OPEN),
        ("disconnected",CONNECTION_CLOSE),
    ):
        m=pattern.search(msg.strip())
        if not m:
            continue
        protocol=m.group("protocol").upper()
        endpoint=m.group("endpoint").strip("[]")
        if protocol in {"DEXTRA","DE"} and endpoint in self_addresses:
            return None
        callsign=m.group("callsign").upper()
        suffix=(m.group("suffix") or "").upper()
        module=(m.group("module") or "").upper()
        event_id=hashlib.sha1(
            f"{micro}|{event_type}|{msg}".encode()
        ).hexdigest()
        return (
            event_id,int(micro//1000000),event_type,
            callsign,suffix,protocol,module
        )
    return None


def connection_journal(since,self_addresses=None):
    self_addresses=self_addresses or set()
    tz=datetime.now().astimezone().tzinfo
    text=datetime.fromtimestamp(max(0,since),tz).strftime("%Y-%m-%d %H:%M:%S")
    p=subprocess.Popen(
        ["journalctl","-u","xlxd","--since",text,
         "--grep=^(New client |Client .* removed with protocol)",
         "--no-pager","-o","json"],
        stdout=subprocess.PIPE,text=True
    )
    result=[]
    for line in p.stdout:
        try:
            o=json.loads(line)
            msg=str(o.get("MESSAGE",""))
            micro=int(o["__REALTIME_TIMESTAMP"])
        except (ValueError,KeyError,TypeError,json.JSONDecodeError):
            continue
        event=parse_connection(msg,micro,self_addresses)
        if event and event[1]>=since:
            result.append(event)
    p.wait()
    if p.returncode:
        raise RuntimeError("journalctl connection backfill failed")
    return result


def top(c,n=10):
    return [{"label":k,"value":int(v)} for k,v in c.most_common(n)]

def stats(c,start,tz,end=None):
    tx=Counter(); air=Counter(); hrs=Counter(); mods=Counter(); total=0
    query="SELECT start_ts,duration,callsign,module FROM tx WHERE start_ts>=?"
    args=[start]
    if end is not None:
        query+=" AND start_ts<?"
        args.append(end)
    rows=c.execute(query,args)
    for st,dur,call,mod in rows:
        tx[call]+=1; air[call]+=dur; total+=dur
        hrs[datetime.fromtimestamp(st,tz).strftime("%H:00")]+=1
        if mod:mods["Módulo "+mod]+=1
    return {"start_ts":start,"tx_count":sum(tx.values()),
      "airtime_seconds":total,"unique_callsigns":len(tx),
      "top_tx":top(tx),"top_airtime":top(air),
      "hours":top(hrs,8),"modules":top(mods,8)}

def connection_stats(c,start,end,source_start,backfill_complete):
    rows=c.execute(
        """SELECT event_type,COUNT(*),
                  COUNT(DISTINCT callsign || char(31) || COALESCE(suffix,''))
           FROM connection_events
           WHERE event_ts>=? AND event_ts<?
           GROUP BY event_type""",
        (start,end)
    )
    values={
        "connected":{"events":0,"stations":0},
        "disconnected":{"events":0,"stations":0}
    }
    for event_type,events,stations in rows:
        if event_type in values:
            values[event_type]={"events":int(events),"stations":int(stations)}
    return {
        "start_ts":start,"end_ts":end,
        "connected_events":values["connected"]["events"],
        "disconnected_events":values["disconnected"]["events"],
        "connected_stations":values["connected"]["stations"],
        "disconnected_stations":values["disconnected"]["stations"],
        "coverage_complete":bool(
            backfill_complete and source_start is not None and source_start<=start
        )
    }


def atomic(data):
    fd,tmp=tempfile.mkstemp(dir=D,prefix="ranking-",suffix=".tmp")
    with os.fdopen(fd,"w",encoding="utf8") as f:
        json.dump(data,f,ensure_ascii=False,separators=(",",":"))
        f.flush(); os.fsync(f.fileno())
    os.chmod(tmp,0o644); os.replace(tmp,OUT)

def main():
    D.mkdir(parents=True,exist_ok=True); os.chmod(D,0o755)
    now=datetime.now().astimezone(); tz=now.tzinfo; nts=int(now.timestamp())
    today=now.replace(hour=0,minute=0,second=0,microsecond=0)
    yesterday=today-timedelta(days=1)
    month=today.replace(day=1)
    year=today.replace(month=1,day=1)
    week=now-timedelta(days=7)

    c=sqlite3.connect(DB)
    c.executescript("""
    PRAGMA journal_mode=WAL;
    CREATE TABLE IF NOT EXISTS tx(
      id TEXT PRIMARY KEY,start_ts INTEGER,end_ts INTEGER,duration INTEGER,
      callsign TEXT,module TEXT,sid TEXT);
    CREATE INDEX IF NOT EXISTS tx_start ON tx(start_ts);
    CREATE TABLE IF NOT EXISTS connection_events(
      id TEXT PRIMARY KEY,event_ts INTEGER NOT NULL,event_type TEXT NOT NULL,
      callsign TEXT NOT NULL,suffix TEXT NOT NULL,protocol TEXT NOT NULL,module TEXT NOT NULL);
    CREATE INDEX IF NOT EXISTS connection_events_ts ON connection_events(event_ts);
    CREATE TABLE IF NOT EXISTS meta(k TEXT PRIMARY KEY,v TEXT);
    """)

    def get(k):
        r=c.execute("SELECT v FROM meta WHERE k=?",(k,)).fetchone()
        return r[0] if r else None
    def put(k,v):
        c.execute("INSERT INTO meta VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v",
                  (k,str(v)))

    fj=get("first_journal")
    if fj is None:
        fj=first_journal()
        if fj is not None:put("first_journal",fj)

    last=get("last_scan")

    # XLX026 RANKING V2.1
    #
    # Na primeira carga precisamos recuperar a janela
    # MAIS ANTIGA entre:
    #   - últimos 7 dias
    #   - início do mês
    #
    # Assim "7 DIAS" não fica incompleto quando o período
    # atravessa o mês anterior.
    earliest_required = min(
        int(week.timestamp()),
        int(month.timestamp()),
        int(year.timestamp())
    )

    if not last:
        start = earliest_required
    else:
        start = max(
            earliest_required,
            int(last) - 7200
        )

    connection_backfill_complete=get("connection_backfill_done")=="1"
    connection_source_start=get("connection_source_start")
    if connection_source_start is None and fj is not None:
        connection_source_start=max(int(fj),nts-7*86400)
        put("connection_source_start",connection_source_start)
    elif connection_source_start is not None:
        connection_source_start=int(connection_source_start)

    self_addresses=xlxd_self_addresses()
    events,connection_events=journal(
        start,self_addresses,connection_source_start
    )
    if not connection_backfill_complete and connection_source_start is not None:
        connection_events.extend(
            connection_journal(connection_source_start,self_addresses)
        )
        connection_backfill_complete=True
        put("connection_backfill_done",1)

    for e in events:
        c.execute("INSERT OR IGNORE INTO tx VALUES(?,?,?,?,?,?,?)",e)
    for e in connection_events:
        c.execute("INSERT OR IGNORE INTO connection_events VALUES(?,?,?,?,?,?,?)",e)

    c.execute("DELETE FROM tx WHERE start_ts<?",(nts-400*86400,))
    c.execute("DELETE FROM connection_events WHERE event_ts<?",(nts-400*86400,))
    put("last_scan",nts); c.commit()

    first=int(fj) if fj else None
    payload={
      "ok":True,"version":3,"generated_at":nts,
      "coverage":{
        "source_start":first,
        "today_complete":bool(first and first<=int(today.timestamp())),
        "yesterday_complete":bool(first and first<=int(yesterday.timestamp())),
        "week_complete":bool(first and first<=int(week.timestamp())),
        "month_complete":bool(first and first<=int(month.timestamp())),
        "year_complete":bool(first and first<=int(year.timestamp()))
      },
      "periods":{
        "today":stats(c,int(today.timestamp()),tz),
        "yesterday":stats(c,int(yesterday.timestamp()),tz,int(today.timestamp())),
        "week":stats(c,int(week.timestamp()),tz),
        "month":stats(c,int(month.timestamp()),tz),
        "year":stats(c,int(year.timestamp()),tz)
      },
      "connection_activity":{
        "source_start":connection_source_start,
        "source_start_label":(
            datetime.fromtimestamp(connection_source_start,tz).strftime("%d/%m/%Y")
            if connection_source_start is not None else None
        ),
        "backfill_complete":bool(connection_backfill_complete),
        "periods":{
          "today":connection_stats(c,int(today.timestamp()),nts,connection_source_start,connection_backfill_complete),
          "yesterday":connection_stats(c,int(yesterday.timestamp()),int(today.timestamp()),connection_source_start,connection_backfill_complete),
          "week":connection_stats(c,int(week.timestamp()),nts,connection_source_start,connection_backfill_complete),
          "month":connection_stats(c,int(month.timestamp()),nts,connection_source_start,connection_backfill_complete),
          "year":connection_stats(c,int(year.timestamp()),nts,connection_source_start,connection_backfill_complete)
        }
      }
    }
    atomic(payload)
    os.chmod(DB,0o600)
    print("Hoje:",payload["periods"]["today"]["tx_count"],
          "| 7 dias:",payload["periods"]["week"]["tx_count"],
          "| Mes:",payload["periods"]["month"]["tx_count"],
          "| Ano:",payload["periods"]["year"]["tx_count"],
          "| Cobertura ano:",payload["coverage"]["year_complete"])
    c.close()

main()
