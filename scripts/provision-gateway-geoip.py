#!/usr/bin/env python3
# Run as root on Debian 12. Optional local DB; official December 2026 release.
import urllib.request,pathlib,tempfile,subprocess,shutil,hashlib,gzip,os
url='https://download.db-ip.com/free/dbip-city-lite-2026-12.mmdb.gz'
root=pathlib.Path('/var/lib/xlx026-gateway-geoip')
if root.exists():
 raise SystemExit('Dataset directory already exists; preserve existing data and verify a new release separately.')
with tempfile.TemporaryDirectory(prefix='xlx-geoip-') as td:
 d=pathlib.Path(td); archive=d/'db.mmdb.gz'; db=d/'city.mmdb'
 with urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0'}),timeout=30) as r, archive.open('wb') as f:
  print('HTTP',r.status,flush=True); assert r.status==200
  size=0
  while True:
   b=r.read(1024*1024)
   if not b:break
   size+=len(b);assert size<200*1024*1024;f.write(b)
 print('download MB',size//1024**2,flush=True)
 with gzip.open(archive,'rb') as g, db.open('wb') as f:shutil.copyfileobj(g,f)
 expected='a7403d07372b8165fa2012ad9fb8ef6aea0b4a1e'
 hashes=[hashlib.sha1(x.read_bytes()).hexdigest() for x in (archive,db)]
 assert expected in hashes,('published checksum mismatch',hashes)
 print('published SHA1 PASS',flush=True)
 d.chmod(0o755)
 subprocess.run(['apt','download','mmdb-bin'],cwd=d,check=True,capture_output=True)
 deb=list(d.glob('mmdb-bin_*.deb'));assert len(deb)==1
 subprocess.run(['dpkg-deb','-x',str(deb[0]),str(d/'pkg')],check=True)
 cli=d/'pkg/usr/bin/mmdblookup';assert cli.exists()
 output=subprocess.check_output([str(cli),'--file',str(db),'--ip','8.8.8.8','location'],text=True)
 assert 'latitude' in output and 'longitude' in output
 print('synthetic public IP GeoIP lookup PASS',flush=True)
 root.mkdir(mode=0o755)
 shutil.copy2(cli,root/'mmdblookup');shutil.copy2(db,root/'city.mmdb')
 (root/'city.mmdb').chmod(0o644);(root/'mmdblookup').chmod(0o755)
 (root/'SOURCE.txt').write_text(url+'\nDB-IP City Lite CC BY 4.0; https://db-ip.com/db/download/ip-to-city-lite\nSHA1 '+expected+'\n')
 print('local dataset ready',flush=True)
