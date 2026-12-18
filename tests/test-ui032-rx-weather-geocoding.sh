#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
API="$ROOT/dashboard/api/ham-weather.php"
JS="$ROOT/dashboard/assets/ham-weather-widget.js"
CSS="$ROOT/dashboard/assets/ham-weather-widget.css"
PLACEMENT="$ROOT/dashboard/assets/live-gateway-weather-distance-v1.css"

php -l "$API" >/dev/null
node --check "$JS"
grep -Fq "'geocoding-api.open-meteo.com'" "$API"
grep -Fq 'https://geocoding-api.open-meteo.com/v1/search?' "$API"
grep -Fq "'name'=>\$query" "$API"
grep -Fq "'source'=>'geocoding'" "$API"
grep -Fq 'name="search"' "$JS"
grep -Fq 'api/ham-weather.php?search=' "$JS"
grep -Fq 'hamwx-local-card' "$JS"
grep -Fq 'open-meteo.com' "$JS"
grep -Fq 'www.geonames.org' "$JS"
grep -Fq 'hamwx-local-details' "$JS"
if grep -Eq 'PROPAGAÇÃO HF|HF PROPAGATION|VHF / UHF TROPO|TROP[OÓ]' "$JS"; then
  echo "[FAIL] propagation content still rendered by the RX weather widget"
  exit 1
fi
grep -Fq 'hamwx-local-card' "$CSS"
grep -Fq 'standby-v30-weather-mount' "$CSS"
grep -Fq 'hamwx-grid' "$PLACEMENT"
echo "[PASS] UI-032 compact RX local weather, city/postal geocoding and attribution"
