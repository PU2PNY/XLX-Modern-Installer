#!/usr/bin/env bash
# Reproducible XLX026 G3-NAT / XOMBE V13-compatible XLXD build.
# Builds only; never installs, restarts or changes production services.
set -Eeuo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
[[ $# == 1 ]] || { echo "Usage: bash build-xlxd-g3-nat-v13.sh NEW_CHECKOUT" >&2; exit 2; }
[[ $EUID != 0 ]] || { echo "Run as an unprivileged user on Debian 12." >&2; exit 77; }
out="$1"
[[ ! -e "$out" && ! -L "$out" ]] || { echo "Checkout path already exists." >&2; exit 2; }
git clone --no-checkout https://github.com/ik4nzd/XLXD-2.6.0.git "$out"
git -C "$out" checkout --quiet --detach a79a3bf8d883bd35911a34648d71e6980726b4e8
patch="$here/xlxd-g3-nat-xombe-v13.patch"
git -C "$out" apply --check --whitespace=nowarn "$patch"
git -C "$out" apply --whitespace=nowarn "$patch"
bash "$here/test-xombe-v13-legacy-handshake.sh" "$out"
grep -q '^#define NB_OF_MODULES[[:space:]]*5' "$out/src/main.h"
grep -q '^#define NB_OF_PROTOCOLS[[:space:]]*9' "$out/src/main.h"
grep -q 'filter-out cm17protocol.cpp cnxdnprotocol.cpp cp25protocol.cpp' "$out/src/makefile"
! grep -q 'new CM17Protocol\|new CNxdnProtocol\|new CP25Protocol' "$out/src/cprotocols.cpp"
make -C "$out/src" clean
make -C "$out/src" -j"${JOBS:-2}"
sha256sum "$out/src/xlxd"
echo "Validated XLX026 profile: 5 modules, 9 registered protocols; M17/NXDN/P25 remain disabled."
echo "LAB BUILD ONLY — no install, service restart, XOMBE modification or production activation."
