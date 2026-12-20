#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
php -l "$ROOT/dashboard/api/common.php" >/dev/null
php -l "$ROOT/dashboard/index.php" >/dev/null
php "$ROOT/tests/test-live-gateway-identity.php"
php -l "$ROOT/dashboard/api/gateway-distance.php" >/dev/null
php "$ROOT/tests/test-gateway-ip-distance.php" "$ROOT/dashboard/api/gateway-distance.php"
if command -v node >/dev/null 2>&1; then
  node --check "$ROOT/dashboard/assets/app.js"
  node --check "$ROOT/dashboard/assets/ham-weather-widget.js"
  node "$ROOT/tests/test-live-weather-distance.js" "$ROOT/dashboard/assets/app.js"
  node "$ROOT/tests/test-live-gateway-compact.js" "$ROOT/dashboard/assets/app.js"
else
  echo "[SKIP] Node unavailable in this runtime; JS behavior is exercised by the Node-enabled CI job."
  grep -Fq '/api/gateway-distance.php' "$ROOT/dashboard/assets/app.js"
fi
grep -Fq 'hamWeatherParking' "$ROOT/dashboard/index.php"
grep -Fq 'xlx026:viewer-location' "$ROOT/dashboard/assets/ham-weather-widget.js"
grep -Fq 'live-gateway-weather-distance-v1.css' "$ROOT/dashboard/index.php"
echo "[PASS] LIVE-028/UI-031 dashboard, weather placement and distance regression"
