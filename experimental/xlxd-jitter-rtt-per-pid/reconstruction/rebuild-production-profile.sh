#!/usr/bin/env bash
# Disposable CI only. Reconstruct the XLX026 production profile, then add the RTT fix.
# Never installs, copies to /xlxd, restarts services, or touches production configuration.
set -Eeuo pipefail

[[ "${CI:-}" == "true" ]] || { echo "CI=true is required; run only on a disposable CI/staging runner." >&2; exit 77; }
[[ $# == 1 ]] || { echo "Usage: $0 NEW_OUTPUT_DIRECTORY" >&2; exit 2; }
out="$1"
[[ ! -e "$out" && ! -L "$out" ]] || { echo "Output path already exists: $out" >&2; exit 2; }

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd -- "$here/../../.." && pwd)"
src="$out/source"
tmp="$out/tests"
mkdir -p "$tmp" /run/xlxd-tx-pause /etc/xlx-modern

base_commit="a79a3bf8d883bd35911a34648d71e6980726b4e8"
expected_base="786269c7312b51e490f3afc10f196c56493d6ff259497009e6222ffb76f7144f"
expected_active="87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea"
jobs="${JOBS:-2}"

echo "XLX026 source reconstruction — CI disposable only"
echo "Upstream: ik4nzd/XLXD-2.6.0@$base_commit"
echo "Compiler:"
g++ --version | head -n 1
ld --version | head -n 1

git clone --no-checkout https://github.com/ik4nzd/XLXD-2.6.0.git "$src"
git -C "$src" checkout --quiet --detach "$base_commit"
[[ "$(git -C "$src" rev-parse HEAD)" == "$base_commit" ]]

apply_patch() {
    local patch="$1"
    echo "APPLY $patch"
    git -C "$src" apply --check --whitespace=nowarn "$patch"
    git -C "$src" apply --whitespace=nowarn "$patch"
}

# Reconstruct the production profile in the same tested order.
apply_patch "$root/experimental/xombe/xlxd-g3-nat-xombe-v13.patch"
apply_patch "$root/experimental/dmr-tx-pause/core.patch"
cp "$root/experimental/dmr-tx-pause/txpause.h" "$src/src/txpause.h"
apply_patch "$root/experimental/xombe/ysf-pause-cgatekeeper.patch"
python3 "$root/experimental/xombe/apply-tot180-g3.py" "$src"
# Port native VW onto the exact G3/TOT180 source profile using the strict, anchored transformer.
python3 "$here/port-g3-tot180-vw.py" "$src"
apply_patch "$here/dmr-burst.patch"
apply_patch "$here/global-burst.patch"

make -C "$src/src" clean
make -C "$src/src" -j"$jobs"

base_sha="$(sha256sum "$src/src/xlxd" | awk '{print $1}')"
echo "BASELINE_786_SHA256=$base_sha"
cp "$src/src/xlxd" "$out/xlxd-baseline-786"
base_hash_match=1
if [[ "$base_sha" != "$expected_base" ]]; then
    echo "BASELINE_HASH_MISMATCH expected=$expected_base actual=$base_sha" >&2
    base_hash_match=0
else
    echo "BASELINE_HASH_MATCH=YES"
fi
python3 "$here/compare-function-manifest.py" "$src/src/xlxd" baseline786 "$here/production-function-manifest.json.gz.b64" || true

# Regression tests for the preserved production profile, before applying RTT.
g++ -std=c++11 -iquote "$src/src" "$root/experimental/dmr-tx-pause/test.cpp" -o "$tmp/dmr-pause-unit"
"$tmp/dmr-pause-unit"

g++ -std=c++11 -iquote "$src/src" "$here/burst-unit.cpp" -o "$tmp/burst-unit"
"$tmp/burst-unit"

g++ -c -std=c++11 -pthread -iquote "$src/src" -Dmain=xlxd_test_main "$src/src/main.cpp" -o "$tmp/main-burst.o"
objects=()
for obj in "$src/src"/*.o; do
    [[ "$obj" == "$src/src/main.o" ]] || objects+=("$obj")
done
g++ -std=c++11 -pthread -iquote "$src/src" "$here/burst-reflector.cpp" "$tmp/main-burst.o" "${objects[@]}" -o "$tmp/burst-reflector"
XLX_DMR_TX_PAUSE=1 "$tmp/burst-reflector"

bash "$root/experimental/xombe/test-tot180-protocol-env.sh" "$src"

# G3/TOT180 VW transport test matches the pinned 2.6.0 source API.
g++ -c -std=c++11 -pthread -iquote "$src/src" -Dmain=xlxd_original_main "$src/src/main.cpp" -o "$tmp/main-vw.o"
g++ -std=c++11 -pthread -iquote "$src/src" "$here/test-g3-tot180-vw.cpp" "$tmp/main-vw.o" "${objects[@]}" -o "$tmp/test-vw-g3-tot180"
"$tmp/test-vw-g3-tot180"

# The production active ELF is the baseline plus the DMR MMDVM Talker Alias patch.
apply_patch "$here/talker-alias-mmdvm.patch"
make -C "$src/src" -j"$jobs"
active_sha="$(sha256sum "$src/src/xlxd" | awk '{print $1}')"
echo "ACTIVE_87B_SHA256=$active_sha"
cp "$src/src/xlxd" "$out/xlxd-active-87b"
active_hash_match=1
if [[ "$active_sha" != "$expected_active" ]]; then
    echo "ACTIVE_HASH_MISMATCH expected=$expected_active actual=$active_sha" >&2
    active_hash_match=0
else
    echo "ACTIVE_HASH_MATCH=YES"
fi
python3 "$here/compare-function-manifest.py" "$src/src/xlxd" active87b "$here/production-function-manifest.json.gz.b64" || true

# Apply only the per-PID RTT correction on top of the reconstructed active source.
apply_patch "$here/../patches/xlxd-jitter-rtt-per-pid.patch"
make -C "$src/src" -j"$jobs"
candidate_sha="$(sha256sum "$src/src/xlxd" | awk '{print $1}')"
echo "RTT_CANDIDATE_SHA256=$candidate_sha"
cp "$src/src/xlxd" "$out/xlxd-rtt-candidate"
python3 "$here/../tests/test-rtt-per-pid.py" "$src/src"

if [[ "$base_hash_match" == "1" ]]; then
    echo "PRODUCTION_BASELINE_REPRODUCTION=PASS"
else
    echo "PRODUCTION_BASELINE_REPRODUCTION=INCOMPLETE"
fi
if [[ "$active_hash_match" == "1" ]]; then
    echo "ACTIVE_PRODUCTION_BINARY_REPRODUCTION=PASS"
else
    echo "ACTIVE_PRODUCTION_BINARY_REPRODUCTION=INCOMPLETE"
fi
echo "RTT_PATCH_BUILD_AND_FOCUSED_TEST=PASS"
echo "BASELINE_HASH_MATCH=$base_hash_match"
echo "ACTIVE_HASH_MATCH=$active_hash_match"
echo "LAB_ONLY=YES"
echo "No install, service start/restart, production file or production configuration was changed."
if [[ "$base_hash_match" != "1" || "$active_hash_match" != "1" ]]; then
    echo "SOURCE_PROVENANCE_REPRODUCTION=INCOMPLETE" >&2
    exit 23
fi
echo "SOURCE_PROVENANCE_REPRODUCTION=PASS"
