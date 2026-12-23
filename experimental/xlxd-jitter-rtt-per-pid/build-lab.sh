#!/usr/bin/env bash
# Isolated XLXD build for the per-PID RTT experiment. Never installs or restarts.
set -Eeuo pipefail
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
[[ $# == 1 ]] || { echo "Usage: bash build-lab.sh NEW_OUTPUT_DIRECTORY" >&2; exit 2; }
[[ $EUID != 0 ]] || { echo "Run as an unprivileged user; this is a laboratory build." >&2; exit 77; }
out="$1"
[[ ! -e "$out" && ! -L "$out" ]] || { echo "Output path already exists." >&2; exit 2; }
mkdir -p -- "$out"
out="$(cd -- "$out" && pwd)"
git clone --quiet --no-checkout https://github.com/ik4nzd/XLXD-2.6.0.git "$out/source"
git -C "$out/source" checkout --quiet --detach a79a3bf8d883bd35911a34648d71e6980726b4e8
[[ "$(git -C "$out/source" rev-parse HEAD)" == a79a3bf8d883bd35911a34648d71e6980726b4e8 ]]
git -C "$out/source" apply --check "$here/patches/xlxd-jitter-rtt-per-pid.patch"
git -C "$out/source" apply "$here/patches/xlxd-jitter-rtt-per-pid.patch"
python3 "$here/tests/test-rtt-per-pid.py" "$out/source/src"
make -C "$out/source/src" -j"${JOBS:-1}"
sha256sum "$out/source/src/xlxd"
echo "LAB BUILD ONLY: no install, service start, restart or production change."
