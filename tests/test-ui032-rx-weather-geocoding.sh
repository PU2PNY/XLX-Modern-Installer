#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
API="$ROOT/dashboard/api/ham-weather.php"
JS="$ROOT/dashboard/assets/ham-weather-widget.js"
CSS="$ROOT/dashboard/assets/ham-weather-widget.css"
PLACEMENT="$ROOT/dashboard/assets/live-gateway-weather-distance-v1.css"

php -l "$API" >/dev/null
if command -v node >/dev/null 2>&1; then node --check "$JS"; else echo "[SKIP] Node unavailable; JavaScript syntax is validated by the Node-enabled CI job."; fi
grep -Fq "'geocoding-api.open-meteo.com'" "$API"
grep -Fq "'brasilapi.com.br'" "$API"
grep -Fq "'viacep.com.br'" "$API"
grep -Fq "https://brasilapi.com.br/api/cep/v2/" "$API"
grep -Fq "https://viacep.com.br/ws/" "$API"
grep -Fq "postal_code" "$API"
grep -Fq "CEP '+x.postal_code" "$JS"
grep -Fq 'brasilapi.com.br' "$JS"
grep -Fq 'viacep.com.br' "$JS"
grep -Fq 'openstreetmap.org/copyright' "$JS"
grep -Fq 'https://geocoding-api.open-meteo.com/v1/search?' "$API"
grep -Fq "'name'=>\$query" "$API"
grep -Fq "==='geocoding'?'geocoding':'browser'" "$API"
if grep -Fq '$space=spaceWeather();' "$API"; then echo "[FAIL] unused NOAA propagation calls remain in local weather endpoint"; exit 1; fi
if grep -Fq "'tropo'=>" "$API"; then echo "[FAIL] derived VHF/UHF tropo data remains in local weather payload"; exit 1; fi
grep -Fq "array_intersect_key(\$cached,array_flip(" "$API"
if grep -Fq "'daily'=>" "$API"; then echo "[FAIL] unused daily/solar forecast fields remain in local weather request"; exit 1; fi
grep -Fq 'name="search"' "$JS"
grep -Fq 'id="hamWxSearchForm" hidden' "$JS"
grep -Fq 'id="hamWxSearchToggle"' "$JS"
grep -Fq 'api/ham-weather.php?search=' "$JS"
grep -Fq 'hamwx-local-card' "$JS"
grep -Fq 'open-meteo.com' "$JS"
grep -Fq 'www.geonames.org' "$JS"
grep -Fq 'hamwx-local-details' "$JS"
render_block="$(sed -n '/function render(data){/,/async function load(params=/p' "$JS")"
if grep -Eq 'PROPAGAÇÃO HF|HF PROPAGATION|VHF / UHF TROPO|hamwx-grid|hamwx-big' <<<"$render_block"; then
  echo "[FAIL] propagation content still rendered by the RX weather widget"
  exit 1
fi
grep -Fq 'hamwx-local-card' "$CSS"
grep -Fq 'hamwx-search[hidden]' "$CSS"
grep -Fq 'hamwx-action-buttons' "$CSS"
grep -Fq 'standby-v30-weather-mount' "$CSS"
grep -Fq 'hamwx-grid' "$PLACEMENT"
echo "[PASS] UI-032 compact RX local weather, city/postal geocoding and attribution"

grep -Fq 'ham-weather-widget.js?v=7' "$ROOT/dashboard/index.php"
