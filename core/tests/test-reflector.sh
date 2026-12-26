#!/usr/bin/env bash
set -eu
src=$(realpath "$1/src")
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
g++ -std=c++11 -pthread -iquote "$src" -Dmain=xlxd_test_main -c "$src/main.cpp" -o "$tmp/main.o"
mkdir -p "$tmp/rapid-loop"
g++ -std=c++11 -pthread -iquote "$src" -D"XLX_LOOP_STATE_DIR=\"$tmp/rapid-loop\"" -c "$src/cgatekeeper.cpp" -o "$tmp/cgatekeeper-test.o"
objs=()
for obj in "$src"/*.o; do
  [[ "$obj" == "$src/main.o" || "$obj" == "$src/cgatekeeper.o" ]] || objs+=("$obj")
done
g++ -std=c++11 -pthread -iquote "$src" "$here/reflector-test.cpp" "$tmp/main.o" "$tmp/cgatekeeper-test.o" "${objs[@]}" -o "$tmp/test"
XLX_DMR_TX_PAUSE=1 XLX_LOOP_PAUSE_STATUS_FILE="$tmp/loop-active" "$tmp/test"
