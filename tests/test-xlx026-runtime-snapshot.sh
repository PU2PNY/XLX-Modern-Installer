#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
SNAP="$ROOT/production/xlx026/runtime-snapshot"
test -s "$SNAP/SHA256SUMS"
(cd "$SNAP" && sha256sum -c SHA256SUMS)
for f in index.php api/common.php api/status.php api/live.php api/ranking-v2.php api/presence.php api/rx-quality.php ranking-v2-view.php; do php -l "$SNAP/$f" >/dev/null; done
python3 -c 'import ast,sys; ast.parse(open(sys.argv[1], encoding="utf-8").read())' "$SNAP/collector/xlx026-ranking-v2.py"
echo "PASS: XLX026 runtime snapshot hashes and syntax"
