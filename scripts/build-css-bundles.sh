#!/usr/bin/env bash
# Build per-page CSS bundles for the dashboard.
#
# Why: dashboard/index.php historically loaded ~36 separate <link rel=stylesheet>
# files (many accumulated "header-*" / "ao-vivo-*" patch layers). That is heavy on
# first load and on browser memory. This script concatenates, for each page, exactly
# the CSS files that page loads, IN THE SAME ORDER, into a single bundle. Same order
# => identical CSS cascade => identical visual result. Source files are kept so they
# stay easy to edit; re-run this script after editing any CSS, then bump CSS_BUNDLE_VER
# in dashboard/index.php.
#
# Usage:  bash scripts/build-css-bundles.sh
set -Eeuo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DASH="$ROOT/dashboard"
ASSETS="$DASH/assets"
OUT="$ASSETS/bundles"
INDEX="$DASH/index.php"
LISTER="$ROOT/scripts/css-list.php"

PAGES="ao-vivo modulos conectados ranking refletores digital-lab certificado consulta-indicativo"

mkdir -p "$OUT"
rm -f "$OUT"/*.css 2>/dev/null || true

for pg in $PAGES; do
  readarray -t files < <(php "$LISTER" "$pg" "$INDEX")
  bundle="$OUT/$pg.css"
  : > "$bundle"
  n=0
  for f in "${files[@]}"; do
    [ -z "$f" ] && continue
    rel="${f#assets/}"
    src="$ASSETS/$rel"
    if [ ! -f "$src" ]; then
      echo "WARN: missing $src (referenced by page '$pg')" >&2
      continue
    fi
    printf '/* ===== %s ===== */\n' "$rel" >> "$bundle"
    cat "$src" >> "$bundle"
    printf '\n' >> "$bundle"
    n=$((n+1))
  done
  echo "built bundles/$pg.css  <-  $n files  ($(wc -c < "$bundle") bytes)"
done

echo "Done. Bundles in $OUT"
