#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
COLLECTOR="$ROOT/dashboard/install/ranking-v2-collector.py"
VIEW="$ROOT/dashboard/ranking-v2-view.php"

python3 - "$COLLECTOR" "$VIEW" <<'PY'
import sqlite3
import sys

collector_path, view_path = sys.argv[1:3]
namespace = {"__name__": "ranking_collector_test"}
source = open(collector_path, encoding="utf-8").read()
exec(compile(source, collector_path, "exec"), namespace)

parse_connection = namespace["parse_connection"]
connection_stats = namespace["connection_stats"]
transmission_stats = namespace["stats"]

self_addresses = {"203.0.113.10"}
connected_a = parse_connection(
    "New client PU2AAA B at 192.0.2.1 added with protocol YSF on module C",
    1_000_000,
    self_addresses,
)
connected_a_again = parse_connection(
    "New client PU2AAA B at 192.0.2.1 added with protocol DMRMmdvm",
    2_000_000,
    self_addresses,
)
connected_b = parse_connection(
    "New client PU2BBB C at 192.0.2.2 added with protocol DCS on module D",
    3_000_000,
    self_addresses,
)
disconnected_a = parse_connection(
    "Client PU2AAA B at 192.0.2.1 removed with protocol YSF on module C",
    4_000_000,
    self_addresses,
)
disconnected_b = parse_connection(
    "Client PU2BBB C at 192.0.2.2 removed with protocol DCS on module D",
    5_000_000,
    self_addresses,
)
boundary_event = parse_connection(
    "New client PU2CCC B at 192.0.2.3 added with protocol YSF on module C",
    10_000_000,
    self_addresses,
)

assert connected_a and connected_a[2:] == ("connected", "PU2AAA", "B", "YSF", "C")
assert connected_a_again and connected_a_again[2:6] == ("connected", "PU2AAA", "B", "DMRMMDVM")
assert disconnected_a and disconnected_a[2] == "disconnected"
assert parse_connection(
    "DCS connect packet for module C from PU2AAA B at 192.0.2.1",
    6_000_000,
    self_addresses,
) is None
assert parse_connection("Monitor socket connected with 192.0.2.1", 7_000_000, self_addresses) is None
assert parse_connection(
    "New client XLX026 D at 203.0.113.10 added with protocol DExtra on module B",
    8_000_000,
    self_addresses,
) is None
assert parse_connection(
    "New client KF8DQE D at 108.200.7.252 added with protocol DExtra on module B",
    9_000_000,
    self_addresses,
) is not None

conn = sqlite3.connect(":memory:")
conn.execute("""
CREATE TABLE connection_events(
 id TEXT PRIMARY KEY,event_ts INTEGER NOT NULL,event_type TEXT NOT NULL,
 callsign TEXT NOT NULL,suffix TEXT NOT NULL,protocol TEXT NOT NULL,module TEXT NOT NULL
)
""")
for event in (connected_a, connected_a_again, connected_b, disconnected_a, disconnected_b, boundary_event):
    conn.execute("INSERT OR IGNORE INTO connection_events VALUES(?,?,?,?,?,?,?)", event)
# Replaying the same journal event must not inflate the count.
conn.execute("INSERT OR IGNORE INTO connection_events VALUES(?,?,?,?,?,?,?)", connected_a)

stats = connection_stats(conn, 0, 10, 0, True)
assert stats["connected_events"] == 3, stats
assert stats["connected_stations"] == 2, stats
assert stats["disconnected_events"] == 2, stats
assert stats["disconnected_stations"] == 2, stats
assert stats["coverage_complete"] is True
assert connection_stats(conn, 0, 10, 20, True)["coverage_complete"] is False
assert len(connected_a) == 7 and "192.0.2.1" not in connected_a
assert "now_ts - 7 * 86400" in source, "initial backfill must stay bounded to seven days"
assert '"source_start_label"' in source, "coverage date must use server timezone"
assert "connection_source_start is None and first is not None" in source, "missing journal must not be reported as complete coverage"

# Yesterday must be a closed local-day interval [yesterday, today), not all rows after midnight.
tx_conn = sqlite3.connect(":memory:")
tx_conn.execute("CREATE TABLE tx(id TEXT,start_ts INTEGER,duration INTEGER,callsign TEXT,module TEXT)")
tx_conn.executemany(
    "INSERT INTO tx VALUES(?,?,?,?,?)",
    [("before", 9, 100, "PU2AAA", "A"), ("y1", 10, 60, "PU2AAA", "A"),
     ("y2", 19, 30, "PU2BBB", "B"), ("today", 20, 90, "PU2CCC", "C")],
)
from datetime import timezone
yesterday_stats = transmission_stats(tx_conn, 10, timezone.utc, 20)
assert yesterday_stats["tx_count"] == 2, yesterday_stats
assert yesterday_stats["airtime_seconds"] == 90, yesterday_stats
assert yesterday_stats["unique_callsigns"] == 2, yesterday_stats
assert '"yesterday": stats(conn, int(yesterday.timestamp()), tz, int(today.timestamp()))' in source
assert '"yesterday_complete"' in source

view = open(view_path, encoding="utf-8").read()
for required in (
    'data-p="today"',
    'data-p="yesterday"',
    'data-p="week"',
    'data-p="month"',
    'data-p="year"',
    'id="rv2Users"',
    'id="rv2ConnectedStations"',
):
    assert required in view, required
for removed in (
    "rv2-connection-summary",
    "rv2DisconnectedStations",
    "rv2DisconnectedEvents",
    "rv2YesterdayConnections",
    "data-cp=",
):
    assert removed not in view, removed
assert view.count("setInterval(load,60000)") == 1, "ranking must reuse the existing refresh cycle"
assert view.count('class="rv2-box"') == 4, "ranking must display exactly four existing-style summary boxes"
assert view.index('data-p="today"') < view.index('data-p="yesterday"') < view.index('data-p="week"') < view.index('data-p="month"') < view.index('data-p="year"')
print("[OK] XLXD connection parsing, dedupe, unique stations, period boundaries and coverage")
print("[OK] Yesterday TX statistics use a closed local-day interval")
print("[OK] Ranking has five period filters and four compact summary boxes; no disconnect card")
PY
