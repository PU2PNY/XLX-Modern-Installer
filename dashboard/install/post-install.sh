#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="${INSTALL_DIR:-/var/www/html/xlx-dashboard}"
APP="$DEST/assets/app.js"
PROJECT_LINK="$DEST/assets/project-link.js"
RENDERER="$ROOT/install/render-template.php"
MARKER='XLX_PROJECT_LINK_BUNDLE_V1'
UI_LANG="${XLX_UI_LANG:-pt-BR}"
ui(){ if [[ "$UI_LANG" == en ]]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }

[ -d "$DEST" ] || { echo "$(ui "ERRO: painel não encontrado: $DEST" "ERROR: dashboard not found: $DEST")" >&2; exit 1; }
[ -f "$APP" ] || { echo "$(ui "ERRO: app.js não encontrado: $APP" "ERROR: app.js not found: $APP")" >&2; exit 1; }
[ -f "$PROJECT_LINK" ] || { echo "$(ui "ERRO: project-link.js não encontrado: $PROJECT_LINK" "ERROR: project-link.js not found: $PROJECT_LINK")" >&2; exit 1; }
[ -f "$RENDERER" ] || { echo "$(ui "ERRO: renderizador de modelos não encontrado: $RENDERER" "ERROR: template renderer not found: $RENDERER")" >&2; exit 1; }

php "$RENDERER" "$DEST"

if ! grep -Fq "$MARKER" "$APP"; then
    {
        printf '\n;/* %s */\n' "$MARKER"
        cat "$PROJECT_LINK"
        printf '\n'
    } >> "$APP"
fi

printf '%s\n' "$(ui 'Renderização dos modelos do painel: OK' 'Dashboard template rendering: OK')"
printf '%s\n' "$(ui 'Integração do link GitHub no painel: OK' 'GitHub dashboard link integration: OK')"
