#!/usr/bin/env python3
"""Regression: distinct journal events can have identical second-resolution text."""
from pathlib import Path
import subprocess
import tempfile
import sys

DEFAULT = Path(__file__).resolve().parents[1] / "vendor/pp5pk-installer/templates/xlx_log.sh"

def check(source):
    subprocess.run(["bash", "-n", str(source)], check=True)
    txt = source.read_text()
    function = txt[txt.index("write_log() {"):txt.index("# Trap", txt.index("write_log() {")) if "# Trap" in txt else txt.index("trap '", txt.index("write_log() {"))]
    events = []
    for proto, mod in (("DCS", "A"), ("DMR", "C"), ("YSF", "D")):
        opening = f"17 Dec, 07:49:48: Opening stream on module {mod} for TEST / {proto} on TEST with sid 42"
        closing = f"17 Dec, 07:49:48: Closing stream of module {mod}"
        events.extend([opening, closing, opening, closing])
    expired = "17 Dec, 07:49:48: closed expired stream on module A"
    status = "17 Dec, 07:49:48: status"
    events.extend([expired, expired, status, status])
    with tempfile.TemporaryDirectory() as d:
        log, seen = Path(d)/"log", Path(d)/"seen"
        seen.touch()
        shell = 'LOG_FILE="$1"\nTEMP_FILE="$2"\n' + function + '\nshift 2; for line in "$@"; do write_log "$line"; done'
        subprocess.run(["bash", "-c", shell, "test", str(log), str(seen), *events], check=True, stderr=subprocess.DEVNULL)
        assert log.read_text().splitlines() == events[:-1], "lifecycle lost or reordered"
    print(f"PASS {source.name}: DCS/DMR/YSF, same-second reopen/close, expired stream, ordinary dedup")

if __name__ == "__main__":
    for source in sys.argv[1:] or [DEFAULT]:
        check(Path(source))
