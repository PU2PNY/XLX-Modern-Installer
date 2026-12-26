#!/usr/bin/env bash
# Real unattended installation in a disposable container.
# Usage: run.sh UI_LANG DASHBOARD_LANG CERTIFICATES COUNTRY
set -Eeuo pipefail
ui="$1" lang="$2" certificates="$3" country="$4"
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
box="xlx-clean-$$"
docker build -q -t xlx-clean "$root/tests/clean-install" >/dev/null
trap 'docker rm -f "$box" >/dev/null 2>&1 || true' EXIT
# The test reflector must never register itself in the public XLX directory
# or on APRS-IS, so those hosts resolve to the container itself.
docker run -d --name "$box" --privileged --cgroupns=host --tmpfs /run --tmpfs /run/lock \
  -v /sys/fs/cgroup:/sys/fs/cgroup:rw \
  --add-host xlxapi.rlx.lu:127.0.0.1 --add-host rotate.aprs2.net:127.0.0.1 \
  --add-host soam.aprs2.net:127.0.0.1 --add-host xlx.example.org:127.0.0.1 xlx-clean >/dev/null
for _ in $(seq 60); do
  state="$(docker exec "$box" systemctl is-system-running 2>/dev/null || true)"
  [[ "$state" == running || "$state" == degraded ]] && break; sleep 1
done
docker exec "$box" mkdir -p /usr/src/XLX-Modern-Installer
tar -C "$root" --exclude=.git -cf - . | docker exec -i "$box" tar -C /usr/src/XLX-Modern-Installer -xf -

password="$(openssl rand -hex 12)"
yes=Y; [[ "$ui" == pt-BR ]] && yes=S
# Questions 1 to 21, then the final confirmation.
printf '%s\n' 999 xlx.example.org admin@example.org N0CALL Testland UTC '' '' '' '' N "$yes" '' '' '' N 'Test City' 99999 admin gerencia "$password" "$password" '' |
  docker exec -i -e TERM=xterm "$box" bash -c "cd /usr/src/XLX-Modern-Installer && bash start.sh --ui-lang=$ui --lang=$lang --certificates=$certificates --cert-country=$country"

docker exec -i "$box" bash -s -- "$lang" "$certificates" "$country" "$password" < "$root/tests/clean-install/verify.sh"
