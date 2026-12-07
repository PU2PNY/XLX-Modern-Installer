#!/usr/bin/env bash
# Combined XLX026 production-reference build:
# G3-NAT + XOMBE V13 (17-byte AMBEDOS) + DMR TX pause + YSF keep-link pause.
# Builds and tests locally only. Never installs or restarts production services.
set -Eeuo pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$here/../.." && pwd)"
[[ $# == 1 ]] || { echo "Usage: bash build-xlxd-g3-nat-v13-combined.sh NEW_CHECKOUT" >&2; exit 2; }
[[ $EUID != 0 ]] || { echo "Run as an unprivileged user on Debian 12." >&2; exit 77; }
out="$1"
[[ ! -e "$out" && ! -L "$out" ]] || { echo "Checkout path already exists." >&2; exit 2; }

git clone --no-checkout https://github.com/ik4nzd/XLXD-2.6.0.git "$out"
git -C "$out" checkout --quiet --detach a79a3bf8d883bd35911a34648d71e6980726b4e8

# Apply the V13-compatible five-module/nine-protocol production profile first.
git -C "$out" apply --check --whitespace=nowarn "$here/xlxd-g3-nat-xombe-v13.patch"
git -C "$out" apply --whitespace=nowarn "$here/xlxd-g3-nat-xombe-v13.patch"

# Apply the approved DMR TX pause implementation on top of the V13 profile.
git -C "$out" apply --check "$root/experimental/dmr-tx-pause/core.patch"
git -C "$out" apply "$root/experimental/dmr-tx-pause/core.patch"
install -m 0644 "$root/experimental/dmr-tx-pause/txpause.h" "$out/src/txpause.h"

# Retain the YSF loop-pause behavior without disconnecting the station.
git -C "$out" apply --check "$here/ysf-loop-pause-keep-link.patch"
git -C "$out" apply "$here/ysf-loop-pause-keep-link.patch"

grep -q '^#define NB_OF_MODULES[[:space:]]*5' "$out/src/main.h"
grep -q '^#define NB_OF_PROTOCOLS[[:space:]]*9' "$out/src/main.h"
grep -q 'uiCodecOut2 != CODEC_NONE || uiCodecOut3 != CODEC_NONE' "$out/src/ctranscoder.cpp"
grep -q '/run/xlxd-tx-pause/loop-active' "$out/src/cgatekeeper.cpp"
grep -q 'reconnectSession' "$out/src/creflector.cpp"
grep -q 'filter-out cm17protocol.cpp cnxdnprotocol.cpp cp25protocol.cpp' "$out/src/makefile"
! grep -q 'new CM17Protocol\|new CNxdnProtocol\|new CP25Protocol' "$out/src/cprotocols.cpp"

make -C "$out/src" clean
make -C "$out/src" -j"${JOBS:-2}"

bash "$here/test-ambed-v13-handshake.sh" "$out"
sha256sum "$out/src/xlxd"

echo "PASS: five modules, nine protocols and legacy 17-byte XOMBE V13 handshake; DMR pause and YSF keep-link code are included."
echo "Run experimental/dmr-tx-pause/test-reflector.sh separately in an isolated mount namespace to test the DMR pause state file."
echo "M17/NXDN/P25 remain disabled."
echo "LAB BUILD ONLY — no install, service restart, XOMBE modification or production activation."
