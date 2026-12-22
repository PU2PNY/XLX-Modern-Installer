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

view = open(view_path, encoding="utf-8").read()
for required in (
    'id="rv2YesterdayConnections"',
    'id="rv2ConnectedStations"',
    'id="rv2DisconnectedStations"',
    'data-cp="today"',
    'data-cp="yesterday"',
    'data-cp="week"',
    'data-cp="month"',
    'data-cp="year"',
    "connection_activity",
    "Desconexões incluem encerramentos normais e timeouts/keepalive.",
):
    assert required in view, required
assert view.count("setInterval(load,60000)") == 1, "connection cards must reuse the existing refresh cycle"
print("[OK] XLXD connection/disconnection parsing, dedupe, unique stations, period boundaries and coverage")
print("[OK] Ranking connection cards and filters reuse the existing 60-second refresh")
PY
