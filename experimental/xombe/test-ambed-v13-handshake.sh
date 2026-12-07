#!/usr/bin/env bash
set -Eeuo pipefail
[[ $# == 1 ]] || { echo "Usage: $0 XLXD_CHECKOUT" >&2; exit 2; }
src="$(realpath "$1/src")"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

g++ -std=c++11 -pthread -iquote "$src" -Dmain=xlxd_test_main -c "$src/main.cpp" -o "$tmp/main.o"
objs=()
for obj in "$src"/*.o; do
  [[ "$obj" == "$src/main.o" ]] || objs+=("$obj")
done
g++ -std=c++11 -pthread -iquote "$src" "$here/test-ambed-v13-handshake.cpp" "$tmp/main.o" "${objs[@]}" -o "$tmp/test"
"$tmp/test"
