#!/usr/bin/env bash
set -Eeuo pipefail
here="$(cd -- "$(dirname -- "$0")" && pwd)"
src="${1:?Uso: test-jitter-replay-guard.sh <diretorio-src>}"
tmp="$(mktemp -d /tmp/xlx026-jitter-guard-test.XXXXXX)"
trap 'rm -rf "$tmp"' EXIT
cxx="${CXX:-g++}"
"$cxx" -std=c++11 -Wall -Wextra -Werror -I "$src" "$here/test-jitter-replay-guard.cpp" -o "$tmp/test-jitter-replay-guard"
"$tmp/test-jitter-replay-guard"
