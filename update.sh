#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'
umask 077

readonly ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly BACKUP_ROOT="/var/backups/xlx-reflector"
readonly CONFIRMATION="CONFIRMO_ATUALIZACAO_XLX_MODERN"

MODE="check"
DASHBOARD=""
SITE_CONFIG_SOURCE=""
PRESERVED_LOCAL_FILES=0
PRESERVED_INDEX=0
PRESERVED_EXTRA_ROUTES=""
# Pages and files that belonged to older versions of this project, not to the operator.
readonly RETIRED_ROUTES="consulta-indicativo"
readonly RETIRED_FILES=(consulta-indicativo.php consulta-indicativo-view.php callsign-registry.php api/helix-status.php
    assets/consulta-indicativo.css assets/consulta-indicativo-local-v2.css assets/grid-text-wrap-v1.css assets/header-refine.css
    assets/helix-shadow-monitor-v1.css assets/helix-shadow-monitor-v1.js assets/radioid-repeater-enrich-v1.css assets/radioid-repeater-enrich-v1.js)

RED=$'\033[31m'; YELLOW=$'\033[33m'; GREEN=$'\033[32m'; BLUE=$'\033[34m'; RESET=$'\033[0m'
UI_LANG="${XLX_UI_LANG:-}"
for arg in "$@"; do case "$arg" in --ui-lang=pt-BR|--ui-lang=en) UI_LANG="${arg#*=}" ;; esac; done
[ -n "$UI_LANG" ] || case "${LANG:-}" in pt*) UI_LANG="pt-BR" ;; *) UI_LANG="en" ;; esac
export XLX_UI_LANG="$UI_LANG"
say(){ if [ "$UI_LANG" = "en" ]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }
info(){ printf '%s[INFO]%s %s\n' "$BLUE" "$RESET" "$*"; }
ok(){ printf '%s[OK]%s %s\n' "$GREEN" "$RESET" "$*"; }
warn(){ printf '%s%s%s %s\n' "$YELLOW" "$(say '[ATENÇÃO]' '[WARNING]')" "$RESET" "$*"; }
fatal(){ printf '%s%s%s %s\n' "$RED" "$(say '[ERRO]' '[ERROR]')" "$RESET" "$*" >&2; exit 1; }
section(){ printf '\n============================================================\n%s\n============================================================\n' "$*"; }

for arg in "$@"; do
    case "$arg" in
        --check|--dry-run) MODE="check" ;;
        --ui-lang=pt-BR|--ui-lang=en) ;;
        --apply) MODE="apply" ;;
        --dashboard-dir=*) DASHBOARD="${arg#*=}" ;;
        --site-config=*) SITE_CONFIG_SOURCE="${arg#*=}" ;;
        -h|--help)
            if [ "$UI_LANG" = "en" ]; then cat <<'HELP_EN'
XLX Modern Updater — existing dashboard

Usage:
  sudo bash update.sh --check
  sudo bash update.sh --apply
  sudo bash update.sh --apply --dashboard-dir=/var/www/html/xlxd

Options:
  --check              Check only. This is the default.
  --apply              Publish the new version after you confirm it.
  --dashboard-dir=DIR  Choose the existing dashboard.
  --site-config=FILE   Use a prepared config/site.php to migrate a legacy
                       dashboard that does not have this file yet.
  --ui-lang=pt-BR|en   Language of these messages.

Your own files and pages are kept, a verified backup is made first, and the
XLXD core, databases and APRS/D-PRS credentials are not touched.
HELP_EN
            exit 0; fi
            cat <<'HELP'
XLX Modern Updater — dashboard existente

Uso:
  sudo bash update.sh --check
  sudo bash update.sh --check --dashboard-dir=/var/www/html/xlxd
  sudo bash update.sh --apply --dashboard-dir=/var/www/html/xlxd

Opções:
  --check              Somente pré-validação. É o padrão.
  --apply              Publica o candidato após confirmação explícita.
  --dashboard-dir=DIR  Define o dashboard existente.
  --ui-lang=pt-BR|en   Idioma destas mensagens.
  --site-config=FILE   Usa um config/site.php já preparado para migrar um
                       dashboard legado que ainda não possua esse arquivo.

Proteções de compatibilidade:
- arquivos locais que não pertencem ao núcleo universal são preservados;
- se o index.php atual possuir rotas extras, o index.php local é preservado
  neste ciclo para impedir perda de páginas personalizadas;
- config/site.php é sempre tratado separadamente e validado.

O atualizador não executa git pull, não recompila o XLXD e não altera bancos
ou credenciais do APRS/D-PRS.
HELP
            exit 0
            ;;
        *) fatal "$(say "Opção desconhecida: $arg" "Unknown option: $arg")" ;;
    esac
done

[ "$(id -u)" -eq 0 ] || fatal "$(say "Execute como root." "Run as root.")"
[ -d "$ROOT_DIR/dashboard" ] || fatal "$(say "Fonte dashboard ausente: $ROOT_DIR/dashboard" "Dashboard source missing: $ROOT_DIR/dashboard")"

for cmd in bash find grep mv php rsync sha256sum sort tar; do
    command -v "$cmd" >/dev/null 2>&1 || fatal "$(say "Comando obrigatório ausente: $cmd" "Required command missing: $cmd")"
done

resolve_dashboard(){
    local candidates=() d
    if [ -n "$DASHBOARD" ]; then
        [ -d "$DASHBOARD" ] || fatal "$(say "Dashboard não encontrado: $DASHBOARD" "Dashboard not found: $DASHBOARD")"
        return
    fi

    for d in /var/www/html/xlxd /var/www/html/xlx-dashboard; do
        [ -d "$d" ] && candidates+=("$d")
    done

    case "${#candidates[@]}" in
        0) fatal "$(say "Nenhum dashboard existente detectado." "No existing dashboard found.")" ;;
        1) DASHBOARD="${candidates[0]}" ;;
        *) fatal "$(say "Mais de um dashboard detectado. Informe --dashboard-dir=DIR para evitar ambiguidade." "More than one dashboard found. Use --dashboard-dir=DIR to choose one.")" ;;
    esac
}

validate_site_config(){
    local file="$1"
    [ -f "$file" ] || fatal "$(say "Configuração do site ausente: $file" "Site configuration missing: $file")"
    php -l "$file" >/dev/null
    php -r '
      $c=require $argv[1];
      if(!is_array($c)) exit(1);
      foreach([
        ["reflector","name"],
        ["reflector","title"],
        ["reflector","description"],
        ["reflector","sysop_callsign"],
        ["reflector","location"],
        ["reflector","country"],
        ["reflector","domain"],
        ["reflector","contact_email"],
        ["radio","reflector_number"],
        ["radio","reflector_short_number"],
        ["radio","ysf_id"],
        ["radio","dmr_tg"]
      ] as $p){
        if(trim((string)($c[$p[0]][$p[1]]??""))==="") exit(2);
      }
    ' "$file" || fatal "$(say "config/site.php incompleto ou inválido." "config/site.php is incomplete or invalid.")"
}

validate_source(){
    section "$(say "VALIDANDO FONTE DO UPDATE" "VALIDATING THE UPDATE SOURCE")"
    while IFS= read -r -d '' file; do
        bash -n "$file"
    done < <(find "$ROOT_DIR" -maxdepth 3 -type f -name '*.sh' -print0)

    while IFS= read -r -d '' file; do
        php -l "$file" >/dev/null
    done < <(find "$ROOT_DIR/dashboard" -type f -name '*.php' -print0)

    if command -v node >/dev/null 2>&1; then
        while IFS= read -r -d '' file; do
            if grep -Eq '\{\{[A-Z0-9_]+\}\}' "$file"; then
                continue
            fi
            node --check "$file" >/dev/null
        done < <(find "$ROOT_DIR/dashboard/assets" -type f -name '*.js' -print0)
    fi
    ok "$(say "Fonte validada." "Source validated.")"
}

extract_index_routes(){
    local file="$1"
    php -r '
      $s=@file_get_contents($argv[1]);
      if($s===false) exit(2);
      $allowed="\$allowed";
      if(!preg_match("/\\$allowed\\s*=\\s*\\[(.*?)\\]\\s*;/s",$s,$m)) exit(3);
      preg_match_all("/[\\x27\\x22]([a-z0-9][a-z0-9-]*)[\\x27\\x22]/i",$m[1],$x);
      foreach(array_values(array_unique($x[1])) as $r) echo $r,"\n";
    ' "$file"
}

preserve_local_extensions(){
    local work="$1"
    local before after current_routes candidate_routes route extra_routes=()

    [ -f "$DASHBOARD/index.php" ] || fatal "$(say "index.php atual ausente: $DASHBOARD/index.php" "Current index.php missing: $DASHBOARD/index.php")"
    [ -f "$work/index.php" ] || fatal "$(say "index.php candidato ausente: $work/index.php" "Candidate index.php missing: $work/index.php")"

    if ! candidate_routes="$(extract_index_routes "$work/index.php")"; then
        fatal "$(say "Não foi possível identificar as rotas do index.php do núcleo universal." "Could not identify the routes of the new index.php.")"
    fi

    if current_routes="$(extract_index_routes "$DASHBOARD/index.php" 2>/dev/null)"; then
        while IFS= read -r route; do
            [ -n "$route" ] || continue
            [ "$route" != "$RETIRED_ROUTES" ] || continue
            if ! grep -Fxq -- "$route" <<<"$candidate_routes"; then
                extra_routes+=("$route")
            fi
        done <<<"$current_routes"

        if [ "${#extra_routes[@]}" -gt 0 ]; then
            PRESERVED_EXTRA_ROUTES="$(IFS=,; printf '%s' "${extra_routes[*]}")"
            cp -a "$DASHBOARD/index.php" "$work/index.php"
            PRESERVED_INDEX=1
            warn "$(say "Rotas locais extras detectadas: $PRESERVED_EXTRA_ROUTES" "Extra local routes found: $PRESERVED_EXTRA_ROUTES")"
            warn "$(say "index.php atual preservado neste ciclo para impedir regressão funcional." "Current index.php kept in this update so no local page is lost.")"
        fi
    else
        cp -a "$DASHBOARD/index.php" "$work/index.php"
        PRESERVED_INDEX=1
        PRESERVED_EXTRA_ROUTES="PARSE_INDISPONIVEL"
        warn "$(say "Não foi possível interpretar as rotas do index.php atual." "Could not read the routes of the current index.php.")"
        warn "$(say "Por segurança, o index.php atual será preservado neste ciclo." "To be safe, the current index.php is kept in this update.")"
    fi

    before="$(find "$work" -type f | wc -l | tr -d ' ')"

    rsync -a --ignore-existing \
        --exclude='.git/' \
        --exclude='config/site.php' \
        "$DASHBOARD/" "$work/"
    if [ "$PRESERVED_INDEX" -eq 0 ]; then
        for route in "${RETIRED_FILES[@]}"; do rm -f -- "$work/$route"; done
    fi

    after="$(find "$work" -type f | wc -l | tr -d ' ')"
    PRESERVED_LOCAL_FILES=$((after-before))

    if [ "$PRESERVED_LOCAL_FILES" -gt 0 ]; then
        info "$(say "Arquivos locais exclusivos preservados: $PRESERVED_LOCAL_FILES" "Local files kept: $PRESERVED_LOCAL_FILES")"
    else
        info "$(say "Nenhum arquivo local exclusivo precisou ser preservado." "There were no extra local files to keep.")"
    fi
}

build_candidate(){
    local work="$1" site_config="$2" locale

    mkdir -p "$work"
    rsync -a --delete \
        --exclude='install/' \
        --exclude='config/site.php' \
        "$ROOT_DIR/dashboard/" "$work/"

    mkdir -p "$work/config"
    install -m 0640 -o root -g www-data "$site_config" "$work/config/site.php"

    locale="$(php -r '$c=require $argv[1]; echo (string)($c["locale"]["default"]??"pt-BR");' "$work/config/site.php")"
    case "$locale" in pt-BR|en|es|fr|de|it) ;; *) locale='pt-BR' ;; esac

    php "$work/i18n/build.php" "$work" "$locale"
    php "$ROOT_DIR/dashboard/install/render-placeholders.php" "$work"
    if [ -f "$ROOT_DIR/dashboard/install/render-template.php" ]; then
        php "$ROOT_DIR/dashboard/install/render-template.php" "$work"
    fi

    preserve_local_extensions "$work"

    find "$work" -type d -exec chmod 755 {} \;
    find "$work" -type f -exec chmod 644 {} \;
    chown -R root:www-data "$work"
    chmod 640 "$work/config/site.php"

    while IFS= read -r -d '' file; do
        php -l "$file" >/dev/null
    done < <(find "$work" -type f -name '*.php' -print0)

    if command -v node >/dev/null 2>&1; then
        while IFS= read -r -d '' file; do
            node --check "$file" >/dev/null
        done < <(find "$work/assets" -type f -name '*.js' -print0)
    fi

    if grep -REn '\{\{[A-Z0-9_]+\}\}' "$work" \
        --exclude-dir='locales' \
        --include='*.php' --include='*.js' --include='*.css' --include='*.html' \
        --include='*.json' --include='*.xml' --include='*.txt' >/dev/null 2>&1
    then
        fatal "$(say "O candidato contém placeholders não resolvidos em arquivos publicáveis." "The candidate has unresolved placeholders in public files.")"
    fi
}

resolve_dashboard
section "XLX MODERN UPDATER"
info "Dashboard: $DASHBOARD"

CURRENT_SITE="$DASHBOARD/config/site.php"
if [ -n "$SITE_CONFIG_SOURCE" ]; then
    validate_site_config "$SITE_CONFIG_SOURCE"
    SITE_TO_USE="$SITE_CONFIG_SOURCE"
elif [ -f "$CURRENT_SITE" ]; then
    validate_site_config "$CURRENT_SITE"
    SITE_TO_USE="$CURRENT_SITE"
else
    warn "$(say "Dashboard legado detectado: config/site.php não existe." "Legacy dashboard found: config/site.php does not exist.")"
    fatal "$(say "Nenhuma atualização será aplicada. Prepare um arquivo universal e repita com --site-config=FILE." "No update will be applied. Prepare the file and run again with --site-config=FILE.")"
fi

validate_source

STAMP="$(date +%Y%m%d_%H%M%S)"
PARENT="$(dirname "$DASHBOARD")"
NAME="$(basename "$DASHBOARD")"
CANDIDATE="$PARENT/.${NAME}.candidate-${STAMP}"
OLD="$PARENT/.${NAME}.pre-update-${STAMP}"
BACKUP_DIR="$BACKUP_ROOT/dashboard-update-${STAMP}"
ARCHIVE="$BACKUP_DIR/${NAME}.tar.gz"

rm -rf "$CANDIDATE"
build_candidate "$CANDIDATE" "$SITE_TO_USE"
ok "$(say "Candidato construído e validado: $CANDIDATE" "Candidate built and validated: $CANDIDATE")"

CURRENT_INDEX_SHA="$(sha256sum "$DASHBOARD/index.php" | awk '{print $1}')"
CANDIDATE_INDEX_SHA="$(sha256sum "$CANDIDATE/index.php" | awk '{print $1}')"
info "$(say "index.php atual    : $CURRENT_INDEX_SHA" "current index.php  : $CURRENT_INDEX_SHA")"
info "$(say "index.php candidato: $CANDIDATE_INDEX_SHA" "candidate index.php: $CANDIDATE_INDEX_SHA")"
info "$(say "arquivos locais preservados: $PRESERVED_LOCAL_FILES" "local files kept: $PRESERVED_LOCAL_FILES")"
if [ "$PRESERVED_INDEX" -eq 1 ]; then
    warn "$(say "index.php local preservado; rotas extras: $PRESERVED_EXTRA_ROUTES" "local index.php kept; extra routes: $PRESERVED_EXTRA_ROUTES")"
fi

if [ "$MODE" = "check" ]; then
    rm -rf "$CANDIDATE"
    ok "$(say "Pré-validação concluída. Produção não foi alterada." "Check finished. Nothing was changed.")"
    echo "PRESERVED_LOCAL_FILES=$PRESERVED_LOCAL_FILES"
    echo "PRESERVED_INDEX=$PRESERVED_INDEX"
    echo "PRESERVED_EXTRA_ROUTES=$PRESERVED_EXTRA_ROUTES"
    echo "STATUS=UPDATE_CHECK_OK"
    exit 0
fi

printf '\n%s\n%s\n\n> ' "$(say 'Digite exatamente para publicar:' 'Type exactly this to publish:')" "$CONFIRMATION"
read -r typed
[ "$typed" = "$CONFIRMATION" ] || { rm -rf "$CANDIDATE"; fatal "$(say "Confirmação incorreta. Nada foi publicado." "Wrong confirmation. Nothing was published.")"; }

section "BACKUP"
mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"
tar -C "$PARENT" -czpf "$ARCHIVE" "$NAME"
sha256sum "$ARCHIVE" > "$ARCHIVE.sha256"
sha256sum -c "$ARCHIVE.sha256" >/dev/null

cat > "$BACKUP_DIR/ROLLBACK.sh" <<ROLLBACK
#!/usr/bin/env bash
set -Eeuo pipefail
DEST='$DASHBOARD'
PARENT='$PARENT'
ARCHIVE='$ARCHIVE'
STAMP="\$(date +%Y%m%d_%H%M%S)"
[ "\$(id -u)" -eq 0 ] || { echo 'Run as root / Execute como root.' >&2; exit 1; }
sha256sum -c "\$ARCHIVE.sha256"
if [ -e "\$DEST" ]; then mv "\$DEST" "\$DEST.failed-\$STAMP"; fi
tar -C "\$PARENT" -xzpf "\$ARCHIVE"
echo 'ROLLBACK_OK'
ROLLBACK
chmod 700 "$BACKUP_DIR/ROLLBACK.sh"
ok "$(say "Backup verificado: $ARCHIVE" "Backup verified: $ARCHIVE")"

section "$(say "PUBLICAÇÃO ATÔMICA" "PUBLISHING")"
[ ! -e "$OLD" ] || fatal "$(say "Caminho temporário inesperado já existe: $OLD" "Unexpected temporary path already exists: $OLD")"
mv "$DASHBOARD" "$OLD"
if ! mv "$CANDIDATE" "$DASHBOARD"; then
    mv "$OLD" "$DASHBOARD" || true
    fatal "$(say "Falha ao publicar candidato; restauração imediata tentada." "Could not publish; the previous dashboard was put back.")"
fi

post_fail=0
while IFS= read -r -d '' file; do
    php -l "$file" >/dev/null || post_fail=1
done < <(find "$DASHBOARD" -type f -name '*.php' -print0)

if command -v nginx >/dev/null 2>&1; then
    nginx -t >/dev/null 2>&1 || post_fail=1
fi

if [ "$post_fail" -ne 0 ]; then
    warn "$(say "Validação pós-publicação falhou; revertendo imediatamente." "Validation after publishing failed; going back now.")"
    rm -rf "$DASHBOARD.failed-${STAMP}"
    mv "$DASHBOARD" "$DASHBOARD.failed-${STAMP}"
    mv "$OLD" "$DASHBOARD"
    fatal "$(say "Rollback automático executado." "Previous dashboard restored.")"
fi

FINAL_SHA="$(sha256sum "$DASHBOARD/index.php" | awk '{print $1}')"
[ "$FINAL_SHA" = "$CANDIDATE_INDEX_SHA" ] || {
    mv "$DASHBOARD" "$DASHBOARD.failed-${STAMP}"
    mv "$OLD" "$DASHBOARD"
    fatal "$(say "Hash final divergente; rollback automático executado." "Unexpected final file; previous dashboard restored.")"
}

rm -rf "$OLD"
# Certificates and the private Admin live outside the candidate. A failure here
# leaves the published dashboard working with the previous Admin.
if [ -x /xlxd/xlxd ]; then
    XLX_DASHBOARD_DIR="$DASHBOARD" bash "$ROOT_DIR/modules/66-certificates.sh" "--dashboard-dir=$DASHBOARD" \
        || warn "$(say "Os certificados não puderam ser atualizados." "Certificates could not be updated.")"
    if [ -s /etc/xlx-modern-control/route ]; then
        XLX_DASHBOARD_DIR="$DASHBOARD" bash "$ROOT_DIR/modules/69-admin-page.sh" "--dashboard-dir=$DASHBOARD" \
            || warn "$(say "O Admin não pôde ser atualizado; o anterior continua ativo." "The Admin could not be updated; the previous one stays active.")"
    fi
fi

ok "$(say "Dashboard atualizado e validado." "Dashboard updated and validated.")"
info "Backup: $ARCHIVE"
info "$(say "Para voltar" "To go back"): sudo bash $BACKUP_DIR/ROLLBACK.sh"
echo "PRESERVED_LOCAL_FILES=$PRESERVED_LOCAL_FILES"
echo "PRESERVED_INDEX=$PRESERVED_INDEX"
echo "PRESERVED_EXTRA_ROUTES=$PRESERVED_EXTRA_ROUTES"
echo "STATUS=UPDATE_APPLY_OK"
