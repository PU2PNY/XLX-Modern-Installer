#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'
umask 027

USERS_DIR="${XLX_USERS_DIR:-/xlxd/users_db}"
DB="${XLX_USERS_DB:-$USERS_DIR/users.db}"
BASE_CSV="${XLX_USERS_BASE_CSV:-$USERS_DIR/users_base.csv}"
UPSTREAM_CSV="${XLX_USERS_UPSTREAM_CSV:-$USERS_DIR/users_upstream.csv}"
GENERATOR="${XLX_USERS_GENERATOR:-$USERS_DIR/create_user_db.php}"
SOURCE_URL="${XLX_USERS_SOURCE_URL:-https://radioid.net/static/user.csv}"
PATCH_DB="${XLX_RADIOID_PATCH_DB:-/var/lib/xlx-user-directory/radioid-local.db}"
BACKUP_ROOT="${XLX_USERS_BACKUP_ROOT:-/var/backups/xlx-reflector/users-db}"
LOCK_FILE="${XLX_RADIOID_LOCK:-${XLX_USERS_LOCK_FILE:-/run/lock/xlx026-radioid-control.lock}}"
MERGER="${XLX_RADIOID_MERGER:-/usr/local/lib/xlx-modern/radioid-directory.py}"
ALIASES="${XLX_RADIOID_ALIASES:-/var/lib/xlx026-identity/radioid-aliases.json}"

log(){ printf '[XLX-USERS] %s\n' "$*"; }
fatal(){ printf '[XLX-USERS][ERROR] %s\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || fatal 'run as root'
for cmd in curl php sqlite3 sha256sum install flock stat awk grep mktemp python3; do
    command -v "$cmd" >/dev/null 2>&1 || fatal "missing command: $cmd"
done
[ -f "$GENERATOR" ] || fatal "generator not found: $GENERATOR"

install -d -m 0755 "$USERS_DIR"
install -d -m 0700 "$BACKUP_ROOT"
install -d -m 0755 "$(dirname "$LOCK_FILE")"

exec 9>"$LOCK_FILE"
flock -w 120 9 || fatal 'directory busy; retry later'

work="$(mktemp -d "$USERS_DIR/.refresh.XXXXXX")"
trap 'rm -rf "$work"' EXIT
remote_csv="$work/user.remote.csv"
patched_csv="$work/user.csv"
candidate="$work/users.db"

# Use the origin's modification time to avoid downloading an unchanged export.
curl_args=(-fLsS --remote-time --retry 3 --retry-delay 2 --connect-timeout 15 --max-time 180)
if [[ -s "$UPSTREAM_CSV" && "$SOURCE_URL" == https://* ]]; then
    curl_args+=(--time-cond "$UPSTREAM_CSV")
fi
status="$(curl "${curl_args[@]}" -A 'XLX-Modern-Installer/1.4 (+https://github.com/PU2PNY/XLX-Modern-Installer)'     "$SOURCE_URL" -o "$remote_csv" -w '%{http_code}')"
if [[ "$status" == 304 && -s "$UPSTREAM_CSV" ]]; then
    remote_csv="$UPSTREAM_CSV"
fi
size="$(stat -c '%s' "$remote_csv")"
[ "$size" -ge 1000000 ] || fatal "download is too small: $size bytes"
python3 "$MERGER" merge "$BASE_CSV" "$remote_csv" "$PATCH_DB" "$ALIASES" "$patched_csv" "$work/stage.db"
changes="$(sqlite3 "$work/stage.db" 'SELECT COUNT(*) FROM affected;')"
source_rows="$(sqlite3 "$work/stage.db" 'SELECT COUNT(*) FROM remote;')"
[ "$source_rows" -ge 1000 ] || fatal 'source has too few valid rows'

publish_db=false
if [[ ! -s "$DB" || "$changes" != 0 ]]; then
    php "$GENERATOR" "$patched_csv" "$candidate"
    [ -s "$candidate" ] || fatal 'candidate database was not created'
    python3 "$MERGER" preserve-sql "$work/stage.db" "$DB" "$candidate"
    [[ "$(sqlite3 "$candidate" 'PRAGMA integrity_check;')" == ok ]] || fatal 'candidate failed integrity check'
    rows="$(sqlite3 "$candidate" 'SELECT COUNT(*) FROM users;')"
    [ "$rows" -ge 1000 ] || fatal "candidate has too few rows: $rows"
    publish_db=true
fi

# Stage all files next to their destinations before any rename. On a partial
# publication failure restore the already-published files from validated copies.
sources=()
targets=()
if $publish_db; then sources+=("$candidate"); targets+=("$DB"); fi
if ! cmp -s "$patched_csv" "$BASE_CSV"; then sources+=("$patched_csv"); targets+=("$BASE_CSV"); fi
if [[ "$remote_csv" != "$UPSTREAM_CSV" ]] && ! cmp -s "$remote_csv" "$UPSTREAM_CSV"; then
    sources+=("$remote_csv"); targets+=("$UPSTREAM_CSV")
fi
if (( ${#sources[@]} == 0 )); then log 'no changes; active database preserved'; exit 0; fi
backup="$(mktemp -d "$BACKUP_ROOT/refresh-$(date +%Y%m%d_%H%M%S)-XXXXXXXX")"
for i in "${!targets[@]}"; do
    target="${targets[i]}"
    if [[ -e "$target" ]]; then
        cp -p -- "$target" "$backup/$i.before"
        cmp -s -- "$target" "$backup/$i.before" || fatal 'backup verification failed'
    fi
    printf '%s\n' "$target" > "$backup/$i.path"
    install -m 0640 -o root -g www-data "${sources[i]}" "$target.new"
    if [[ "$target" == "$UPSTREAM_CSV" ]]; then touch -r "$remote_csv" "$target.new"; fi
done
for i in "${!targets[@]}"; do
    if ! mv -f -- "${targets[i]}.new" "${targets[i]}"; then
        for ((j=i-1; j>=0; j--)); do
            if [[ -e "$backup/$j.before" ]]; then
                cp -p -- "$backup/$j.before" "${targets[j]}.restore"
                mv -f -- "${targets[j]}.restore" "${targets[j]}"
            else
                rm -f -- "${targets[j]}"
            fi
        done
        fatal "publication failed; backup: $backup"
    fi
done
log "published; affected callsigns=$changes backup=$backup"
