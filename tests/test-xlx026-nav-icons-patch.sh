#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PATCH="$ROOT/production/xlx026/nav-icons-v1.patch"
fail(){ printf 'FAIL | %s\n' "$*" >&2; exit 1; }
[ -s "$PATCH" ] || fail 'production overlay patch missing'
for slug in ao-vivo modulos conectados suporte digital-lab ranking certificado simulado-anatel consulta-indicativo refletores; do
  grep -Fq "+    '$slug' => '<svg" "$PATCH" || fail "missing SVG icon for $slug"
done
[ "$(grep -Fc '+    ' "$PATCH")" -ge 10 ] || fail 'icon map appears incomplete'
grep -Fq '+    $icon = ' "$PATCH" || fail 'icon wrapper missing'
grep -Fq '+.universal-nav .xlx026-nav-icon{' "$PATCH" || fail 'icon CSS missing'
grep -Fq '+  color:currentColor;' "$PATCH" || fail 'theme-aware currentColor missing'
grep -Fq 'aria-hidden="true"' "$PATCH" || fail 'decorative icon accessibility attribute missing'
if grep -Eiq '^[+][^+].*(fetch[(]|setInterval|setTimeout|systemctl|audio|polling)' "$PATCH"; then
  fail 'overlay unexpectedly adds runtime or radio behavior'
fi
printf 'OK | XLX026 production overlay has 10 inline icons and presentation-only CSS\n'

CONTRAST="$ROOT/production/xlx026/theme-contrast-v2.css"
CONTRAST_PATCH="$ROOT/production/xlx026/theme-contrast-v2.patch"
[ -s "$CONTRAST" ] || fail 'production theme contrast overlay missing'
[ -s "$CONTRAST_PATCH" ] || fail 'production theme contrast index patch missing'
grep -Fq 'html[data-theme="light"] body section.universal-header > .universal-nav > a' "$CONTRAST" || fail 'light menu contrast rule missing'
grep -Fq 'html[data-theme="dark"] .xlx026-nav-icon' "$CONTRAST" || fail 'dark menu icon color rule missing'
grep -Fq 'table.home-history td.history-callsign-cell > a' "$CONTRAST" || fail 'history callsign link contrast rule missing'
grep -Fq '.history-row-number' "$CONTRAST" || fail 'history number chip contrast rule missing'
grep -Fq '.tx-v30-mtr-wrap .mtr-mini' "$CONTRAST" || fail 'light RX/MTR surface rule missing'
grep -Fq 'assets/xlx026-theme-contrast-v2.css?v=20261216-2' "$CONTRAST_PATCH" || fail 'production index stylesheet hook missing'
if grep -Eiq 'fetch[(]|setInterval|setTimeout|addEventListener|systemctl|xlxd|api/' "$CONTRAST"; then
  fail 'theme contrast overlay unexpectedly adds runtime behavior'
fi

CONTRAST_V3="$ROOT/production/xlx026/theme-contrast-v3.css"
CONTRAST_V3_PATCH="$ROOT/production/xlx026/theme-contrast-v3.patch"
[ -s "$CONTRAST_V3" ] || fail 'global theme contrast v3 overlay missing'
[ -s "$CONTRAST_V3_PATCH" ] || fail 'global theme contrast v3 index patch missing'
grep -Fq '.xlx026-title-country' "$CONTRAST_V3" || fail 'XLX026 Brasil title contrast rule missing'
grep -Fq '#moduleGrid .tx-card.live' "$CONTRAST_V3" || fail 'active TX light card rule missing'
grep -Fq '#moduleGrid .tx-v30-mtr-wrap' "$CONTRAST_V3" || fail 'RX/MTR light card rule missing'
grep -Fq '#connectedRows td:nth-child(3) a' "$CONTRAST_V3" || fail 'connected callsign contrast rule missing'
grep -Fq 'body[data-page="digital-lab"] .dlab-page' "$CONTRAST_V3" || fail 'APRS/D-PRS light theme typography rule missing'
grep -Fq 'font-family:inherit !important' "$CONTRAST_V3" || fail 'APRS/D-PRS font inheritance rule missing'
grep -Fq 'assets/xlx026-theme-contrast-v3.css?v=20261216-3' "$CONTRAST_V3_PATCH" || fail 'global theme contrast v3 production hook missing'
if grep -Eiq 'fetch[(]|setInterval|setTimeout|addEventListener|systemctl|xlxd|api/' "$CONTRAST_V3"; then
  fail 'global theme contrast v3 unexpectedly adds runtime behavior'
fi

CONTRAST_V4="$ROOT/production/xlx026/theme-contrast-v4.css"
CONTRAST_V4_PATCH="$ROOT/production/xlx026/theme-contrast-v4.patch"
[ -s "$CONTRAST_V4" ] || fail 'TX contrast v4 overlay missing'
[ -s "$CONTRAST_V4_PATCH" ] || fail 'TX contrast v4 index patch missing'
grep -Fq '.tx-card.live.tx-v30{' "$CONTRAST_V4" || fail 'active TX stronger red border rule missing'
grep -Fq '0 0 46px rgba(225,29,72,.20)' "$CONTRAST_V4" || fail 'active TX red edge glow missing'
grep -Fq '.tx-v30-callsign' "$CONTRAST_V4" || fail 'TX callsign readable color rule missing'
grep -Fq '.tx-v30-name' "$CONTRAST_V4" || fail 'TX operator name readable color rule missing'
grep -Fq '.tx-v30-location' "$CONTRAST_V4" || fail 'TX operator location readable color rule missing'
grep -Fq '.tx-v30-country' "$CONTRAST_V4" || fail 'TX country readable color rule missing'
grep -Fq '.tx-v30-details > div' "$CONTRAST_V4" || fail 'TX gateway/time detail surface rule missing'
grep -Fq '.tx-v30-protocol-value' "$CONTRAST_V4" || fail 'TX protocol readable value rule missing'
grep -Fq 'assets/xlx026-theme-contrast-v4.css?v=20261216-4' "$CONTRAST_V4_PATCH" || fail 'TX contrast v4 production hook missing'
if grep -Eiq 'fetch[(]|setInterval|setTimeout|addEventListener|systemctl|xlxd|api/' "$CONTRAST_V4"; then
  fail 'TX contrast v4 unexpectedly adds runtime behavior'
fi
