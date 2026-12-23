#!/usr/bin/env python3
"""Compare normalized non-standard C++ function fingerprints to sanitized production ELF manifests."""
from __future__ import annotations
import base64
import gzip
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

EXCLUDED = (
    "std::", "__gnu_cxx::", "__cxxabiv1::", "typeinfo for ",
    "vtable for ", "VTT for ", "guard variable for ",
)

def load_manifest(path: Path) -> dict:
    raw = base64.b64decode(path.read_text().strip())
    return json.loads(gzip.decompress(raw))

def parse_binary(path: Path) -> dict:
    proc = subprocess.run(
        ["objdump", "-d", "-C", "--no-show-raw-insn", str(path)],
        capture_output=True, text=True, check=True,
    )
    functions: dict[str, list[str]] = {}
    current = None
    for line in proc.stdout.splitlines():
        match = re.match(r"^([0-9a-f]+) <(.+)>:$", line.strip())
        if match:
            current = match.group(2)
            functions.setdefault(current, [])
            continue
        if current:
            match = re.match(r"\s*([0-9a-f]+):\s+([a-z][a-z0-9.]*)\s*(.*?)\s*$", line)
            if not match:
                continue
            opcode = match.group(2)
            args = match.group(3).split("#")[0].strip()
            args = re.sub(
                r"<([^>]+)>",
                lambda item: "<" + re.sub(r"0x[0-9a-f]+", "HEX", item.group(1)) + ">",
                args,
            )
            args = re.sub(r"0x[0-9a-f]+", "HEX", args)
            args = re.sub(r"\b[0-9a-f]{5,}\b", "ADDR", args)
            args = re.sub(r"\b[0-9a-f]{4,}\s+<", "ADDR <", args)
            functions[current].append(opcode + " " + args)

    result = {}
    for name, instructions in functions.items():
        if not instructions or name.startswith(EXCLUDED):
            continue
        result[name] = {
            "sha256": hashlib.sha256("\n".join(instructions).encode()).hexdigest(),
            "instructions": len(instructions),
        }
    return result

def main() -> int:
    if len(sys.argv) != 4:
        print("Usage: compare-function-manifest.py BINARY baseline786|active87b MANIFEST.b64", file=sys.stderr)
        return 2
    binary, stage, manifest_path = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
    expected_all = load_manifest(manifest_path)
    if stage not in expected_all:
        print("Unknown manifest stage:", stage, file=sys.stderr)
        return 2
    scope = expected_all.get("scope", "full")
    expected = expected_all[stage]
    actual = parse_binary(binary)

    missing = sorted(set(expected) - set(actual))
    # Delta manifests intentionally cover only production-specific functions; do not
    # classify every unrelated upstream/std function as an unexpected extra.
    extra = sorted(set(actual) - set(expected)) if scope == "full" else []
    different = sorted(
        name for name in set(expected) & set(actual)
        if expected[name]["sha256"] != actual[name]["sha256"]
    )
    same = len(set(expected) & set(actual)) - len(different)

    print(f"STAGE={stage} SCOPE={scope}")
    print(f"EXPECTED_FUNCTIONS={len(expected)} ACTUAL_FUNCTIONS={len(actual)}")
    print(f"IDENTICAL={same} DIFFERENT={len(different)} MISSING={len(missing)} EXTRA={len(extra)}")
    for name in different[:120]:
        print(
            "DIFF", name,
            "expected=" + expected[name]["sha256"],
            "actual=" + actual[name]["sha256"],
            "expected_insn=" + str(expected[name]["instructions"]),
            "actual_insn=" + str(actual[name]["instructions"]),
        )
    for name in missing[:80]:
        print("MISSING", name)
    for name in extra[:80]:
        print("EXTRA", name)
    return 0 if not (different or missing or extra) else 1

if __name__ == "__main__":
    raise SystemExit(main())
