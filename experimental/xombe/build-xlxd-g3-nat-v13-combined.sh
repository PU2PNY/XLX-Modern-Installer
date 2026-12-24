#!/usr/bin/env bash
set -Eeuo pipefail

here="$(cd -- "$(dirname -- "$0")" && pwd)"
root="$(cd -- "$here/../.." && pwd)"
base_commit="a79a3bf8d883bd35911a34648d71e6980726b4e8"

if [[ "$#" -ge 1 ]]; then
    out="$1"
    mkdir -p "$out"
    if [[ -n "$(find "$out" -mindepth 1 -maxdepth 1 -print -quit)" ]]; then
        echo "ERRO: diretório de saída não está vazio: $out" >&2
        exit 2
    fi
else
    out="$(mktemp -d /tmp/xlx026-g3-tot180.XXXXXX)"
fi

jobs=1
if [[ -n "$(printenv JOBS || true)" ]]; then
    jobs="$(printenv JOBS)"
fi

echo "XLX026 G3/NAT + XOMBE V13 + DMR pause + YSF keep-link + TOT180 + production gain profile + jitter replay guard"
echo "Fonte: ik4nzd/XLXD-2.6.0 @ $base_commit"
echo "Build isolado: $out"
echo "Jobs: $jobs"

git clone https://github.com/ik4nzd/XLXD-2.6.0.git "$out"
git -C "$out" checkout --detach "$base_commit"
test "$(git -C "$out" rev-parse HEAD)" = "$base_commit"

apply_patch() {
    local patch_file="$1"
    echo "Aplicando: $patch_file"
    git -C "$out" apply --check "$patch_file"
    git -C "$out" apply "$patch_file"
}

# Preserve the exact production profile and apply changes in the tested order.
apply_patch "$here/xlxd-g3-nat-xombe-v13.patch"
apply_patch "$here/xlxd-prod-gain-profile.patch"
apply_patch "$here/xlxd-jitter-replay-guard.patch"
apply_patch "$root/experimental/dmr-tx-pause/core.patch"
cp "$root/experimental/dmr-tx-pause/txpause.h" "$out/src/txpause.h"
apply_patch "$here/ysf-pause-cgatekeeper.patch"
python3 "$here/apply-tot180-g3.py" "$out"

# Fail closed if any required production feature is missing.
grep -q 'STREAM_MAX_DURATION' "$out/src/cpacketstream.h"
grep -q 'IsMaxDurationReached' "$out/src/cpacketstream.h"
grep -q 'TX time limit reached for stream' "$out/src/cprotocol.cpp"
grep -q 'BlockTotEndpoint' "$out/src/creflector.cpp"
grep -q 'loop-active' "$out/src/cgatekeeper.cpp"
grep -q 'txpause' "$out/src/creflector.cpp"
grep -Eq '^#define GAIN_YSF_TO_DMR[[:space:]]+0[[:space:]]+' "$out/src/main.h"
grep -Eq '^#define GAIN_DMR_TO_YSF[[:space:]]+-4[[:space:]]+' "$out/src/main.h"

make -C "$out/src" clean
make -C "$out/src" -j"$jobs"

# Initial pre-codec replay must not be evicted by the jitter overrun guard.
bash "$here/test-jitter-replay-guard.sh" "$out/src"

# Shared-core tests cover D-Star/DCS, YSF and DMR while keeping the client online.
bash "$here/test-tot180-protocol-env.sh" "$out"

# Existing DMR pause regression must remain green.
bash "$root/experimental/dmr-tx-pause/test-reflector.sh" "$out"

grep -a -q 'TX time limit reached for stream' "$out/src/xlxd"
sha256sum "$out/src/xlxd"

echo "BUILD_RESULT=PASS"
echo "BUILD_DIR=$out"
echo "Não instalado: este script só compila e testa; não substitui nem reinicia produção."
