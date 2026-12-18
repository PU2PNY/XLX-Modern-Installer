#!/usr/bin/env python3
"""Guarded, one-file completion of the already-active XLX026 Live overlay."""
from __future__ import annotations
import argparse, hashlib, json, os, shutil, stat, subprocess, tempfile, urllib.request
from datetime import datetime
from pathlib import Path

ROOT=Path("/var/www/html/xlxd")
BACKUP_ROOT=Path("/opt/xlx026-backups")
APP=ROOT/"assets/app.js"
FILES={
 "common":ROOT/"api/common.php",
 "app":APP,
 "index":ROOT/"index.php",
 "weather_js":ROOT/"assets/ham-weather-widget.js",
 "weather_css":ROOT/"assets/ham-weather-widget.css",
 "overlay_css":ROOT/"assets/live-gateway-weather-distance-v1.css",
}
BASELINE={
 "common":"f502f0f9b928d8b8709b130bce13d9f1f4fbd49c60b66e09b2f20aa2da63a1f7",
 "app":"5b1b273546b0b33f15374cd4bffc4879a4861d2c8f21194de0f444686affe2e6",
 "index":"3f4fdc0176a364fcce1a8da3f13b9492cc658c226f468ba2d6c17a904f3b2ec4",
 "weather_js":"8c129c71359ccf6c2b55a62fef328478e8850fae596c54a3a4f5fdd8caabe7d6",
 "weather_css":"7c934676997fd158a31cd3e24e47b9c93c7ad1202f9346a60b352fa81e1c4103",
 "overlay_css":"637f89b694fcd1923782ae27dc8fd053dc2ac77caeb2df2c08f20f422269411e",
}

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def replace_once(text,old,new,label):
    n=text.count(old)
    if n!=1:raise RuntimeError(f"{label}: expected exactly one match, found {n}")
    return text.replace(old,new,1)

def validate_live_overlay():
    contents={}
    for key,path in FILES.items():
        if not path.is_file():raise RuntimeError("Missing active production file: "+str(path))
        actual=digest(path)
        if actual!=BASELINE[key]:raise RuntimeError(f"Baseline mismatch {key}: {actual}")
        contents[key]=path.read_text(encoding="utf-8")
    common=contents["common"]
    required_common=["function xlx026_station_operator_index","function xlx026_find_stream_station_by_operator","network_gateway","network_gateway_suffix","expectedGateway","expectedGatewaySuffix"]
    missing=[x for x in required_common if x not in common]
    if missing:raise RuntimeError("Already-active gateway matcher missing: "+", ".join(missing))
    if common.count("xlx026_find_stream_station_by_operator(")<3:raise RuntimeError("Gateway matcher is not used by both history and active TX paths")
    app=contents["app"]
    required_app=["function xlx026DistanceLabel","function xlx026FreshAprsPosition","function xlx026RefreshDistances","function xlx026InstallStandbyWeather","history-link-badge","data-repeater-eligible","data-tx-distance"]
    missing=[x for x in required_app if x not in app]
    if missing:raise RuntimeError("Existing Live overlay feature missing: "+", ".join(missing))
    if "info.network" in app or "info.color_code" in app:raise RuntimeError("Repeater metadata is already present; no patch is needed")
    index=contents["index"]
    if "hamWeatherParking" not in index or "live-gateway-weather-distance-v1.css" not in index:raise RuntimeError("Weather parking or scoped CSS link missing from active index.php")
    if "xlx026:viewer-location" not in contents["weather_js"]:raise RuntimeError("Weather widget does not publish visitor location")
    css=contents["overlay_css"]
    if ".standby-v30-weather-mount" not in css or ".tx-distance" not in css:raise RuntimeError("Active overlay CSS lacks standby/distance styles")
    return contents

def patch_app(text):
    maps=[
      ("link:'Acesso por link externo'","network:'Redes cadastradas',offset:'Offset',link:'Acesso por link externo'"),
      ("link:'External link access'","network:'Registered networks',offset:'Offset',link:'External link access'"),
      ("link:'Acceso por enlace externo'","network:'Redes registradas',offset:'Desplazamiento',link:'Acceso por enlace externo'"),
      ("link:'Accès par lien externe'","network:'Réseaux enregistrés',offset:'Décalage',link:'Accès par lien externe'"),
      ("link:'Zugriff über externen Link'","network:'Registrierte Netze',offset:'Offset',link:'Zugriff über externen Link'"),
      ("link:'Accesso tramite link esterno'","network:'Reti registrate',offset:'Offset',link:'Accesso tramite link esterno'"),
    ]
    for old,new in maps:text=replace_once(text,old,new,"localize repeater metadata")
    old="   const place=[String(info.city||'').trim(),String(info.state||'').trim()].filter(Boolean).join(', '),details=[place,info.frequency?String(info.frequency)+' MHz':'',info.offset?'Offset '+String(info.offset)+' MHz':''].filter(Boolean),meta=n.closest('.tx-v30-details')?.querySelector('[data-gateway-meta]');if(meta)meta.textContent=details.join(' · ');"
    new="""   const place=[String(info.city||'').trim(),String(info.state||'').trim()].filter(Boolean).join(', ');
   const details=[place,info.frequency?String(info.frequency)+' MHz':'',info.offset?xlx026DistanceLabel('offset')+' '+String(info.offset)+' MHz':'',info.network?xlx026DistanceLabel('network')+': '+String(info.network):'',info.color_code?'CC '+String(info.color_code):''].filter(Boolean);
   const meta=n.closest('.tx-v30-details')?.querySelector('[data-gateway-meta]');
   if(meta)meta.textContent=details.join(' · ');
   n.title='Repetidora confirmada no RadioID.net — '+details.join(' · ');"""
    return replace_once(text,old,new,"append RadioID networks and color code")

def run(args):
    result=subprocess.run(args,text=True,capture_output=True)
    if result.returncode!=0:raise RuntimeError("Command failed: "+" ".join(args)+"\n"+result.stdout+"\n"+result.stderr)
    return result

def check_js(path):
    if not shutil.which("node"):raise RuntimeError("Node.js is required for the one-file production patch")
    run(["node","--check",str(path)])

def health_check():
    urls=[
      "https://xlx026.net/ao-vivo",
      "https://xlx026.net/api/status.php?ts=postdeploy",
      "https://xlx026.net/api/live.php?ts=postdeploy",
      "https://xlx026.net/api/digital-lab.php",
      "https://xlx026.net/api/repeater.php?callsign=PY4RWC",
    ]
    for url in urls:
        req=urllib.request.Request(url,headers={"User-Agent":"XLX026 guarded repeater metadata verification"})
        with urllib.request.urlopen(req,timeout=12) as response:
            if response.status!=200:raise RuntimeError("HTTP health check failed: "+url)
            print("HTTP",response.status,url)

def backup_app():
    folder=BACKUP_ROOT/("REPEATER_NETWORK_METADATA_"+datetime.now().strftime("%Y%m%d_%H%M%S"))
    folder.mkdir(mode=0o700,parents=True,exist_ok=False)
    target=folder/"app.js"
    shutil.copy2(APP,target)
    manifest={"created_at":datetime.now().astimezone().isoformat(),"baseline_app_sha256":BASELINE["app"],"backup_app_sha256":digest(target),"file":str(APP)}
    (folder/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
    os.chmod(folder/"manifest.json",0o600)
    return folder

def atomic_write(content):
    tmp=APP.with_name("app.js.repeater-metadata.tmp")
    tmp.write_text(content,encoding="utf-8")
    st=os.stat(APP)
    os.chmod(tmp,stat.S_IMODE(st.st_mode));os.chown(tmp,st.st_uid,st.st_gid)
    os.replace(tmp,APP)

def rollback(folder):
    manifest_path=folder/"manifest.json";backup=folder/"app.js"
    if not manifest_path.is_file() or not backup.is_file():raise RuntimeError("Rollback backup/manifest missing")
    manifest=json.loads(manifest_path.read_text(encoding="utf-8"))
    if digest(backup)!=manifest.get("backup_app_sha256"):raise RuntimeError("Backup hash verification failed")
    tmp=APP.with_name("app.js.rollback.tmp")
    shutil.copy2(backup,tmp);os.replace(tmp,APP)
    check_js(APP)
    if digest(APP)!=manifest.get("baseline_app_sha256"):raise RuntimeError("Rollback did not restore the exact baseline app.js")
    print("ROLLBACK PASS — app.js restored; common.php, index.php, weather and services untouched.")
    print("Backup:",folder)

def main():
    parser=argparse.ArgumentParser()
    group=parser.add_mutually_exclusive_group()
    group.add_argument("--dry-run",action="store_true")
    group.add_argument("--apply",action="store_true")
    group.add_argument("--rollback",action="store_true")
    parser.add_argument("--backup-dir",default="")
    args=parser.parse_args()
    if os.geteuid()!=0:raise SystemExit("Run as root through authorized SentinelX.")
    if args.rollback:
        if not args.backup_dir:raise SystemExit("--rollback requires --backup-dir")
        rollback(Path(args.backup_dir));return
    live=validate_live_overlay()
    patched=patch_app(live["app"])
    with tempfile.TemporaryDirectory(prefix="xlx026-repeater-meta-",dir=str(BACKUP_ROOT)) as tmp:
        staged=Path(tmp)/"app.js"
        staged.write_text(patched,encoding="utf-8")
        check_js(staged)
        print("DRY-RUN PASS — existing backend matcher, LINK, distance and standby-weather overlay verified.")
        print("Only planned change: add RadioID registered networks and DMR color code to repeater details.")
        print("Staged app.js SHA-256:",digest(staged))
    if not args.apply:
        print("No production file was written.")
        return
    status_url="https://xlx026.net/api/status.php?ts=predeploy"
    with urllib.request.urlopen(status_url,timeout=12) as response:
        status=json.load(response)
    active=int(status.get("active_count",0))
    if active>0:raise RuntimeError(f"Refusing deployment during active TX ({active}). Retry during standby.")
    if run(["systemctl","is-active","xlxd"]).stdout.strip()!="active":raise RuntimeError("xlxd is not active")
    pid_before=run(["systemctl","show","-p","MainPID","--value","xlxd"]).stdout.strip()
    backup=backup_app()
    try:
        atomic_write(patched)
        check_js(APP)
        health_check()
        if run(["systemctl","is-active","xlxd"]).stdout.strip()!="active":raise RuntimeError("xlxd became inactive")
        pid_after=run(["systemctl","show","-p","MainPID","--value","xlxd"]).stdout.strip()
        if pid_before!=pid_after:raise RuntimeError("XLXD PID changed unexpectedly")
        print("APPLY PASS — only assets/app.js changed; no service restart.")
        print("XLXD PID before/after:",pid_before,pid_after)
        print("Rollback backup:",backup)
    except Exception:
        print("Verification failed; restoring app.js.")
        rollback(backup)
        raise

if __name__=="__main__":
    main()
