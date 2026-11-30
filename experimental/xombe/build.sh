#!/usr/bin/env bash
# Reproducible isolated Xombe/AMBED build. Does not install or start services.
set -Eeuo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
[[ $# == 1 || $# == 2 ]] || { echo 'Usage: build.sh NEW_OUTPUT_DIRECTORY [v4|xlx026-v9|xlx026-v13-neutral]' >&2; exit 2; }
profile="${2:-v4}"
jobs="${JOBS:-2}"
[[ "$jobs" =~ ^[1-9][0-9]*$ ]] || { echo "JOBS must be a positive integer" >&2; exit 2; }
case "$profile" in
    v4|xlx026-v9|xlx026-v13-neutral) ;;
    *) echo "Unknown Xombe profile: $profile" >&2; exit 2 ;;
esac
[[ $EUID != 0 ]] || { echo 'Run unprivileged in Debian 12 lab.' >&2; exit 77; }
out="$1"; mkdir -- "$out"; out="$(cd "$out" && pwd)"
git clone --quiet https://github.com/PP5PK/XLX-SoftAMBE_Installer.git "$out/installer"
git -C "$out/installer" checkout --quiet --detach eff797298744f3b2e1db7bb5b9424db18a03827b
patch="$out/installer/patches/xlxd-ambed-softambe.patch"
[[ "$(git -C "$out/installer" hash-object "$patch")" == dca3f9015edf017458f192b744c5b78889769258 ]]
git clone --quiet https://github.com/PP5PK/xlxd.git "$out/xlxd"
git -C "$out/xlxd" checkout --quiet --detach f10f91bdc5c19ad5b435d96a6595f945403e093a
git -C "$out/xlxd" apply --check --whitespace=nowarn "$patch"
git -C "$out/xlxd" apply --whitespace=nowarn "$patch"
git -C "$out/xlxd" apply --check --whitespace=nowarn "$here/ambed-adapter-v4.patch"
git -C "$out/xlxd" apply --whitespace=nowarn "$here/ambed-adapter-v4.patch"
git clone --quiet https://github.com/x0rro/xombe.git "$out/src"
git -C "$out/src" checkout --quiet --detach 2f0a8e744645b51c1749a39c8a4ee581fef1f20a
git -C "$out/src" apply --check "$here/xombe-gain-v4.patch"
git -C "$out/src" apply "$here/xombe-gain-v4.patch"
if [[ "$profile" != v4 ]]; then
if [[ "$profile" == xlx026-v9 ]]; then
    dstar_gain="-0.5"
    dmr_gain="4.984032904"
else
    # Preserve the V13 D-STAR -> AMBE+2 gain while removing the extra
    # DMR/YSF -> D-STAR boost, matching the XOMBE upstream default.
    dstar_gain="-2.991446018"
    dmr_gain="0.0"
fi
python3 - "$out/src" "$out/xlxd/ambed/cstream.cpp" "$dstar_gain" "$dmr_gain" <<'PY'
from pathlib import Path
import sys
src=Path(sys.argv[1]); adapter=Path(sys.argv[2])
dstar_gain=sys.argv[3]; dmr_gain=sys.argv[4]
def replace_once(path, old, new):
    text=path.read_text()
    if text.count(old) != 1:
        raise SystemExit(f"Expected one source anchor in {path}: {old!r}")
    path.write_text(text.replace(old,new))
replace_once(src/"include/xombe.h",
    "XOMBE_API void xombe_xc_set_dstar_to_dmr_gain(xombe_xc *x, float gain_log2);",
    "XOMBE_API void xombe_xc_set_dstar_to_dmr_gain(xombe_xc *x, float gain_log2);\nXOMBE_API void xombe_xc_set_dmr_to_dstar_gain(xombe_xc *x, float gain_log2);")
replace_once(src/"src/dstar/xc_state.h",
    "    int out;                  /* enum xombe_xc_out of the last frame */",
    "    int out;                  /* enum xombe_xc_out of the last frame */\n    float output_gain_log2; /* opt-in DMR -> D-STAR gain */")
replace_once(src/"src/dstar/xcode.c",
    "tgt[l] = (1.0f - fr) * a[i] + fr * a[i < L ? i + 1 : L];",
    "tgt[l] = (1.0f - fr) * a[i] + fr * a[i < L ? i + 1 : L] + x->output_gain_log2;")
with (src/"src/dstar/xc.c").open("a") as f:
    f.write("\n/* Optional per-stream DMR -> D-STAR gain. Zero preserves upstream behavior. */\n"
            "void xombe_xc_set_dmr_to_dstar_gain(xombe_xc *x, float gain_log2)\n"
            "{\n"
            "    if (x && x->from == XOMBE_DMR)\n"
            "        x->u.f.output_gain_log2 = gain_log2;\n"
            "}\n")
replace_once(adapter,
    "                    xombe_xc_set_dstar_to_dmr_gain(m_Xombe, -0.5f);",
    f"                    xombe_xc_set_dstar_to_dmr_gain(m_Xombe, {dstar_gain}f);")
replace_once(adapter,
    f"                    xombe_xc_set_dstar_to_dmr_gain(m_Xombe, {dstar_gain}f);",
    f"                    xombe_xc_set_dstar_to_dmr_gain(m_Xombe, {dstar_gain}f);\n"
    "                else if (m_uiCodecIn == CODEC_AMBE2PLUS && m_uiCodecOut == CODEC_AMBEPLUS)\n"
    f"                    xombe_xc_set_dmr_to_dstar_gain(m_Xombe, {dmr_gain}f);")
PY
fi
cmake -S "$out/src" -B "$out/build-release" -DCMAKE_BUILD_TYPE=Release -DXOMBE_WERROR=ON
cmake --build "$out/build-release" -j"$jobs"
ctest --test-dir "$out/build-release" --output-on-failure
cp -a "$out/xlxd/ambed" "$out/ambed-xombe"
python3 - "$out/ambed-xombe/makefile" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1]);s=p.read_text()
for old,new in [('CFLAGS=-c -std=c++11 -pthread','CFLAGS=-c -std=c++11 -pthread -I../src/include -I../build-release/include'),('$(FTDI_LIBS) -o $@','$(FTDI_LIBS) ../build-release/libxombe.a -lm -o $@')]:
    assert s.count(old)==1
    s=s.replace(old,new)
p.write_text(s)
PY
make -C "$out/ambed-xombe" clean
make -C "$out/ambed-xombe" -j"$jobs" NO_FTDI=1
if [[ "$profile" == xlx026-v13-neutral ]]; then
python3 - "$out/ambed-xombe/ambed" <<'PY'
import re, struct, subprocess, sys
binary=sys.argv[1]
dis=subprocess.run(["objdump","-d","-C",binary],check=True,text=True,capture_output=True).stdout.splitlines()
def gain_for(setter):
    idx=next(i for i,line in enumerate(dis) if "call" in line and f"<{setter}>" in line)
    ref=next(line for line in reversed(dis[max(0,idx-4):idx]) if "<FILTER_TAPS+0x" in line)
    addr=int(re.search(r"#\s*([0-9a-f]+)\s+<FILTER_TAPS\+0x",ref).group(1),16)
    dump=subprocess.run(["objdump","-s",f"--start-address={hex(addr)}",f"--stop-address={hex(addr+4)}",binary],check=True,text=True,capture_output=True).stdout
    row=next(line for line in dump.splitlines() if re.match(r"\s*[0-9a-f]+\s+[0-9a-f]{8}",line))
    raw=bytes.fromhex(row.split()[1])
    return struct.unpack("<f",raw)[0]
dstar=gain_for("xombe_xc_set_dstar_to_dmr_gain")
dmr=gain_for("xombe_xc_set_dmr_to_dstar_gain")
print(f"Verified per-stream log2 gains: D-STAR->DMR/YSF={dstar:.9f}; DMR/YSF->D-STAR={dmr:.9f}")
if abs(dstar-(-2.991446018))>1e-5 or abs(dmr)>1e-7:
    raise SystemExit("V13-neutral gain verification failed")
PY
fi
sha256sum "$out/ambed-xombe/ambed"
echo "Build and 88 upstream regression tests complete; no service started."
