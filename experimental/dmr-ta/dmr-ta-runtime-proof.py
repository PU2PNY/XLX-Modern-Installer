#!/usr/bin/python3
# Only verify and publish runtime evidence for the tested canary. No service management.
from pathlib import Path
import hashlib,json,os,subprocess,tempfile
marker=Path("/opt/xlx026_health_monitor/dmr-ta-runtime.json")
pid=int(subprocess.check_output(["/usr/bin/systemctl","show","xlxd","-p","MainPID","--value"],text=True,timeout=5))
if pid<=0: raise SystemExit(1)
h=hashlib.sha256(Path(f"/proc/{pid}/exe").read_bytes()).hexdigest()
enabled=b"XLX_DMR_TA_TX=1" in Path(f"/proc/{pid}/environ").read_bytes().split(b"\0")
if h!="87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea" or not enabled: raise SystemExit(1)
start=Path(f"/proc/{pid}/stat").read_text().rsplit(")",1)[1].split()[19]
fd,path=tempfile.mkstemp(prefix=".dmr-ta-proof-",dir=marker.parent)
try:
    with os.fdopen(fd,"w") as f: json.dump({"pid":pid,"start_ticks":start,"sha256":h,"enabled":True},f)
    os.chmod(path,0o644);os.replace(path,marker)
finally:
    if os.path.exists(path):os.unlink(path)
