#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
OVERLAY="$ROOT/observability/production-overlays/xlx026"
SELFTEST="$OVERLAY/regression-self-test"
PATCH="$OVERLAY/health-monitor-identity.patch"
[ -x "$SELFTEST" ]
[ -s "$PATCH" ]
grep -Fq "xlx-softambe.service" "$SELFTEST"
if grep -Fq "xlx-unified-voice.service" "$SELFTEST"; then echo "FAIL: legacy xuvd unit remains"; exit 1; fi
for unit in xlx-dmr-data-monitor.service xlx-dmr-meta-monitor.service xlx-ysf-data-monitor.service; do grep -Fq "$unit" "$SELFTEST"; done
grep -Fq "identity_gateway_mismatch_is_unsafe" "$PATCH"
grep -Fq "xlxd-log+xml-connection" "$PATCH"
bash -n "$SELFTEST"
python3 -c 'import ast,sys; ast.parse(open(sys.argv[1], encoding="utf-8").read())' "$ROOT/observability/health/health_monitor.py"
echo "PASS: XLX026 production overlay contract"
