import csv
import json
import runpy
import sqlite3
import tempfile
import unittest
from pathlib import Path

directory = runpy.run_path(str(Path(__file__).resolve().parents[1] / 'tools/radioid-directory.py'))
header = directory['HEADER']


def entry(rid, call, name='Local'):
    return [rid, call, name, '', 'City', 'State', 'Country']


class DirectoryMerge(unittest.TestCase):
    def test_merge_and_repeat(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            base, remote, patch, aliases, out = [root / name for name in ['base','remote','patch','aliases','out']]
            def write(path, rows):
                with path.open('w', newline='') as f:
                    csv.writer(f).writerows(rows)
            write(base, [entry('1000000','AA1CUR'), header, entry('1000001','AA1OLD'), entry('','AA1LOC'),
                         entry('1000002','AA1MAN'), entry('1000003','AA1DEL')])
            write(remote, [header, entry('1000000','AA1STALE'), entry('1000001','AA1NEW','External'),
                           entry('1000002','AA1OFF'), entry('1000003','AA1DEL'), entry('1000004','AA1NEW')])
            with sqlite3.connect(patch) as db:
                db.executescript('CREATE TABLE local_records(dmrid,callsign,first_name,last_name,city,state,country);'
                                 'CREATE TABLE local_deletions(dmrid,callsign);')
                db.execute('INSERT INTO local_records VALUES(?,?,?,?,?,?,?)',entry('1000002','AA1MAN','Manual'))
                db.execute("INSERT INTO local_deletions VALUES('1000003','AA1DEL')")
            aliases.write_text(json.dumps({'AA1STALE': {'id':'1000000','callsign':'AA1CUR'}}))
            directory['merge'](base,remote,patch,aliases,out,root/'first')
            with out.open(newline='') as f: merged = list(csv.reader(f))
            self.assertEqual(merged[0],list(header))
            self.assertCountEqual(merged[1:], [entry('1000000','AA1CUR'),entry('1000001','AA1NEW'),entry('','AA1LOC'),
                                               entry('1000002','AA1MAN','Manual'),entry('1000004','AA1NEW')])
            directory['merge'](out,remote,patch,aliases,root/'repeat',root/'second')
            self.assertEqual(out.read_bytes(), (root/'repeat').read_bytes())
            with sqlite3.connect(root/'second') as db:
                self.assertEqual(db.execute('select count(*) from affected').fetchone()[0],0)
            for filename, records in [('original',[('AA1LOC','Override','Local'),('AA1OLD','Old','Old'),
                                                  ('AA1SQL','SQL','Local')]), ('candidate',[('AA1NEW','New','New')])]:
                with sqlite3.connect(root/filename) as db:
                    db.execute('CREATE TABLE users(callsign PRIMARY KEY,name,city_state)')
                    db.executemany('INSERT INTO users VALUES(?,?,?)',records)
            directory['preserve_sql'](root/'first',root/'original',root/'candidate')
            with sqlite3.connect(root/'candidate') as db:
                self.assertEqual(dict(db.execute('SELECT callsign,name FROM users')),
                                 {'AA1LOC':'Override','AA1SQL':'SQL','AA1NEW':'New'})

if __name__ == '__main__':
    unittest.main()
