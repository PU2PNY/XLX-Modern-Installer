#!/usr/bin/env bash
# Build per-page CSS bundles for the dashboard.
#
# Source of truth: scripts/css-bundles.manifest  (one line per page:
#   "<page> <css1> <css2> ...", in load order). It is INDEPENDENT of
#   dashboard/index.php on purpose: index.php now loads only the bundle,
#   so deriving the list from it would yield empty bundles and wipe the
#   dashboard styling. Edit the manifest when you add/remove/reorder a CSS.
#
# Safety: bundles are built into a temp dir and validated (no missing file,
#   no empty bundle, at least one page) BEFORE any existing bundle is
#   replaced. Any problem aborts without touching assets/bundles/.
#
# Usage:  bash scripts/build-css-bundles.sh
set -Eeuo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ASSETS="$ROOT/dashboard/assets"
OUT="$ASSETS/bundles"
MAN="$ROOT/scripts/css-bundles.manifest"

[ -f "$MAN" ] || { echo "ERRO: manifesto nao encontrado: $MAN" >&2; exit 1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

built=0
while read -r page files; do
  case "$page" in ''|\#*) continue ;; esac
  if [ -z "${files// }" ]; then
    echo "ERRO: pagina '$page' sem arquivos no manifesto; abortando sem tocar nos bundles" >&2
    exit 1
  fi
  dest="$tmp/$page.css"
  : > "$dest"
  n=0
  for rel in $files; do
    rel="${rel#assets/}"
    src="$ASSETS/$rel"
    if [ ! -f "$src" ]; then
      echo "ERRO: arquivo ausente $src (pagina '$page'); abortando sem tocar nos bundles" >&2
      exit 1
    fi
    printf '/* ===== %s ===== */\n' "$rel" >> "$dest"
    cat "$src" >> "$dest"
    printf '\n' >> "$dest"
    n=$((n+1))
  done
  if [ ! -s "$dest" ]; then
    echo "ERRO: bundle de '$page' ficou vazio; abortando sem tocar nos bundles" >&2
    exit 1
  fi
  echo "ok $page.css  <-  $n arquivos  ($(wc -c < "$dest") bytes)"
  built=$((built+1))
done < "$MAN"

if [ "$built" -eq 0 ]; then
  echo "ERRO: nenhuma pagina valida no manifesto; abortando" >&2
  exit 1
fi

# Tudo validado: agora sim substitui os bundles.
mkdir -p "$OUT"
for f in "$tmp"/*.css; do
  cp -f "$f" "$OUT/$(basename "$f")"
done
echo "Pronto: $built bundles atualizados em $OUT"
