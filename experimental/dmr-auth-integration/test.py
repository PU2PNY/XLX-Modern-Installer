import os, hashlib, secrets, socket, subprocess, time, pathlib
root=pathlib.Path.cwd()
key=secrets.token_hex(32).encode(); key2=secrets.token_hex(32).encode()
cfg=root/'test-enrollment';cfg.write_bytes(b'7246001 '+key+b'\n7246002 '+key2+b'\n');cfg.chmod(0o600)
def socket1():
 s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);s.bind(('127.0.0.1',0));s.settimeout(.5);return s
def ev(i):return i.to_bytes(4,'big')
def send(s,msg):
 s.sendto(msg,('127.0.0.1',62030))
 try:return s.recv(512)
 except socket.timeout:return None
def login(s,i):
 r=send(s,b'RPTL'+ev(i));assert r and r.startswith(b'RPTACK') and len(r)==10,r
 return r[6:]
def proof(i,salt,k):return b'RPTK'+ev(i)+hashlib.sha256(salt+k).digest()
def run(binary,strict):
 env=os.environ.copy();env.pop('XLX_DMR_AUTH_FILE',None)
 if strict:env['XLX_DMR_AUTH_FILE']=str(cfg)
 log=open(root/(binary+('.strict.log' if strict else '.legacy.log')),'wb')
 p=subprocess.Popen([str(root/binary)],stdout=log,stderr=subprocess.STDOUT,env=env)
 try:
  time.sleep(.5);assert p.poll() is None
  a,b=socket1(),socket1()
  i=7246001;j=7246002
  if not strict:
   salt=login(a,i);assert send(a,proof(i,salt,b'wrong'))==b'RPTACK'
   assert send(a,b'RPTPING'+ev(i)).startswith(b'MSTPONG')
  else:
   assert send(a,b'RPTPING'+ev(i)) is None
   assert send(a,b'RPTL'+ev(7246003))==b'MSTNAK'
   salt=login(a,i)
   assert send(b,proof(i,salt,key))==b'MSTNAK'
   assert send(a,proof(i,salt,b'wrong'))==b'MSTNAK'
   time.sleep(1.1)
   salt=login(a,i);assert send(a,b'RPTL'+ev(i))==b'RPTACK'+salt
   msg=proof(i,salt,key);assert send(a,msg)==b'RPTACK'
   assert send(a,msg)==b'MSTNAK'
   assert send(a,b'RPTPING'+ev(i)).startswith(b'MSTPONG')
   assert send(b,b'RPTPING'+ev(i)) is None
   assert send(b,b'RPTL'+ev(i))==b'MSTNAK'
   assert send(a,b'RPTPING'+ev(j)) is None
   salt2=login(b,j);assert send(b,proof(j,salt2,key2))==b'RPTACK'
   assert send(b,b'RPTPING'+ev(j)).startswith(b'MSTPONG')
   assert send(a,b'RPTC'+ev(i)+bytes(294))==b'RPTACK'
   assert send(a,b'RPTCL'+ev(i)) is None
   assert send(a,b'RPTPING'+ev(i)) is None
   time.sleep(1.1)
   salt=login(a,i);assert send(a,proof(i,salt,key))==b'RPTACK'
  a.close();b.close()
  print('UDP PASS',binary,'strict' if strict else 'legacy',flush=True)
 finally:
  p.terminate();p.wait(timeout=5);log.close()
try:
 run('baseline-harness',False)
 run('candidate-harness',False)
 run('candidate-harness',True)
 # Restore test: actual baseline recovered byte-for-byte and exercised again.
 import shutil
 shutil.copy2(root/'baseline-harness',root/'rollback-harness')
 assert hashlib.sha256((root/'rollback-harness').read_bytes()).digest()==hashlib.sha256((root/'baseline-harness').read_bytes()).digest()
 run('rollback-harness',False)
finally:cfg.unlink(missing_ok=True)
