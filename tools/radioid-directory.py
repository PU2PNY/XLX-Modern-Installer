"""Stage a RadioID CSV merge on disk. Never edit the live directory here."""
import csv
import json
import re
import sqlite3
import sys
from pathlib import Path

HEADER = ('RADIO_ID', 'CALLSIGN', 'FIRST_NAME', 'LAST_NAME', 'CITY', 'STATE', 'COUNTRY')
ID = re.compile(r'[0-9]{7}')
CALL = re.compile(r'[A-Z0-9/-]{3,16}')


def rows(path, upstream=False):
    if not path.exists():
        return
    header = False
    with path.open(encoding='utf-8-sig', newline='') as f:
        for n, row in enumerate(csv.reader(f, strict=True)):
            if not row or not any(row):
                continue
            if len(row) >= 7 and row[1].strip().upper() == 'CALLSIGN':
                if header or (upstream and n != 0):
                    raise ValueError('unexpected duplicate or misplaced upstream header')
                header = True
                continue
            if len(row) != 7:
                raise ValueError(f'unexpected number of CSV fields at line {n+1}')
            rid, call = row[0].strip(), row[1].strip().upper()
            if upstream and (not ID.fullmatch(rid) or not CALL.fullmatch(call)):
                raise ValueError(f'invalid upstream identity at line {n+1}')
            yield rid, call, *row[2:]
    if not header:
        raise ValueError('missing CSV header')


def merge(base, remote, patches, aliases, out, stage):
    con = sqlite3.connect(stage)
    with con:
        con.executescript("""
            CREATE TABLE base(id,call,first,last,city,state,country);
            CREATE TABLE remote(id PRIMARY KEY,call,first,last,city,state,country);
            CREATE TABLE manual(id,call PRIMARY KEY,first,last,city,state,country);
            CREATE TABLE removed(id,call);
            CREATE TABLE verified(id,old,call);
            CREATE TABLE affected(call PRIMARY KEY);
        """)
        for t, path in [('base', base), ('remote', remote)]:
            con.executemany('INSERT INTO '+t+' VALUES(?,?,?,?,?,?,?)', rows(path, t=='remote'))
        con.executescript('CREATE INDEX base_id ON base(id); CREATE INDEX base_call ON base(call);')
        if patches.exists():
            with sqlite3.connect(patches.as_uri()+'?mode=ro', uri=True) as db:
                if db.execute('pragma quick_check').fetchone()[0] != 'ok':
                    raise ValueError('local edits database failed validation')
                con.executemany('INSERT INTO manual VALUES(?,?,?,?,?,?,?)', db.execute(
                    'SELECT dmrid,upper(callsign),first_name,last_name,city,state,country FROM local_records'))
                con.executemany('INSERT INTO removed VALUES(?,?)', db.execute(
                    'SELECT dmrid,upper(callsign) FROM local_deletions'))
        if aliases.exists():
            for old, entry in json.loads(aliases.read_text()).items():
                rid, current = str(entry['id']), entry['callsign'].upper()
                if not ID.fullmatch(rid) or not CALL.fullmatch(current):
                    raise ValueError('invalid verified identity')
                con.execute('INSERT INTO verified VALUES(?,?,?)', (rid, old.upper(), current))
        # The same verified ID can have several historical callsigns. Suppress
        # those obsolete exports while allowing a genuinely new third callsign.
        con.executescript("""
            DELETE FROM remote WHERE EXISTS
                (SELECT 1 FROM verified WHERE verified.id=remote.id AND verified.old=remote.call);
            CREATE INDEX manual_id ON manual(id);
            CREATE INDEX removed_call ON removed(call);
            CREATE INDEX removed_id ON removed(id);
        """)
        blocked = """EXISTS(SELECT 1 FROM manual m WHERE m.call=t.call OR (m.id<>'' AND m.id=t.id))
                 OR EXISTS(SELECT 1 FROM removed d WHERE (d.call=t.call AND (d.id='' OR d.id=t.id))
                          OR (d.call='' AND d.id<>'' AND d.id=t.id))"""
        con.execute('DELETE FROM remote AS t WHERE '+blocked)
        # Materialize local overrides only when they actually differ.
        con.execute('CREATE TEMP TABLE overridden AS SELECT rowid AS n,call FROM base AS t WHERE ('+blocked+''')
            AND NOT EXISTS(SELECT 1 FROM manual m WHERE
            (m.id,m.call,m.first,m.last,m.city,m.state,m.country)=(t.id,t.call,t.first,t.last,t.city,t.state,t.country))''')
        con.executescript("""
            INSERT OR IGNORE INTO affected SELECT call FROM overridden;
            DELETE FROM base WHERE rowid IN (SELECT n FROM overridden);
            CREATE TEMP TABLE missing_manual AS SELECT * FROM manual EXCEPT SELECT * FROM base;
            INSERT OR IGNORE INTO affected SELECT call FROM missing_manual;
            INSERT INTO base SELECT * FROM missing_manual;
            CREATE TEMP TABLE changed AS
                SELECT b.rowid AS n,b.call AS old,r.call AS new,r.id AS id
                FROM base b JOIN remote r ON b.id=r.id
                WHERE b.call<>r.call AND (SELECT count(*) FROM base u WHERE u.id=b.id)=1;
            INSERT OR IGNORE INTO affected SELECT old FROM changed;
            INSERT OR IGNORE INTO affected SELECT new FROM changed;
            UPDATE base SET call=c.new FROM changed c WHERE base.rowid=c.n;
            CREATE TEMP TABLE added AS SELECT r.* FROM remote r WHERE NOT EXISTS
                (SELECT 1 FROM base b WHERE b.id=r.id);
            INSERT OR IGNORE INTO affected SELECT call FROM added;
            INSERT INTO base SELECT * FROM added;
        """)
        changes = con.execute('SELECT count(*) FROM affected').fetchone()[0]
        print('added=%d renamed=%d affected_calls=%d' % (
            con.execute('SELECT count(*) FROM added').fetchone()[0],
            con.execute('SELECT count(*) FROM changed').fetchone()[0], changes))
        with out.open('w', encoding='utf-8', newline='') as f:
            writer = csv.writer(f, lineterminator='\n')
            writer.writerow(HEADER)
            writer.writerows(con.execute('SELECT * FROM base ORDER BY rowid'))
    con.close()


def preserve_sql(stage, original, candidate):
    if not original.exists():
        return
    with sqlite3.connect(candidate.as_uri(), uri=True) as con:
        con.execute('ATTACH DATABASE ? AS original', (original.as_uri()+'?mode=ro',))
        con.execute('ATTACH DATABASE ? AS stage', (stage.as_uri()+'?mode=ro',))
        if con.execute('PRAGMA original.quick_check').fetchone()[0] != 'ok':
            raise ValueError('current SQL directory failed validation')
        # Keep even records that exist only in SQLite. Keep the operator's
        # metadata on any existing callsign unless an explicit edit targets it.
        con.execute("""INSERT OR REPLACE INTO main.users(callsign,name,city_state)
            SELECT u.callsign,u.name,u.city_state FROM original.users u
            WHERE NOT EXISTS(SELECT 1 FROM stage.affected a WHERE a.call=u.callsign)
            OR (EXISTS(SELECT 1 FROM stage.base b WHERE b.call=u.callsign)
                AND NOT EXISTS(SELECT 1 FROM stage.manual m WHERE m.call=u.callsign))""")


if __name__ == '__main__':
    action, *args = sys.argv[1:]
    if action == 'merge':
        merge(*(Path(p).absolute() for p in args))
    elif action == 'preserve-sql':
        preserve_sql(*(Path(p).absolute() for p in args))
    else:
        raise SystemExit('invalid action')
