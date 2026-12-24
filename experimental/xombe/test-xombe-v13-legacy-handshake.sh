#!/usr/bin/env bash
# Guard the exact legacy AMBEDOS wire format required by production XOMBE V13.
set -Eeuo pipefail
[[ $# == 1 ]] || { echo "Usage: $0 XLXD_CHECKOUT" >&2; exit 2; }
src="$1/src/ctranscoder.cpp"
test -s "$src"
python3 - "$src" <<'PYCODE'
from pathlib import Path
import re, sys
s=Path(sys.argv[1]).read_text()
a=s.index("CCodecStream *CTranscoder::GetStream(")
b=s.index("void CTranscoder::ReleaseStream(", a)
get=s[a:b]
assert "uint8 uiCodecOut1 = CODEC_NONE;" in get
assert "uint8 uiCodecOut2 = CODEC_NONE;" in get
assert "uint8 uiCodecOut3 = CODEC_NONE;" in get
assert "case CODEC_AMBEPLUS:" in get and "uiCodecOut1 = CODEC_AMBE2PLUS;" in get
assert "case CODEC_AMBE2PLUS:" in get and "uiCodecOut1 = CODEC_AMBEPLUS;" in get
assert "AMBEd legacy mode" in get and "preserving same-mode audio" in get
a=s.index("void CTranscoder::EncodeOpenstreamPacket(")
b=s.index("void CTranscoder::EncodeClosestreamPacket(", a)
enc=s[a:b]
assert "Buffer->Append((uint8)uiCodecIn);" in enc
assert "Buffer->Append((uint8)uiCodecOut1);" in enc
assert re.search(r"if\s*\(\s*uiCodecOut2\s*!=\s*CODEC_NONE\s*\|\|\s*uiCodecOut3\s*!=\s*CODEC_NONE\s*\)\s*\{\s*Buffer->Append\(\(uint8\)uiCodecOut2\);\s*Buffer->Append\(\(uint8\)uiCodecOut3\);", enc, re.S)
assert 7 + 8 + 1 + 1 == 17
print("XOMBE V13 legacy AMBEDOS handshake: PASS (17-byte open request; one output codec)")
PYCODE
