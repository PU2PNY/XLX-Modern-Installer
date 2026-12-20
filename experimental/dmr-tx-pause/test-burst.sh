#!/usr/bin/env bash
set -euo pipefail
src=$(realpath "$1/src")
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -std=c++11 -iquote "$src" "$here/burst-unit.cpp" -o "$tmp/unit"
"$tmp/unit"
g++ -std=c++11 -pthread -iquote "$src" -Dmain=xlxd_test_main -c "$src/main.cpp" -o "$tmp/main.o"
objs=()
for obj in "$src"/*.o; do [[ "$obj" == "$src/main.o" ]] || objs+=("$obj"); done
g++ -std=c++11 -pthread -iquote "$src" "$here/burst-reflector.cpp" "$tmp/main.o" "${objs[@]}" -o "$tmp/test"
# On a non-root lab, the existing runtime directory may not be writable.
# Test publication separately with a private mount namespace; never overwrite a live status file.
XLX_DMR_TX_PAUSE=1 XLX_LOOP_PAUSE_STATUS_FILE="$tmp/loop-active" "$tmp/test"
