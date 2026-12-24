#!/usr/bin/env python3
"""Passive 15-day XLX026 soak monitor. Never changes radio services/configuration."""
import datetime as dt, json, os, pathlib, re, shutil, socket, subprocess, sys, time

BASE = pathlib.Path("/var/lib/xlx026-soak15")
STATE = BASE / "state.json"
SAMPLES = BASE / "samples.jsonl"
EVENTS = BASE / "events.jsonl"
SERVICES = [
    "xlxd.service", "xlx-softambe.service", "xlx-dmr-normalizer.service",
    "xlx-vu-tap.service", "xlx026-health-monitor.service",
    "xlx-dmr-data-monitor.service", "xlx-ysf-data-monitor.service",
    "xlx026-telegram-monitor.service", "nginx.service", "php8.2-fpm.service",
]
UNITS = [
    "xlxd.service", "xlx-softambe.service", "xlx-dmr-normalizer.service",
    "xlx-vu-tap.service", "xlx026-health-monitor.service",
    "xlx-dmr-data-monitor.service", "xlx-ysf-data-monitor.service",
    "xlx026-telegram-monitor.service", "nginx.service", "php8.2-fpm.service",
]
PATTERN = re.compile(
    r"ambed|transcod|packet.*lost|lost.*packet|receive buffer|InErrors|RcvbufErrors|SndbufErrors|"
    r"\berror\b|\bfailed\b|\bwarning\b|overrun|dropped|\bdrop\b|\bcrc\b|\bber\b|oom|segfault|"
    r"timeout|reset|disconnect|reconnect|heartbeat|offline|unavailable|denied|stream open|"
    r"stream closed|packets lost", re.I
)
LOSS = re.compile(r"(\d+)\s+of\s+(\d+)\s+packets?\s+lost", re.I)

def now():
    return dt.datetime.now().astimezone()

def run(args, timeout=8):
    try:
        p = subprocess.run(args, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                           timeout=timeout, check=False)
        return {"rc": p.returncode, "out": p.stdout.strip()[:2000000]}
    except Exception as e:
        return {"rc": 999, "out": f"{type(e).__name__}: {e}"}

def load_state():
    if STATE.exists():
        return json.loads(STATE.read_text())
    t = now()
    return {
        "start": t.isoformat(),
        "end": (t + dt.timedelta(days=15)).isoformat(),
        "timezone": "America/Sao_Paulo",
        "last_cursors": [],
        "samples": 0,
        "events": 0,
        "baseline": {
            "xlxd_sha256": run(["sha256sum", "/xlxd/xlxd"])["out"],
            "xlxd_pid": run(["systemctl", "show", "xlxd.service", "-p", "MainPID", "--value"])["out"],
            "xombe_pid": run(["systemctl", "show", "xlx-softambe.service", "-p", "MainPID", "--value"])["out"],
        },
    }

def save_state(s):
    tmp = STATE.with_suffix(".tmp")
    tmp.write_text(json.dumps(s, ensure_ascii=False, indent=2) + "\n")
    os.chmod(tmp, 0o600)
    tmp.replace(STATE)

def service_state(unit):
    r = run(["systemctl", "show", unit, "-p", "LoadState", "-p", "ActiveState",
             "-p", "SubState", "-p", "MainPID", "-p", "NRestarts", "-p", "Result", "--no-pager"])
    d = {}
    for line in r["out"].splitlines():
        if "=" in line:
            k, v = line.split("=", 1); d[k] = v
    return d

def netdev():
    out = {}
    try:
        for line in pathlib.Path("/proc/net/dev").read_text().splitlines()[2:]:
            if ":" not in line: continue
            name, raw = line.split(":", 1); v = [int(x) for x in raw.split()]
            if len(v) >= 16:
                out[name.strip()] = {"rx_bytes":v[0],"rx_packets":v[1],"rx_errors":v[2],
                                     "rx_dropped":v[3],"tx_bytes":v[8],"tx_packets":v[9],
                                     "tx_errors":v[10],"tx_dropped":v[11]}
    except Exception as e: out["error"] = str(e)
    return out

def snmp_udp():
    try:
        lines = pathlib.Path("/proc/net/snmp").read_text().splitlines()
        for i in range(len(lines)-1):
            if lines[i].startswith("Udp:") and lines[i+1].startswith("Udp:"):
                h, v = lines[i].split()[1:], lines[i+1].split()[1:]
                d = dict(zip(h, map(int, v)))
                return {k:d.get(k) for k in ("InDatagrams","NoPorts","InErrors","OutDatagrams","RcvbufErrors","SndbufErrors")}
    except Exception as e: return {"error":str(e)}
    return {}

def disk():
    r = run(["df","-P","/"])
    return r["out"]

def journal_events(state):
    found = []
    cursor_list = list(state.get("last_cursors", []))
    cursors = set(cursor_list)
    queries = []
    unit_cmd = ["journalctl"]
    for u in UNITS: unit_cmd += ["-u", u]
    unit_cmd += ["--since", "-6 minutes", "-o", "json", "--no-pager"]
    queries.append(unit_cmd)
    queries.append(["journalctl", "-k", "--since", "-6 minutes", "-o", "json", "--no-pager"])
    rc_all = 0
    for cmd in queries:
        r = run(cmd, timeout=12)
        if r["rc"] != 0: rc_all = r["rc"]
        for line in r["out"].splitlines():
            try: d = json.loads(line)
            except Exception: continue
            cur = d.get("__CURSOR")
            if cur and cur in cursors: continue
            msg = str(d.get("MESSAGE", ""))
            pri = int(d.get("PRIORITY", 7)) if str(d.get("PRIORITY", "7")).isdigit() else 7
            if msg.startswith("[UFW BLOCK]"):
                if cur:
                    cursor_list.append(cur)
                    cursors.add(cur)
                continue
            if pri <= 4 or PATTERN.search(msg):
                ts = d.get("__REALTIME_TIMESTAMP")
                when = dt.datetime.fromtimestamp(int(ts)/1_000_000, dt.timezone.utc).astimezone().isoformat() if ts else now().isoformat()
                unit = d.get("_SYSTEMD_UNIT") or ("kernel" if d.get("_TRANSPORT") == "kernel" else "unknown")
                loss = LOSS.search(msg)
                found.append({"time":when,"unit":unit,"priority":pri,"message":msg[:3000],
                              "lost":int(loss.group(1)) if loss else None,
                              "total":int(loss.group(2)) if loss else None})
            if cur and cur not in cursors:
                cursor_list.append(cur)
                cursors.add(cur)
    state["last_cursors"] = cursor_list[-2500:]
    if found:
        with EVENTS.open("a") as f:
            for e in found:
                f.write(json.dumps(e, ensure_ascii=False) + "\n")
        os.chmod(EVENTS, 0o600)
    return found, rc_all

def sample():
    BASE.mkdir(mode=0o700, parents=True, exist_ok=True)
    os.chmod(BASE,0o700)
    s = load_state()
    t = now()
    if t >= dt.datetime.fromisoformat(s["end"]):
        report("final")
        s["finished"] = t.isoformat(); save_state(s)
        run(["systemctl","stop","xlx026-soak15.timer"])
        print("SOAK15 finished; timer stopped.")
        return
    ev, journal_rc = journal_events(s)
    sv = {u:service_state(u) for u in SERVICES}
    api = run(["curl","-sk","--max-time","5","-H","Host: xlx026.net","https://127.0.0.1/api/live.php"])
    api_ok = False
    try: api_ok = json.loads(api["out"]).get("ok") is True
    except Exception: pass
    sample = {
        "time":t.isoformat(),"uptime":run(["uptime"])["out"],
        "loadavg":pathlib.Path("/proc/loadavg").read_text().strip(),
        "memory":run(["free","-b"])["out"],"disk_root":disk(),
        "services":sv,"udp":snmp_udp(),"interfaces":netdev(),
        "sockets":run(["ss","-s"])["out"],"udp_listeners":run(["ss","-lunp"])["out"],
        "api_live":{"ok":api_ok,"rc":api["rc"]},
        "journal_rc":journal_rc,"new_relevant_events":len(ev),
        "xlxd_sha256":run(["sha256sum","/xlxd/xlxd"])["out"],
        "xlxd_pid":sv.get("xlxd.service",{}).get("MainPID"),
        "xombe_pid":sv.get("xlx-softambe.service",{}).get("MainPID"),
    }
    # Store interval deltas for UDP and interface error counters.
    if SAMPLES.exists():
        try:
            prev=json.loads(SAMPLES.read_text().splitlines()[-1])
            delta={}
            old=prev.get("udp",{}); cur=sample.get("udp",{})
            keys=("InErrors","RcvbufErrors","SndbufErrors","NoPorts")
            delta["udp"]={k:(cur.get(k)-old.get(k) if isinstance(cur.get(k),int) and isinstance(old.get(k),int) else None) for k in keys}
            delta["interfaces"]={}
            for iface,vals in sample.get("interfaces",{}).items():
                ov=prev.get("interfaces",{}).get(iface,{})
                delta["interfaces"][iface]={k:(vals.get(k)-ov.get(k) if isinstance(vals.get(k),int) and isinstance(ov.get(k),int) else None) for k in ("rx_errors","rx_dropped","tx_errors","tx_dropped")}
            sample["counter_delta"]=delta
        except Exception as e:
            sample["counter_delta_error"]=str(e)
    else:
        sample["counter_delta"]={"first_sample":True}
    with SAMPLES.open("a") as f: f.write(json.dumps(sample,ensure_ascii=False)+"\n")
    os.chmod(SAMPLES,0o600)
    s["samples"] = int(s.get("samples",0))+1
    s["events"] = int(s.get("events",0))+len(ev)
    s["last_sample"] = t.isoformat()
    save_state(s)
    print(f"SOAK15 sample={s['samples']} new_events={len(ev)} api_ok={api_ok} xlxd={sv.get('xlxd.service',{}).get('ActiveState')} xombe={sv.get('xlx-softambe.service',{}).get('ActiveState')}")

def report(mode="daily"):
    BASE.mkdir(mode=0o700, parents=True, exist_ok=True)
    s = load_state()
    cutoff = now() - dt.timedelta(hours=24)
    evs = []
    if EVENTS.exists():
        for line in EVENTS.read_text().splitlines():
            try:
                e=json.loads(line)
                if dt.datetime.fromisoformat(e["time"]) >= cutoff: evs.append(e)
            except Exception: pass
    samples=[]
    if SAMPLES.exists():
        for line in SAMPLES.read_text().splitlines():
            try:
                x=json.loads(line)
                if dt.datetime.fromisoformat(x["time"]) >= cutoff: samples.append(x)
            except Exception: pass
    counts={}
    lost=total=0
    for e in evs:
        k=e["unit"]; counts[k]=counts.get(k,0)+1
        if e.get("lost") is not None: lost+=e["lost"]; total+=e.get("total") or 0
    timeouts=sum(1 for e in evs if re.search(r"ambed openstream timeout|stream opened without transcoding|transcoder unavailable",e["message"],re.I))
    streamopens=sum(1 for e in evs if re.search(r"ambed stream open on port",e["message"],re.I))
    apifails=sum(1 for x in samples if not x["api_live"]["ok"])
    failed_services={}
    for x in samples:
        for u,v in x["services"].items():
            if v.get("ActiveState") not in ("active","activating"):
                failed_services[u]=failed_services.get(u,0)+1
    latest=samples[-1] if samples else {}
    lines=[
      f"# XLX026 — relatório SOAK 15 dias ({mode})",
      f"- Gerado: {now().isoformat()}",
      f"- Janela analisada: {cutoff.isoformat()} até agora",
      f"- Coleta: {s.get('start')} até {s.get('end')}; amostras totais={s.get('samples')}; eventos relevantes totais={s.get('events')}",
      f"- Amostras últimas 24h: {len(samples)}; eventos relevantes: {len(evs)}",
      f"- Timeout AMBED/transcoder: {timeouts}; aberturas de stream AMBED registradas: {streamopens}",
      f"- Pacotes perdidos explícitos: {lost}/{total}" if total else "- Pacotes perdidos explícitos: nenhum contador encontrado nos logs desta janela",
      f"- Falhas API Live nas amostras: {apifails}",
      f"- Amostras com serviços fora de active: {json.dumps(failed_services,ensure_ascii=False)}",
      f"- Eventos por unidade: {json.dumps(counts,ensure_ascii=False)}",
      f"- Última amostra: {latest.get('time','indisponível')}",
      f"- Estado atual XLXD: {latest.get('services',{}).get('xlxd.service',{})}",
      f"- Estado atual XOMBE: {latest.get('services',{}).get('xlx-softambe.service',{})}",
      f"- UDP kernel atual: {json.dumps(latest.get('udp',{}),ensure_ascii=False)}",
      f"- Delta de erros UDP/rede desde a amostra anterior: {json.dumps(latest.get('counter_delta',{}),ensure_ascii=False)}",
      f"- Interfaces atuais: {json.dumps(latest.get('interfaces',{}),ensure_ascii=False)}",
      "",
      "## Eventos relevantes (últimas 24h)",
    ]
    for e in evs[-200:]:
        lines.append(f"- {e['time']} [{e['unit']}] {e['message']}")
    lines += ["","## Política de ação","Coletor estritamente passivo. Não reinicia serviços, não altera configuração, áudio, protocolos, firewall, rede ou regras de TX. Correções precisam respeitar PROJECT_MASTER_SPEC, backup e rollback; core XLXD/XOMBE só após diagnóstico e teste específico."]
    out=BASE/f"report-{now().strftime('%Y%m%d-%H%M%S')}.md"
    out.write_text("\n".join(lines)+"\n"); os.chmod(out,0o600)
    (BASE/"latest-report.txt").write_text(str(out)+"\n"); os.chmod(BASE/"latest-report.txt",0o600)
    print("\n".join(lines[:20]))
    print(f"REPORT_FILE={out}")

if __name__ == "__main__":
    cmd=sys.argv[1] if len(sys.argv)>1 else "sample"
    if cmd=="sample": sample()
    elif cmd=="report": report("daily")
    elif cmd=="final": report("final")
    elif cmd=="status":
        s=load_state(); print(json.dumps(s,ensure_ascii=False,indent=2))
    else: raise SystemExit("usage: xlx026-soak15.py [sample|report|final|status]")
