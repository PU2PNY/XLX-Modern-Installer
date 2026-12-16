#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
INDEX="$ROOT/dashboard/index.php"
CSS="$ROOT/dashboard/assets/xlx026-ui-026-menu-activity-v1.css"
fail(){ printf 'FAIL | %s\n' "$*" >&2; exit 1; }
for slug in ao-vivo modulos conectados digital-lab certificado ranking consulta-indicativo refletores; do
  grep -Fq "'$slug' => [" "$INDEX" || fail "missing icon mapping: $slug"
done
grep -Fq 'class="nav-icon"' "$INDEX" || fail 'inline SVG icon wrapper missing'
grep -Fq 'xlx026-ui-026-menu-activity-v1.css' "$INDEX" || fail 'visual stylesheet not linked'
[ -s "$CSS" ] || fail 'visual stylesheet missing'
grep -Fq 'table.home-history tbody tr:hover > td' "$CSS" || fail 'history hover contrast rule missing'
grep -Fq 'html[data-theme="light"]' "$CSS" || fail 'light-theme contrast rules missing'
grep -Fq '.history-row-number' "$CSS" || fail 'station number styling missing'
if grep -Eiq 'fetch\(|setInterval|setTimeout|audio|xlxd|systemctl' "$CSS"; then fail 'visual stylesheet contains runtime behavior'; fi
printf 'OK | UI-026 menu icons, theme contrast, hover and station number contract\n'
