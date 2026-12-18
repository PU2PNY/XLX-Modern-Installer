#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
php -l "$ROOT/dashboard/api/common.php" >/dev/null
php -l "$ROOT/dashboard/index.php" >/dev/null
php "$ROOT/tests/test-live-gateway-identity.php"
node --check "$ROOT/dashboard/assets/app.js"
node --check "$ROOT/dashboard/assets/ham-weather-widget.js"
node "$ROOT/tests/test-live-weather-distance.js" "$ROOT/dashboard/assets/app.js"
grep -Fq 'hamWeatherParking' "$ROOT/dashboard/index.php"
grep -Fq 'xlx026:viewer-location' "$ROOT/dashboard/assets/ham-weather-widget.js"
grep -Fq 'live-gateway-weather-distance-v1.css' "$ROOT/dashboard/index.php"
echo "[PASS] LIVE-028/UI-031 dashboard, weather placement and distance regression"
