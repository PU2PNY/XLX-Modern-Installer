#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
php -l "$ROOT/dashboard/api/common.php" >/dev/null
php -l "$ROOT/dashboard/index.php" >/dev/null
php "$ROOT/tests/test-live-gateway-identity.php"
if command -v node >/dev/null 2>&1; then
  node --check "$ROOT/dashboard/assets/app.js"
  node --check "$ROOT/dashboard/assets/ham-weather-widget.js"
  node "$ROOT/tests/test-live-weather-distance.js" "$ROOT/dashboard/assets/app.js"
else
  echo "[SKIP] Node unavailable in this runtime; JS behavior is exercised by the Node-enabled CI job."
  grep -Fq 'xlxmodernHaversineKm' "$ROOT/dashboard/assets/app.js"
  grep -Fq 'xlxmodernSelectAprsPosition' "$ROOT/dashboard/assets/app.js"
fi
grep -Fq 'hamWeatherParking' "$ROOT/dashboard/index.php"
grep -Fq 'xlx026:viewer-location' "$ROOT/dashboard/assets/ham-weather-widget.js"
grep -Eq '^ao-vivo( .*)? assets/live-gateway-weather-distance-v1\.css( |$)' "$ROOT/scripts/css-bundles.manifest"
grep -Fq 'live-gateway-weather-distance-v1.css' "$ROOT/dashboard/assets/bundles/ao-vivo.css"
echo "[PASS] LIVE-028/UI-031 dashboard, weather placement and distance regression"
