#!/usr/bin/env python3
"""Read-only dashboard/export adapter for the private XLX026 SOAK15 collector."""
import collections, datetime as dt, io, json, os, pathlib, re, sys, tarfile

BASE = pathlib.Path(os.environ.get("XLX026_SOAK15_BASE", "/var/lib/xlx026-soak15"))
STATE = BASE / "state.json"
SAMPLES = BASE / "samples.jsonl"
EVENTS = BASE / "events.jsonl"
WINDOWS = {"24h": 24, "7d": 24 * 7, "15d": 24 * 15}
LOSS_TIMEOUT = re.compile(r"ambed openstream timeout|stream opened without transcoding|transcoder unavailable", re.I)
STREAM_OPEN = re.compile(r"ambed stream open on port|stream open from|opened stream", re.I)
STREAM_CLOSE = re.compile(r"stream .*closed|closed stream|stream close", re.I)
KEEPALIVE = re.compile(r"keepalive timeout|disconnect|disconnected|reconnect", re.I)
MONITOR_SOCKET = re.compile(r"monitor socket", re.I)


def parse_time(value):
    try:
        d = dt.datetime.fromisoformat(str(value))
        return d if d.tzinfo else d.astimezone()
    except Exception:
        return None


def read_jsonl(path):
    if not path.is_file():
        return
    with path.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            if line.strip():
                try:
                    yield json.loads(line)
                except Exception:
                    continue


def load_state():
    try:
        data = json.loads(STATE.read_text(encoding="utf-8"))
        return data if isinstance(data, dict) else {}
    except Exception:
        return {}


def load_report_path():
    try:
        p = pathlib.Path((BASE / "latest-report.txt").read_text().strip())
        if p.parent.resolve() == BASE.resolve() and p.is_file():
            return p
    except Exception:
        pass
    files = sorted(BASE.glob("report-*.md"), key=lambda p: p.stat().st_mtime, reverse=True)
    return files[0] if files else None


def parse_load(sample):
    try:
        return float(str(sample.get("loadavg", "")).split()[0])
    except Exception:
        return None


def parse_memory(sample):
    raw = str(sample.get("memory", ""))
    for line in raw.splitlines():
        cols = line.split()
        if cols and cols[0] == "Mem:" and len(cols) >= 7:
            try:
                return {"total_bytes": int(cols[1]), "used_bytes": int(cols[2]),
                        "free_bytes": int(cols[3]), "available_bytes": int(cols[6])}
            except Exception:
                return {}
    return {}


def parse_disk(sample):
    raw = str(sample.get("disk_root", ""))
    lines = raw.splitlines()
    if len(lines) >= 2:
        cols = lines[-1].split()
        if len(cols) >= 6:
            return {"filesystem": cols[0], "size": cols[1], "used": cols[2],
                    "available": cols[3], "use_percent": cols[4], "mount": cols[5]}
    return {}


def category(message, unit):
    m = str(message)
    if LOSS_TIMEOUT.search(m): return "transcoder_timeout"
    if re.search(r"ambed stats|vocodec channel|jitter|late packets|unfilled packets", m, re.I): return "transcoder_stats"
    if re.search(r"\d+\s+of\s+\d+\s+packets?\s+lost", m, re.I): return "packet_stats"
    if STREAM_OPEN.search(m): return "stream_open"
    if STREAM_CLOSE.search(m): return "stream_close"
    if MONITOR_SOCKET.search(m): return "monitor_socket"
    if KEEPALIVE.search(m): return "keepalive_disconnect"
    if re.search(r"RcvbufErrors|SndbufErrors|receive buffer|buffer error|dropped|overrun|CRC|BER", m, re.I): return "network_buffer"
    if unit == "kernel": return "kernel"
    if re.search(r"\berror\b|\bfailed\b|\bwarning\b|segfault|oom", m, re.I): return "error_warning"
    return "other"


def dashboard(window):
    if window not in WINDOWS:
        raise SystemExit("invalid window")
    state = load_state()
    now = dt.datetime.now().astimezone()
    start = parse_time(state.get("start"))
    end = parse_time(state.get("end"))
    cutoff = now - dt.timedelta(hours=WINDOWS[window])
    if start and cutoff < start:
        cutoff = start

    samples_total = 0
    samples_window = 0
    api_failures = 0
    service_unhealthy = collections.Counter()
    service_first_restarts = {}
    service_last = {}
    udp_delta = collections.Counter()
    interface_delta = {}
    trend = collections.deque(maxlen=72)
    daily = {}
    latest = None
    for sample in read_jsonl(SAMPLES) or ():
        samples_total += 1
        stamp = parse_time(sample.get("time"))
        if stamp is None:
            continue
        latest = sample
        if stamp < cutoff:
            continue
        samples_window += 1
        day = stamp.date().isoformat()
        d = daily.setdefault(day, {"date": day, "samples": 0, "events": 0, "timeouts": 0, "packets_lost": 0})
        d["samples"] += 1
        if not (sample.get("api_live") or {}).get("ok", False):
            api_failures += 1
        for unit, service in (sample.get("services") or {}).items():
            if service.get("LoadState") == "not-found":
                continue
            if service.get("ActiveState") not in ("active", "activating"):
                service_unhealthy[unit] += 1
            try:
                restarts = int(service.get("NRestarts", 0))
                service_first_restarts.setdefault(unit, restarts)
                service_last[unit] = restarts
            except Exception:
                pass
        delta = sample.get("counter_delta") or {}
        for k, v in (delta.get("udp") or {}).items():
            if isinstance(v, int):
                udp_delta[k] += v
        for iface, vals in (delta.get("interfaces") or {}).items():
            acc = interface_delta.setdefault(iface, collections.Counter())
            for k, v in vals.items():
                if isinstance(v, int):
                    acc[k] += v
        rx_drop = sum(v.get("rx_dropped", 0) or 0 for v in (delta.get("interfaces") or {}).values())
        load = parse_load(sample)
        trend.append({"time": sample.get("time"), "load1": load,
                      "api_ok": bool((sample.get("api_live") or {}).get("ok")),
                      "udp_in_errors": (delta.get("udp") or {}).get("InErrors"),
                      "rx_drops": rx_drop,
                      "xlxd_active": (sample.get("services", {}).get("xlxd.service", {}).get("ActiveState") == "active")})

    events_total = 0
    events_window = 0
    event_categories = collections.Counter()
    event_units = collections.Counter()
    timeouts = stream_opens = stream_closes = keepalive_events = monitor_events = 0
    packets_lost = packets_total = 0
    recent = collections.deque(maxlen=100)
    for event in read_jsonl(EVENTS) or ():
        events_total += 1
        stamp = parse_time(event.get("time"))
        if stamp is None or stamp < cutoff:
            continue
        events_window += 1
        unit = str(event.get("unit", "unknown"))
        message = str(event.get("message", ""))
        cat = category(message, unit)
        event_categories[cat] += 1
        event_units[unit] += 1
        if cat == "transcoder_timeout": timeouts += 1
        if cat == "stream_open": stream_opens += 1
        if cat == "stream_close": stream_closes += 1
        if cat == "keepalive_disconnect": keepalive_events += 1
        if cat == "monitor_socket": monitor_events += 1
        if event.get("lost") is not None:
            try:
                packets_lost += int(event.get("lost", 0))
                packets_total += int(event.get("total", 0) or 0)
            except Exception:
                pass
        d = daily.setdefault(stamp.date().isoformat(), {"date": stamp.date().isoformat(), "samples": 0, "events": 0, "timeouts": 0, "packets_lost": 0})
        d["events"] += 1
        if cat == "transcoder_timeout": d["timeouts"] += 1
        if event.get("lost") is not None:
            d["packets_lost"] += int(event.get("lost", 0) or 0)
        recent.append({"time": event.get("time"), "unit": unit, "priority": event.get("priority"),
                       "category": cat, "message": message[:1500],
                       "lost": event.get("lost"), "total": event.get("total")})

    services = (latest or {}).get("services", {})
    restarts_delta = {u: max(0, service_last.get(u, n) - n) for u, n in service_first_restarts.items()}
    timer_state = "unknown"
    try:
        import subprocess
        p = subprocess.run(["systemctl", "is-active", "xlx026-soak15.timer"], capture_output=True, text=True, timeout=3)
        timer_state = p.stdout.strip() or "unknown"
    except Exception:
        pass
    elapsed = max(0, (now - start).total_seconds()) if start else 0
    duration = max(0, (end - start).total_seconds()) if start and end else 0
    remaining = max(0, (end - now).total_seconds()) if end else 0
    last_time = parse_time((latest or {}).get("time"))
    expected = int(duration // 300) if duration else 0
    return {
        "ok": bool(state and latest),
        "window": window,
        "collection": {"start": state.get("start"), "end": state.get("end"),
                       "timezone": state.get("timezone"), "finished": state.get("finished"),
                       "timer_state": timer_state},
        "progress": {"elapsed_seconds": int(elapsed), "duration_seconds": int(duration),
                     "remaining_seconds": int(remaining),
                     "percent": round(min(100, elapsed * 100 / duration), 1) if duration else 0,
                     "expected_samples": expected, "samples_total": samples_total,
                     "samples_window": samples_window, "events_total": events_total,
                     "events_window": events_window,
                     "last_sample": (latest or {}).get("time"),
                     "last_sample_age_seconds": int((now-last_time).total_seconds()) if last_time else None},
        "metrics": {"ambed_timeouts": timeouts, "stream_opens": stream_opens,
                    "stream_closes": stream_closes, "keepalive_disconnects": keepalive_events,
                    "monitor_socket_events": monitor_events, "packets_lost": packets_lost,
                    "packets_total": packets_total,
                    "packet_loss_percent": round(100*packets_lost/packets_total, 3) if packets_total else None,
                    "api_failures": api_failures,
                    "service_unhealthy_samples": dict(service_unhealthy),
                    "service_restart_deltas": restarts_delta,
                    "udp_counter_deltas": dict(udp_delta),
                    "interface_counter_deltas": {k:dict(v) for k,v in interface_delta.items()}},
        "services": services,
        "resources": {"loadavg": (latest or {}).get("loadavg"),
                      "memory": parse_memory(latest or {}),
                      "disk": parse_disk(latest or {}),
                      "uptime": (latest or {}).get("uptime")},
        "latest": latest or {},
        "event_categories": dict(event_categories),
        "event_units": dict(event_units),
        "daily": [daily[k] for k in sorted(daily)],
        "trend": list(trend),
        "events_recent": list(reversed(recent)),
        "baseline": {k:v for k,v in (state.get("baseline") or {}).items() if k in ("xlxd_sha256","xlxd_pid","xombe_pid")}
    }


def export_file(kind):
    files = {"events": EVENTS, "samples": SAMPLES}
    if kind in files:
        path = files[kind]
        if path.is_file():
            with path.open("rb") as f:
                while True:
                    chunk = f.read(1024 * 1024)
                    if not chunk: break
                    sys.stdout.buffer.write(chunk)
        return
    if kind == "report":
        p = load_report_path()
        if p:
            sys.stdout.write(p.read_text(encoding="utf-8", errors="replace"))
        return
    raise SystemExit("invalid export")


def export_bundle():
    state = load_state()
    state.pop("last_cursors", None)
    with tarfile.open(fileobj=sys.stdout.buffer, mode="w|gz") as tar:
        payload = json.dumps(state, ensure_ascii=False, indent=2).encode()
        info = tarfile.TarInfo("state.json")
        info.size = len(payload)
        info.mode = 0o600
        tar.addfile(info, io.BytesIO(payload))
        for name in ("samples.jsonl", "events.jsonl", "latest-report.txt"):
            p = BASE / name
            if p.is_file():
                tar.add(p, arcname=name, recursive=False)
        for p in sorted(BASE.glob("report-*.md")):
            tar.add(p, arcname=p.name, recursive=False)
        readme = ("XLX026 SOAK15 export\\n"
                  "Contains private operational telemetry and may include callsigns/IP addresses in event messages.\\n"
                  "Keep this archive private. It is not intended for public GitHub issues or PRs.\\n").encode()
        info = tarfile.TarInfo("README.txt")
        info.size = len(readme)
        info.mode = 0o600
        tar.addfile(info, io.BytesIO(readme))


if __name__ == "__main__":
    args = sys.argv[1:]
    if len(args) == 2 and args[0] == "dashboard":
        print(json.dumps(dashboard(args[1]), ensure_ascii=False, separators=(",", ":")))
    elif len(args) == 2 and args[0] == "export" and args[1] in ("events", "samples", "report"):
        export_file(args[1])
    elif args == ["export", "bundle"]:
        export_bundle()
    else:
        raise SystemExit("usage: xlx026-soak15-control.py dashboard 24h|7d|15d | export events|samples|report|bundle")
