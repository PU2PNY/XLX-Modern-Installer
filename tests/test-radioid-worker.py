import csv
import os
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1] / 'observability/dmr-meta/radioid-sync'))
import reconcile_radioid as worker
import radioid_delta as delta

class ManualDirectory(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.policy = self.root/'edits.db'
        self.registry = self.root/'users.csv'
        self.db = self.root/'users.db'
        self.lock = str(self.root/'admin.lock')
        self.alias = str(self.root/'aliases.json')
        self.rid = '1234567'
        self.row = dict(id=self.rid, callsign='BB2NEW', fname='Example', city='City', state='SC', country='BR')
        self.registry.write_text('1234567,AA1OLD,First,,Town,SP,BR\nRADIO_ID,CALLSIGN,FIRST,LAST,CITY,STATE,COUNTRY\n')
        with sqlite3.connect(self.db) as db:
            db.execute('create table users(callsign text primary key,name text,city_state text)')
            db.execute("insert into users values('AA1OLD','LocalName','LocalTown')")
        with sqlite3.connect(self.policy) as db:
            db.execute('create table local_records(callsign text primary key,dmrid text)')
            db.execute('create table local_deletions(callsign text primary key,dmrid text)')
        mock=patch.multiple(worker, POLICY=str(self.policy), CONTROL_LOCK=self.lock, CSV=str(self.registry), DB=str(self.db), ALIAS=self.alias)
        mock.start(); self.addCleanup(mock.stop)
    def test_edit_before_or_during_remote_lookup(self):
        def edit_during_lookup(rid):
            with sqlite3.connect(self.policy) as db:
                db.execute("insert into local_records values ('CC3EDIT',?)",(rid,))
            return self.row,'BB2NEW'
        before = self.registry.read_bytes(),self.db.read_bytes()
        with patch.object(worker,'official',side_effect=edit_during_lookup) as remote:
            self.assertEqual(worker.update_one('AA1OLD',self.rid,{}),'manual')
            self.assertEqual(worker.update_one('AA1OLD',self.rid,{}),'manual')
            self.assertEqual(remote.call_count,1)
        self.assertEqual(before,(self.registry.read_bytes(),self.db.read_bytes()))
    def test_tombstones_and_stale_alias(self):
        with sqlite3.connect(self.policy) as db:
            db.executemany("insert into local_deletions values (?,?)",[('AA1OLD',self.rid),('CC3DEL','')])
        policy=worker.manual_policy()
        self.assertTrue(worker.protected(policy,'AA1OLD',self.rid))
        self.assertFalse(worker.protected(policy,'AA1OLD','7654321'))
        self.assertTrue(worker.protected(policy,'CC3DEL','7654321'))
        aliases={'AA1OLD':{'id':self.rid,'callsign':'BB2NEW'}, 'DD4OK':{'id':'7654321','callsign':'EE5OK'}}
        worker.remove_manual_aliases(aliases,policy,False)
        self.assertEqual(set(aliases),{'DD4OK'})
        with patch.object(worker,'atomic',side_effect=AssertionError('redundant write')):
            worker.remove_manual_aliases(aliases,policy,False)
    def test_first_data_row_rename_and_repeat(self):
        def save(row, expected_old):
            return delta.save_locked(row,self.registry,self.db,self.root/'backups',expected_old=expected_old)
        with patch.object(worker,'save_locked',side_effect=save) as writes, patch.object(worker,'store_profile') as profiles:
            aliases={}
            for _ in range(2):
                worker.update_one('AA1OLD',self.rid,aliases,verified=(self.row,'BB2NEW'))
            self.assertEqual((writes.call_count,profiles.call_count),(1,1))
            self.assertEqual(aliases['AA1OLD']['callsign'],'BB2NEW')
        with self.registry.open() as f:
            self.assertEqual(next(csv.reader(f))[:3],[self.rid,'BB2NEW','First'])
        with sqlite3.connect(self.db) as db:
            self.assertEqual(db.execute('select * from users').fetchall(),[('BB2NEW','LocalName','LocalTown')])

    def test_new_ids_preserve_existing_identity_and_sql_metadata(self):
        def save(row, expected_old):
            return delta.save_locked(row,self.registry,self.db,self.root/'backups',expected_old=expected_old)
        aliases = {}
        with patch.object(worker,'save_locked',side_effect=save) as writes, patch.object(worker,'store_profile'):
            for new_id, call in [('1234568','AA1OLD'), ('1234569','DD4NEW')]:
                row = dict(self.row, id=new_id, callsign=call)
                for _ in range(2):
                    worker.update_one(call,new_id,aliases,verified=(row,call))
            self.assertEqual(writes.call_count,2)
        with self.registry.open() as handle:
            identities = [(r[0],r[1]) for r in csv.reader(handle) if r[0].isdigit()]
        self.assertEqual(identities,[(self.rid,'AA1OLD'),('1234568','AA1OLD'),('1234569','DD4NEW')])
        self.assertEqual(aliases,{})
        with sqlite3.connect(self.db) as db:
            self.assertEqual(db.execute('select name,city_state from users where callsign=?',('AA1OLD',)).fetchone(),
                             ('LocalName','LocalTown'))

if __name__=='__main__': unittest.main()
