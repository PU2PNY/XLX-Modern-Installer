#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
D="$ROOT/observability/soak15/xlx026-soak15-control.py"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/data"
export XLX026_SOAK15_BASE="$TMP/data"
python3 - "$TMP/data" <<'PY'
import datetime as dt, json, pathlib, sys
b=pathlib.Path(sys.argv[1]); now=dt.datetime.now().astimezone()
state={"start":(now-dt.timedelta(hours=2)).isoformat(),"end":(now+dt.timedelta(days=13)).isoformat(),
       "timezone":"America/Sao_Paulo","samples":2,"events":3,
       "last_cursors":["PRIVATE-CURSOR-MUST-NOT-EXPORT"],
       "baseline":{"xlxd_sha256":"abc","xlxd_pid":"123","xombe_pid":"456"}}
(b/"state.json").write_text(json.dumps(state))
samples=[
 {"time":(now-dt.timedelta(hours=1)).isoformat(),"api_live":{"ok":True},
  "services":{"xlxd.service":{"LoadState":"loaded","ActiveState":"active","SubState":"running","MainPID":"123","NRestarts":"0","Result":"success"}},
  "udp":{"InErrors":10,"RcvbufErrors":10,"SndbufErrors":0,"NoPorts":1},
  "interfaces":{"eth0":{"rx_errors":0,"rx_dropped":0,"tx_errors":0,"tx_dropped":0}},
  "counter_delta":{"udp":{"InErrors":0,"RcvbufErrors":0,"SndbufErrors":0,"NoPorts":0},
                   "interfaces":{"eth0":{"rx_errors":0,"rx_dropped":0,"tx_errors":0,"tx_dropped":0}}},
  "loadavg":"0.10 0.20 0.30 1/100 1234","memory":"Mem: 1000 500 200 0 300 400",
  "disk_root":"Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/vda1 10000 4000 6000 40% /"},
 {"time":now.isoformat(),"api_live":{"ok":True},
  "services":{"xlxd.service":{"LoadState":"loaded","ActiveState":"active","SubState":"running","MainPID":"123","NRestarts":"0","Result":"success"}},
  "udp":{"InErrors":10,"RcvbufErrors":10,"SndbufErrors":0,"NoPorts":1},
  "interfaces":{"eth0":{"rx_errors":0,"rx_dropped":0,"tx_errors":0,"tx_dropped":0}},
  "counter_delta":{"udp":{"InErrors":0,"RcvbufErrors":0,"SndbufErrors":0,"NoPorts":0},
                   "interfaces":{"eth0":{"rx_errors":0,"rx_dropped":0,"tx_errors":0,"tx_dropped":0}}},
  "loadavg":"0.10 0.20 0.30 1/100 1234","memory":"Mem: 1000 500 200 0 300 400",
  "disk_root":"Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/vda1 10000 4000 6000 40% /"}]
(b/"samples.jsonl").write_text("".join(json.dumps(x)+"\n" for x in samples))
events=[
 {"time":now.isoformat(),"unit":"xlxd.service","priority":4,"message":"ambed openstream timeout","lost":None,"total":None},
 {"time":now.isoformat(),"unit":"xlx-softambe.service","priority":6,"message":"0 of 19 packets lost","lost":0,"total":19},
 {"time":now.isoformat(),"unit":"xlxd.service","priority":6,"message":"ambed stream open on port 10136","lost":None,"total":None}]
(b/"events.jsonl").write_text("".join(json.dumps(x)+"\n" for x in events))
(b/"report-20261224-080000.md").write_text("test report\n")
(b/"latest-report.txt").write_text(str(b/"report-20261224-080000.md")+"\n")
PY
python3 "$D" dashboard 24h > "$TMP/dashboard.json"
python3 - "$TMP/dashboard.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
assert d["ok"] is True
assert d["progress"]["samples_window"] == 2
assert d["metrics"]["ambed_timeouts"] == 1
assert d["metrics"]["stream_opens"] == 1
assert d["metrics"]["packets_lost"] == 0
assert d["metrics"]["packets_total"] == 19
assert d["metrics"]["udp_counter_deltas"]["InErrors"] == 0
assert d["services"]["xlxd.service"]["ActiveState"] == "active"
assert "last_cursors" not in d
print("SOAK15 dashboard aggregation: PASS")
PY
python3 "$D" export events > "$TMP/events.jsonl"
python3 "$D" export samples > "$TMP/samples.jsonl"
python3 "$D" export report > "$TMP/report.md"
python3 "$D" export bundle > "$TMP/bundle.tar.gz"
grep -q 'ambed openstream timeout' "$TMP/events.jsonl"
grep -q 'loadavg' "$TMP/samples.jsonl"
grep -q 'test report' "$TMP/report.md"
tar -xOzf "$TMP/bundle.tar.gz" state.json > "$TMP/exported-state.json"
python3 - "$TMP/exported-state.json" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
assert "last_cursors" not in d
print("SOAK15 exports and private-state sanitization: PASS")
PY
php -l "$ROOT/production/xlx026/controle-index.php" >/dev/null
CONTROL="$ROOT/production/xlx026/controle-index.php"
grep -Fq "const CTRL_VER='1.6.3';" "$CONTROL"
! grep -Fq "header('X-Frame-Options:" "$CONTROL"
! grep -Fq "header('X-Content-Type-Options:" "$CONTROL"
! grep -Fq "header('Referrer-Policy:" "$CONTROL"
grep -Fq "frame-ancestors 'none'" "$CONTROL"
echo "Control security-header ownership/version: PASS"
echo "Control page PHP syntax: PASS"
grep -q 'soak-dashboard' "$ROOT/production/xlx026/xlx026-control-helper"
grep -q 'soak-export-bundle' "$ROOT/production/xlx026/xlx026-control-helper"
echo "Restricted helper command coverage: PASS"
