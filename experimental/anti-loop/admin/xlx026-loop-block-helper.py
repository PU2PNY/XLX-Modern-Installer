#!/usr/bin/python3
import fcntl,json,os,re,sys,time
BASE="/run/xlxd-tx-pause"; ACTIVE=BASE+"/rapid-loop-active-detail"; UNBLOCK=BASE+"/loop-unblock"
CALL_RE=re.compile(r"^[A-Z0-9]{3,8}$"); MODULE_RE=re.compile(r"^[A-D]$"); PROTOCOLS={1,2,3,5,6,7,8,9,10,11,12}
PROTOCOL_NAMES={1:"D-STAR DExtra",2:"D-STAR DPlus",3:"D-STAR DCS",4:"XLX interlink",5:"DMR+",6:"DMR MMDVM",7:"YSF/C4FM",8:"D-STAR G3",9:"IMRS",10:"M17",11:"NXDN",12:"P25"}
def status():
 now=int(time.time()); pending=set()
 lockfd=os.open(BASE+"/loop-unblock.lock",os.O_RDWR|os.O_CREAT,0o600)
 try:
  fcntl.flock(lockfd,fcntl.LOCK_SH)
  try:
   with open(UNBLOCK,encoding="ascii") as f: pending={x.strip() for x in f if x.strip()}
  except FileNotFoundError: pass
 finally:
  fcntl.flock(lockfd,fcntl.LOCK_UN);os.close(lockfd)
 latest={}
 try:
  with open(ACTIVE,encoding="ascii") as f:
   for line in f:
    v=line.strip().split()
    if len(v)!=4: continue
    call,module,proto,expiry=v
    if not CALL_RE.fullmatch(call) or not MODULE_RE.fullmatch(module) or not proto.isdigit() or int(proto) not in PROTOCOLS or not expiry.isdigit(): continue
    expiry=int(expiry)
    if expiry<=now or expiry>now+300: continue
    key=(call,module,int(proto));latest[key]=max(latest.get(key,0),expiry)
 except FileNotFoundError: pass
 items=[]
 for (call,module,proto),expiry in sorted(latest.items()):
  items.append({"callsign":call,"module":module,"protocol":proto,"protocol_name":PROTOCOL_NAMES.get(proto,"Desconhecido"),"reason":"4 TX consecutivos <=10 s com gaps <=2 s","started_at":expiry-300,"expires_at":expiry,"remaining_seconds":max(0,expiry-now),"release_requested":f"{call} {module} {proto}" in pending})
 print(json.dumps({"ok":True,"active":items},separators=(",",":")))
def release(call,module,proto):
 if not CALL_RE.fullmatch(call) or not MODULE_RE.fullmatch(module) or not proto.isdigit() or int(proto) not in PROTOCOLS: raise SystemExit(64)
 os.makedirs(BASE,mode=0o755,exist_ok=True)
 lockfd=os.open(BASE+"/loop-unblock.lock",os.O_RDWR|os.O_CREAT,0o600)
 try:
  fcntl.flock(lockfd,fcntl.LOCK_EX)
  fd=os.open(UNBLOCK,os.O_WRONLY|os.O_CREAT|os.O_APPEND,0o600)
  try:
   os.write(fd,f"{call} {module} {int(proto)}\n".encode("ascii"));os.fsync(fd)
  finally: os.close(fd)
 finally:
  fcntl.flock(lockfd,fcntl.LOCK_UN);os.close(lockfd)
 print(json.dumps({"ok":True,"requested":True,"callsign":call,"module":module,"protocol":int(proto)}))
if __name__=="__main__":
 if len(sys.argv)==2 and sys.argv[1]=="status":status()
 elif len(sys.argv)==5 and sys.argv[1]=="release":release(sys.argv[2],sys.argv[3],sys.argv[4])
 else:raise SystemExit(64)
