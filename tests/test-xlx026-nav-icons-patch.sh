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
