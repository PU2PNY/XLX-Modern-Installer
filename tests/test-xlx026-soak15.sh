#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
D="$ROOT/observability/soak15"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PYTHONPYCACHEPREFIX="$TMP/pycache" python3 -m py_compile "$D/xlx026-soak15.py"
python3 - "$D/xlx026-soak15.py" <<'PY'
import runpy, sys
m=runpy.run_path(sys.argv[1])
assert m["LOSS"].search("0 of 257 packets lost")
assert m["LOSS"].search("3 of 42 packets lost")
for text in ("ambed openstream timeout","stream opened without transcoding",
             "RcvbufErrors","YSF client PR2OM keepalive timeout","segfault","oom"):
    assert m["PATTERN"].search(text), text
assert "xlxd.service" in m["SERVICES"]
assert "xlx-softambe.service" in m["SERVICES"]
print("SOAK15 parser and coverage assertions: PASS")
PY
if command -v systemd-analyze >/dev/null 2>&1; then
  systemd-analyze verify "$D/xlx026-soak15.service" "$D/xlx026-soak15.timer"
fi
if grep -E 'systemctl[[:space:]]+(restart|start|enable|disable)[[:space:]]+(xlxd|xlx-softambe|xlx-dmr-normalizer|xlx-vu-tap|nginx|php)' "$D/xlx026-soak15.py"; then
  echo "Forbidden core-service mutation found" >&2; exit 1
fi
grep -q 'OnUnitActiveSec=5min' "$D/xlx026-soak15.timer"
grep -q 'ReadWritePaths=/var/lib/xlx026-soak15' "$D/xlx026-soak15.service"
echo "SOAK15 static safety checks: PASS"
