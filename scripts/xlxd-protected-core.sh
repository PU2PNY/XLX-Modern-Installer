#!/usr/bin/env bash
# Protected XLXD core. Keeps the module count and YSF settings of the current
# installation, saves the previous core and restores it if the new one does not
# stay up. It does not include any vocoder or transcoder.
set -Eeuo pipefail
trap 'rc=$?; printf "\n[ERROR] line %s, code %s: %s\n" "$LINENO" "$rc" "$BASH_COMMAND" >&2; exit "$rc"' ERR

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM="https://github.com/ik4nzd/XLXD-2.6.0.git"
COMMIT="a79a3bf8d883bd35911a34648d71e6980726b4e8"
BUILD="${XLX_PROTECTED_BUILD_DIR:-/usr/src/xlxd-protected}"
CURRENT_MAIN_H="${XLX_CURRENT_MAIN_H:-/usr/src/xlxd/src/main.h}"
BIN="${XLX_CORE_BIN:-/xlxd/xlxd}"
BACKUPS="${XLX_CORE_BACKUPS:-/var/backups/xlx-reflector/protected-core}"
CONTROL="${XLX_CONTROL_DIR:-/etc/xlx-modern-control}"
KEYS=(NB_OF_MODULES YSF_PORT YSF_DEFAULT_NODE_TX_FREQ YSF_DEFAULT_NODE_RX_FREQ YSF_AUTOLINK_ENABLE YSF_AUTOLINK_MODULE)

LANGUAGE="${XLX_UI_LANG:-}"
ACTION=""
usage(){
  cat <<'EOF'
Usage / Uso: sudo bash scripts/xlxd-protected-core.sh ACTION [--ui-lang=pt-BR|en]
  --check      show what would be used; changes nothing / só verifica
  --build      download, patch, compile and test; installs nothing / só compila
  --install    back up the current core, install the built one, verify / instala
  --rollback   restore the core saved by the last --install / restaura
EOF
}
for arg in "$@"; do
  case "$arg" in
    --check|--build|--install|--rollback) [[ -z "$ACTION" ]] || { usage >&2; exit 2; }; ACTION="${arg#--}" ;;
    --ui-lang=pt-BR|--ui-lang=en) LANGUAGE="${arg#*=}" ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
[[ -n "$ACTION" ]] || { usage >&2; exit 2; }
[[ -n "$LANGUAGE" ]] || { case "${LANG:-}" in pt*) LANGUAGE=pt-BR ;; *) LANGUAGE=en ;; esac; }
say(){ if [[ "$LANGUAGE" == en ]]; then printf '%s\n' "$2"; else printf '%s\n' "$1"; fi; }
fail(){ printf '[ERROR] ' >&2; say "$1" "$2" >&2; exit 1; }
sha(){ sha256sum "$1" | awk '{print $1}'; }

setting(){ sed -nE "s/^[[:space:]]*#define[[:space:]]+$1[[:space:]]+('[A-Z]'|[0-9]+).*/\1/p" "$2" | head -n1; }

check(){
  local key value
  [[ -r "$CURRENT_MAIN_H" ]] || fail "Configuração do XLXD atual não encontrada: $CURRENT_MAIN_H" "Current XLXD settings not found: $CURRENT_MAIN_H"
  for key in "${KEYS[@]}"; do
    value="$(setting "$key" "$CURRENT_MAIN_H")"
    [[ -n "$value" ]] || fail "Valor $key não encontrado." "Value $key not found."
    printf '%s=%s\n' "$key" "$value"
  done
  for key in git make g++ python3; do
    command -v "$key" >/dev/null 2>&1 || fail "Falta o comando $key." "Command $key is missing."
  done
}

build(){
  local key value patches="$ROOT/core/patches"
  check
  if [[ -e "$BUILD" ]]; then
    [[ -f "$BUILD/.xlx-protected-build" ]] || fail "A pasta $BUILD já existe e não foi criada por este script." "Folder $BUILD exists and was not created by this script."
    rm -rf -- "$BUILD"
  fi
  mkdir -p "$BUILD"; touch "$BUILD/.xlx-protected-build"
  git clone --quiet "$UPSTREAM" "$BUILD/src-tree"
  local src="$BUILD/src-tree"
  git -C "$src" checkout --quiet --detach "$COMMIT"
  git -C "$src" apply "$patches/01-profile.patch"
  git -C "$src" apply "$patches/02-tx-pause.patch"
  cp "$ROOT/core/src/txpause.h" "$src/src/txpause.h"
  git -C "$src" apply "$patches/03-ysf-keep-link.patch"
  python3 "$patches/04-tx-limit.py" "$src" >/dev/null
  git -C "$src" apply "$patches/05-ysf-gain.patch"
  git -C "$src" apply "$patches/06-repeat-guard.patch"
  for key in "${KEYS[@]}"; do
    value="$(setting "$key" "$CURRENT_MAIN_H")"
    sed -i -E "s/^([[:space:]]*#define[[:space:]]+$key[[:space:]]+)('[A-Z]'|[0-9]+)/\1$value/" "$src/src/main.h"
    [[ "$(setting "$key" "$src/src/main.h")" == "$value" ]] || fail "Não foi possível manter $key." "Could not keep $key."
  done
  grep -q 'IsMaxDurationReached' "$src/src/cpacketstream.h"
  grep -q 'ReportRapidStreamClose' "$src/src/cgatekeeper.cpp"
  make -C "$src/src" clean >/dev/null
  make -C "$src/src" -j"${JOBS:-1}" >"$BUILD/build.log" 2>&1 || { tail -n 30 "$BUILD/build.log" >&2; fail 'A compilação falhou.' 'Compilation failed.'; }
  [[ -x "$src/src/xlxd" ]]
  sha "$src/src/xlxd" > "$BUILD/xlxd.sha256"
  say "Compilado, nada foi instalado: $src/src/xlxd" "Built, nothing was installed: $src/src/xlxd"
}

require_root(){ [[ "$(id -u)" -eq 0 ]] || fail 'Execute como root.' 'Run as root.'; }

core_is_healthy(){
  sleep "${XLX_CORE_SETTLE_SECONDS:-8}"
  systemctl is-active --quiet xlxd && [[ "$(sha /proc/"$(systemctl show xlxd -p MainPID --value)"/exe)" == "$1" ]]
}

# The Admin refuses to restart a core whose fingerprint it does not know.
trust_core(){
  local hash="$1" version="$2"
  [[ -f "$CONTROL/config.php" && -f "$CONTROL/helper.conf" ]] || return 0
  php -r '$f=$argv[1];$c=require $f;$c["expected_core_sha"]=$argv[2];$c["expected_core_version"]=$argv[3];$t=$f.".tmp";if(file_put_contents($t,"<?php\ndeclare(strict_types=1);\nreturn ".var_export($c,true).";\n")===false)exit(1);chmod($t,0640);chgrp($t,"www-data");exit(rename($t,$f)?0:1);' "$CONTROL/config.php" "$hash" "$version"
  sed -i -E "s/^EXPECTED_SHA=.*/EXPECTED_SHA=\"$hash\"/; s/^EXPECTED_VERSION=.*/EXPECTED_VERSION=\"$version\"/" "$CONTROL/helper.conf"
}

restore_from(){
  local dir="$1"
  (cd "$dir" && sha256sum --quiet -c SHA256SUMS)
  install -m 0755 "$dir/xlxd" "$BIN.new"; mv -f "$BIN.new" "$BIN"
  if [[ -f "$dir/config.php" ]]; then
    cp -a "$dir/config.php" "$CONTROL/config.php"; cp -a "$dir/helper.conf" "$CONTROL/helper.conf"
  fi
  systemctl restart xlxd
  core_is_healthy "$(sha "$dir/xlxd")"
}

install_core(){
  require_root
  local new="$BUILD/src-tree/src/xlxd" dir hash version
  [[ -x "$new" && -s "$BUILD/xlxd.sha256" ]] || fail 'Execute primeiro com --build.' 'Run with --build first.'
  hash="$(sha "$new")"
  [[ "$hash" == "$(cat "$BUILD/xlxd.sha256")" ]] || fail 'O arquivo compilado mudou; compile de novo.' 'The built file changed; build again.'
  [[ -x "$BIN" ]] || fail "XLXD não encontrado em $BIN." "XLXD not found at $BIN."
  version="$(awk '/#define VERSION_(MAJOR|MINOR|REVISION)/{v=v (v?".":"") $3} END{print v}' "$BUILD/src-tree/src/main.h")"
  dir="$BACKUPS/$(date +%Y%m%d_%H%M%S)"
  install -d -m 0700 "$dir"
  cp -a "$BIN" "$dir/xlxd"
  if [[ -f "$CONTROL/config.php" && -f "$CONTROL/helper.conf" ]]; then cp -a "$CONTROL/config.php" "$CONTROL/helper.conf" "$dir/"; fi
  (cd "$dir" && sha256sum -- * > SHA256SUMS && sha256sum --quiet -c SHA256SUMS)
  printf 'd /run/xlxd-tx-pause 0755 root root -\n' > /etc/tmpfiles.d/xlxd-tx-pause.conf
  systemd-tmpfiles --create /etc/tmpfiles.d/xlxd-tx-pause.conf
  # The G3 protocol of this core reads this file; never replace an existing one.
  [[ -e "$(dirname "$BIN")/xlxd.terminal" ]] || install -m 0644 "$BUILD/src-tree/config/xlxd.terminal" "$(dirname "$BIN")/xlxd.terminal"
  install -m 0755 "$new" "$BIN.new"; mv -f "$BIN.new" "$BIN"
  systemctl restart xlxd
  if core_is_healthy "$hash" && trust_core "$hash" "$version"; then
    ln -sfn "$dir" "$BACKUPS/latest"
    say "Núcleo protegido ativo. Backup: $dir" "Protected core is running. Backup: $dir"
  else
    say 'O novo núcleo não ficou estável; restaurando o anterior.' 'The new core was not stable; restoring the previous one.' >&2
    restore_from "$dir" || fail "Restauração falhou. Backup em $dir" "Restore failed. Backup at $dir"
    exit 1
  fi
}

rollback(){
  require_root
  [[ -d "$BACKUPS/latest" ]] || fail 'Nenhum backup deste script foi encontrado.' 'No backup from this script was found.'
  restore_from "$(readlink -f "$BACKUPS/latest")" || fail 'O núcleo anterior não iniciou.' 'The previous core did not start.'
  say 'Núcleo anterior restaurado.' 'Previous core restored.'
}

case "$ACTION" in
  check) check; say 'Tudo pronto. Nada foi alterado.' 'Ready. Nothing was changed.' ;;
  build) build ;;
  install) install_core ;;
  rollback) rollback ;;
esac
