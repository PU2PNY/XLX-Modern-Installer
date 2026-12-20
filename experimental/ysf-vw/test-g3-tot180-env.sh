#!/usr/bin/env bash
# Disposable LAB only. Never test the production configuration.
set -Eeuo pipefail
[[ "$EUID" == 0 ]] || { echo 'Run in disposable LAB with root namespaces'; exit 77; }
BUILD="$(realpath "${1:?Usage: test-g3-tot180-env.sh /patched/XLXD-tree}")/src"
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
[[ -x "$BUILD/xlxd" && -d /etc/xlx-modern ]] || exit 77
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir "$TMP/key"
g++ -c -std=c++11 -pthread -iquote "$BUILD" -Dmain=xlxd_original_main "$BUILD/main.cpp" -o "$TMP/main.o"
g++ -c -std=c++11 -pthread -iquote "$BUILD" "$HERE/test-g3-tot180-candidate.cpp" -o "$TMP/test.o"
objects=()
for obj in "$BUILD"/*.o; do [[ "$(basename "$obj")" == main.o ]] || objects+=("$obj"); done
g++ -std=c++11 -pthread "$TMP/test.o" "$TMP/main.o" "${objects[@]}" -o "$TMP/test"
unshare --mount --net --pid --fork --mount-proc --kill-child --propagation private bash -c '
set -e
mount --bind "$1/key" /etc/xlx-modern
ip link set lo up
exec timeout 40 "$1/test"
' _ "$TMP"
