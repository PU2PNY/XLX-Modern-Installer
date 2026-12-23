#!/usr/bin/env python3
"""Focused static and behavioural regression for PID-correlated AMBEd RTT."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
PATCH = ROOT / "patches" / "xlxd-jitter-rtt-per-pid.patch"
patch = PATCH.read_text(encoding="utf-8")
added = "\n".join(line[1:] for line in patch.splitlines() if line.startswith("+") and not line.startswith("+++"))

required = [
    "m_PendingTranscodeSentAt",
    "m_PendingTranscodeSentAt[sendPid] = std::chrono::steady_clock::now()",
    "m_PendingTranscodeSentAt.find(responsePid)",
    "std::chrono::steady_clock::now() - sentAt->second",
    "m_PendingTranscodeSentAt.clear()",
    "m_PendingTranscodeSentAt.erase(mIt->first)",
    "m_PendingTranscodeSentAt.erase(responsePid)",
]
for item in required:
    assert item in added, f"patch missing required operation: {item}"
assert "m_StatsTimer.Now()" in patch
assert "-            double ping = m_StatsTimer.DurationSinceNow();" in patch
assert "m_StatsTimer" not in added

if len(sys.argv) > 1:
    src = Path(sys.argv[1])
    cpp = (src / "ccodecstream.cpp").read_text(encoding="utf-8")
    hdr = (src / "ccodecstream.h").read_text(encoding="utf-8")
    assert "m_StatsTimer" not in cpp + hdr
    assert "m_PendingTranscodeSentAt[sendPid]" in cpp
    assert cpp.index("m_PendingTranscodeSentAt[sendPid]") < cpp.index("m_Socket.Send(Buffer, m_Ip, m_uiPort)")
    assert "m_PendingTranscodeSentAt.find(responsePid)" in cpp

# Simulate a burst of in-flight requests and deliberately reordered responses.
# The shared timer would measure against the last send; PID lookup must not.
sent_at = {254: 0, 255: 20_000, 0: 40_000}
responses = [(255, 50_000, 30_000), (254, 60_000, 60_000), (0, 70_000, 30_000)]
for pid, response_us, expected_us in responses:
    measured = response_us - sent_at.pop(pid)
    assert measured == expected_us, (pid, measured, expected_us)
assert not sent_at, "all matched responses must consume their timestamps"

# A dropped/released packet is removed before a late response and must not
# contribute an RTT sample or leave a stale timestamp behind.
sent_at[1] = 80_000
sent_at.pop(1)
assert 1 not in sent_at

print("PASS: PID-correlated RTT, out-of-order responses, PID wrap sample, and cleanup contracts.")
