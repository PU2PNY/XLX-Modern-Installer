#!/usr/bin/env python3
import hashlib
import json
import os
import re
import sqlite3
import subprocess
import tempfile
from collections import Counter
from datetime import datetime, timedelta
from pathlib import Path

D = Path(os.getenv("XLX_RANK_DIR", "/var/lib/xlx-ranking"))
DB = D / "ranking.sqlite3"
OUT = D / "ranking.json"
JOURNAL_UNIT = os.getenv("XLX_RANK_JOURNAL_UNIT", "xlxd")
OPEN_LEGACY = re.compile(
    r"Opening stream on module\s+(\S+)\s+for client\s+(\S+)(?:\s+\S+)?\s+with sid\s+(\d+)",
    re.I,
)
OPEN_CURRENT = re.compile(
    r"Opening stream on module\s+(\S+)\s+for\s+(\S+)(?:\s+\S+)?\s*/.*?\bwith sid\s+(\d+)",
    re.I,
)
CLOSE = re.compile(r"Closing stream of module\s+(\S+)", re.I)
CONNECTION_OPEN = re.compile(
    r"^New client\s+(?P<callsign>\S+)(?:\s+(?P<suffix>\S+))?\s+at\s+"
    r"(?P<endpoint>\S+)\s+added with protocol\s+(?P<protocol>\S+)"
    r"(?:\s+on module\s+(?P<module>\S+))?$",
    re.I,
)
CONNECTION_CLOSE = re.compile(
    r"^Client\s+(?P<callsign>\S+)(?:\s+(?P<suffix>\S+))?\s+at\s+"
    r"(?P<endpoint>\S+)\s+removed with protocol\s+(?P<protocol>\S+)"
    r"(?:\s+on module\s+(?P<module>\S+))?$",
    re.I,
)


def xlxd_self_addresses():
    """Use the same local ExecStart address evidence as the Conectados page."""
    addresses = set()
    for path in (
        "/etc/systemd/system/xlxd.service",
        "/lib/systemd/system/xlxd.service",
        "/usr/lib/systemd/system/xlxd.service",
    ):
        try:
            raw = Path(path).read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        match = re.search(
            r"^\s*ExecStart=.*?\s+XLX[A-Z0-9]{3}\s+([^\s]+)\s+[^\s]+",
            raw,
            re.I | re.M,
        )
        if match:
            address = match.group(1).strip("[]")
            if address:
                addresses.add(address)
    return addresses


def parse_connection(message, realtime_microseconds, self_addresses=()):
    """Parse authoritative XLXD client add/remove events without retaining IPs."""
    for event_type, pattern in (
        ("connected", CONNECTION_OPEN),
        ("disconnected", CONNECTION_CLOSE),
    ):
        match = pattern.search(message.strip())
        if not match:
            continue
        protocol = match.group("protocol").upper()
        endpoint = match.group("endpoint").strip("[]")
        # Internal DExtra nodes on the reflector's own endpoint are not user stations.
        if protocol in {"DEXTRA", "DE"} and endpoint in self_addresses:
            return None
        callsign = match.group("callsign").upper()
        suffix = (match.group("suffix") or "").upper()
        module = (match.group("module") or "").upper()
        event_id = hashlib.sha1(
            f"{realtime_microseconds}|{event_type}|{message}".encode()
        ).hexdigest()
        return (
            event_id,
            int(realtime_microseconds // 1000000),
            event_type,
            callsign,
            suffix,
            protocol,
            module,
        )
    return None


def parse_open(message):
    """Parse legacy and current XLXD opening-stream journal formats."""
    match = OPEN_LEGACY.search(message) or OPEN_CURRENT.search(message)
    if not match:
        return None
    return match.group(1).upper(), match.group(2).upper(), match.group(3)


def first_journal():
    p = subprocess.Popen(
        ["journalctl", "-u", JOURNAL_UNIT, "--no-pager", "-o", "json"],
        stdout=subprocess.PIPE,
        text=True,
    )
    try:
        line = p.stdout.readline()
        if not line:
            return None
        return int(json.loads(line)["__REALTIME_TIMESTAMP"]) // 1000000
    finally:
        p.terminate()


def journal(since, self_addresses=None):
    """Read the original TX overlap window and its connection events."""
    self_addresses = self_addresses or set()
    tz = datetime.now().astimezone().tzinfo
    text = datetime.fromtimestamp(max(0, since - 7200), tz).strftime("%Y-%m-%d %H:%M:%S")
    p = subprocess.Popen(
        ["journalctl", "-u", JOURNAL_UNIT, "--since", text, "--no-pager", "-o", "json"],
        stdout=subprocess.PIPE,
        text=True,
    )
    active = {}
    result = []
    connection_result = []
    for line in p.stdout:
        try:
            obj = json.loads(line)
            msg = str(obj.get("MESSAGE", ""))
            micro = int(obj["__REALTIME_TIMESTAMP"])
        except (ValueError, KeyError, TypeError, json.JSONDecodeError):
            continue
        ts = micro / 1000000
        connection_event = parse_connection(msg, micro, self_addresses)
        if connection_event:
            connection_result.append(connection_event)
        # Preserve the existing TX parser and its full two-hour overlap unchanged.
        opened = parse_open(msg)
        if opened:
            module, callsign, sid = opened
            active[module] = (ts, micro, callsign, sid)
            continue
        match = CLOSE.search(msg)
        if match:
            module = match.group(1).upper()
            opened = active.pop(module, None)
            if not opened:
                continue
            duration = int(round(ts - opened[0]))
            if duration < 0 or duration > 7200:
                continue
            key = f"{opened[1]}|{module}|{opened[2]}|{opened[3]}"
            result.append(
                (
                    hashlib.sha1(key.encode()).hexdigest(),
                    int(opened[0]),
                    int(ts),
                    duration,
                    opened[2],
                    module,
                    opened[3],
                )
            )
    p.wait()
    if p.returncode:
        raise RuntimeError("journalctl failed")
    return result, connection_result


def connection_journal(since, self_addresses=None):
    """Backfill only XLXD add/remove records from the retained journal."""
    self_addresses = self_addresses or set()
    tz = datetime.now().astimezone().tzinfo
    text = datetime.fromtimestamp(max(0, since - 7200), tz).strftime("%Y-%m-%d %H:%M:%S")
    p = subprocess.Popen(
        [
            "journalctl", "-u", JOURNAL_UNIT, "--since", text,
            "--grep=^(New client |Client .* removed with protocol)",
            "--no-pager", "-o", "json",
        ],
        stdout=subprocess.PIPE,
        text=True,
    )
    result = []
    for line in p.stdout:
        try:
            obj = json.loads(line)
            message = str(obj.get("MESSAGE", ""))
            micro = int(obj["__REALTIME_TIMESTAMP"])
        except (ValueError, KeyError, TypeError, json.JSONDecodeError):
            continue
        event = parse_connection(message, micro, self_addresses)
        if event and event[1] >= since:
            result.append(event)
    p.wait()
    if p.returncode:
        raise RuntimeError("journalctl connection backfill failed")
    return result


def top(counter, limit=10):
    return [{"label": key, "value": int(value)} for key, value in counter.most_common(limit)]


def stats(conn, start, tz, end=None):
    tx = Counter()
    airtime = Counter()
    hours = Counter()
    modules = Counter()
    total = 0
    query = "SELECT start_ts,duration,callsign,module FROM tx WHERE start_ts>=?"
    params = [start]
    if end is not None:
        query += " AND start_ts<?"
        params.append(end)
    rows = conn.execute(query, params)
    for started, duration, callsign, module in rows:
        tx[callsign] += 1
        airtime[callsign] += duration
        total += duration
        hours[datetime.fromtimestamp(started, tz).strftime("%H:00")] += 1
        if module:
            modules["Módulo " + module] += 1
    return {
        "start_ts": start,
        "tx_count": sum(tx.values()),
        "airtime_seconds": total,
        "unique_callsigns": len(tx),
        "top_tx": top(tx),
        "top_airtime": top(airtime),
        "hours": top(hours, 8),
        "modules": top(modules, 8),
    }


def connection_stats(conn, start, end, source_start, backfill_complete):
    rows = conn.execute(
        """
        SELECT event_type, COUNT(*),
               COUNT(DISTINCT callsign || char(31) || COALESCE(suffix, ''))
        FROM connection_events
        WHERE event_ts >= ? AND event_ts < ?
        GROUP BY event_type
        """,
        (start, end),
    )
    values = {
        "connected": {"events": 0, "stations": 0},
        "disconnected": {"events": 0, "stations": 0},
    }
    for event_type, events, stations in rows:
        if event_type in values:
            values[event_type] = {"events": int(events), "stations": int(stations)}
    return {
        "start_ts": start,
        "end_ts": end,
        "connected_events": values["connected"]["events"],
        "disconnected_events": values["disconnected"]["events"],
        "connected_stations": values["connected"]["stations"],
        "disconnected_stations": values["disconnected"]["stations"],
        "coverage_complete": bool(
            backfill_complete and source_start is not None and source_start <= start
        ),
    }


def atomic(data):
    fd, tmp = tempfile.mkstemp(dir=D, prefix="ranking-", suffix=".tmp")
    with os.fdopen(fd, "w", encoding="utf8") as handle:
        json.dump(data, handle, ensure_ascii=False, separators=(",", ":"))
        handle.flush()
        os.fsync(handle.fileno())
    os.chmod(tmp, 0o644)
    os.replace(tmp, OUT)


def main():
    D.mkdir(parents=True, exist_ok=True)
    os.chmod(D, 0o755)

    now = datetime.now().astimezone()
    tz = now.tzinfo
    now_ts = int(now.timestamp())
    today = now.replace(hour=0, minute=0, second=0, microsecond=0)
    yesterday = today - timedelta(days=1)
    week = now - timedelta(days=7)
    month = today.replace(day=1)
    year = today.replace(month=1, day=1)

    conn = sqlite3.connect(DB)
    conn.executescript(
        """
        PRAGMA journal_mode=WAL;
        CREATE TABLE IF NOT EXISTS tx(
          id TEXT PRIMARY KEY,start_ts INTEGER,end_ts INTEGER,duration INTEGER,
          callsign TEXT,module TEXT,sid TEXT);
        CREATE INDEX IF NOT EXISTS tx_start ON tx(start_ts);
        CREATE TABLE IF NOT EXISTS connection_events(
          id TEXT PRIMARY KEY,event_ts INTEGER NOT NULL,event_type TEXT NOT NULL,
          callsign TEXT NOT NULL,suffix TEXT NOT NULL,protocol TEXT NOT NULL,module TEXT NOT NULL
        );
        CREATE INDEX IF NOT EXISTS connection_events_ts ON connection_events(event_ts);
        CREATE TABLE IF NOT EXISTS meta(k TEXT PRIMARY KEY,v TEXT);
        """
    )

    def get(key):
        row = conn.execute("SELECT v FROM meta WHERE k=?", (key,)).fetchone()
        return row[0] if row else None

    def put(key, value):
        conn.execute(
            "INSERT INTO meta VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v",
            (key, str(value)),
        )

    first = get("first_journal")
    if first is None:
        first = first_journal()
        if first is not None:
            put("first_journal", first)

    last = get("last_scan")
    earliest_required = min(
        int(week.timestamp()),
        int(month.timestamp()),
        int(year.timestamp()),
    )
    start = earliest_required if not last else max(earliest_required, int(last) - 7200)

    connection_backfill_complete = get("connection_backfill_done") == "1"
    connection_source_start = get("connection_source_start")
    if connection_source_start is None and first is not None:
        connection_source_start = max(int(first), now_ts - 7 * 86400)
        put("connection_source_start", connection_source_start)
    elif connection_source_start is not None:
        connection_source_start = int(connection_source_start)

    self_addresses = xlxd_self_addresses()
    tx_events, connection_events = journal(
        start,
        self_addresses=self_addresses,
    )
    if not connection_backfill_complete and connection_source_start is not None:
        connection_events.extend(connection_journal(connection_source_start, self_addresses))
        connection_backfill_complete = True
    for event in tx_events:
        conn.execute("INSERT OR IGNORE INTO tx VALUES(?,?,?,?,?,?,?)", event)
    for event in connection_events:
        conn.execute(
            "INSERT OR IGNORE INTO connection_events VALUES(?,?,?,?,?,?,?)",
            event,
        )

    # The filtered backfill completed successfully, even if journald had no readable start marker.
    if connection_backfill_complete:
        put("connection_backfill_done", 1)
    conn.execute("DELETE FROM tx WHERE start_ts<?", (now_ts - 400 * 86400,))
    conn.execute(
        "DELETE FROM connection_events WHERE event_ts<?",
        (now_ts - 400 * 86400,),
    )
    put("last_scan", now_ts)
    conn.commit()

    source_start = int(first) if first else None
    connection_periods = {
        "today": connection_stats(
            conn, int(today.timestamp()), now_ts,
            connection_source_start, connection_backfill_complete,
        ),
        "yesterday": connection_stats(
            conn, int((today - timedelta(days=1)).timestamp()), int(today.timestamp()),
            connection_source_start, connection_backfill_complete,
        ),
        "week": connection_stats(
            conn, int(week.timestamp()), now_ts,
            connection_source_start, connection_backfill_complete,
        ),
        "month": connection_stats(
            conn, int(month.timestamp()), now_ts,
            connection_source_start, connection_backfill_complete,
        ),
        "year": connection_stats(
            conn, int(year.timestamp()), now_ts,
            connection_source_start, connection_backfill_complete,
        ),
    }
    payload = {
        "ok": True,
        "version": 3,
        "generated_at": now_ts,
        "coverage": {
            "source_start": source_start,
            "today_complete": bool(source_start and source_start <= int(today.timestamp())),
            "yesterday_complete": bool(source_start and source_start <= int(yesterday.timestamp())),
            "week_complete": bool(source_start and source_start <= int(week.timestamp())),
            "month_complete": bool(source_start and source_start <= int(month.timestamp())),
            "year_complete": bool(source_start and source_start <= int(year.timestamp())),
        },
        "periods": {
            "today": stats(conn, int(today.timestamp()), tz),
            "yesterday": stats(conn, int(yesterday.timestamp()), tz, int(today.timestamp())),
            "week": stats(conn, int(week.timestamp()), tz),
            "month": stats(conn, int(month.timestamp()), tz),
            "year": stats(conn, int(year.timestamp()), tz),
        },
        "connection_activity": {
            "source_start": connection_source_start,
            "source_start_label": (
                datetime.fromtimestamp(connection_source_start, tz).strftime("%d/%m/%Y")
                if connection_source_start is not None else None
            ),
            "backfill_complete": bool(connection_backfill_complete),
            "periods": connection_periods,
        },
    }
    atomic(payload)
    os.chmod(DB, 0o600)
    print(
        "Today:", payload["periods"]["today"]["tx_count"],
        "| 7 days:", payload["periods"]["week"]["tx_count"],
        "| Month:", payload["periods"]["month"]["tx_count"],
        "| Year:", payload["periods"]["year"]["tx_count"],
    )
    conn.close()


if __name__ == "__main__":
    main()
