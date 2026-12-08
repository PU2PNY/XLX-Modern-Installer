#!/usr/bin/env python3
"""Apply the XLX026 180-second TX limit to the pinned G3/NAT + XOMBE V13 XLXD tree.

This is intentionally an exact, fail-closed source transformation. It refuses
unknown source layouts and duplicate application instead of guessing.
"""

from pathlib import Path
import re
import sys


def fail(message: str) -> None:
    raise SystemExit(f"TOT180 APPLY ERROR: {message}")


def read(path: Path) -> str:
    if not path.is_file():
        fail(f"required source file missing: {path}")
    return path.read_text(encoding="utf-8")


def write(path: Path, text: str) -> None:
    path.write_text(text, encoding="utf-8")


def replace_once(text: str, old: str, new: str, label: str) -> str:
    count = text.count(old)
    if count != 1:
        fail(f"{label}: expected exactly one anchor, found {count}")
    return text.replace(old, new, 1)


def replace_regex_once(text: str, pattern: str, replacement: str, label: str) -> str:
    updated, count = re.subn(pattern, replacement, text, count=1, flags=re.MULTILINE)
    if count != 1:
        fail(f"{label}: expected exactly one regex match, found {count}")
    return updated


def replace_function(text: str, signature: str, replacement: str, label: str) -> str:
    start = text.find(signature)
    if start < 0:
        fail(f"{label}: function signature not found")
    brace = text.find("{", start)
    if brace < 0:
        fail(f"{label}: opening brace not found")

    depth = 0
    end = -1
    for index in range(brace, len(text)):
        char = text[index]
        if char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                end = index
                break

    if end < 0:
        fail(f"{label}: function braces are unbalanced")

    return text[:start] + replacement + text[end + 1:]


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: apply-tot180-g3.py /path/to/XLXD-2.6.0")

    root = Path(sys.argv[1]).resolve()
    src = root / "src"
    if not src.is_dir():
        fail(f"not an XLXD source root: {root}")

    cp_h = src / "cpacketstream.h"
    cp_cpp = src / "cpacketstream.cpp"
    protocol_cpp = src / "cprotocol.cpp"
    reflector_h = src / "creflector.h"
    reflector_cpp = src / "creflector.cpp"

    original = {
        cp_h: read(cp_h),
        cp_cpp: read(cp_cpp),
        protocol_cpp: read(protocol_cpp),
        reflector_h: read(reflector_h),
        reflector_cpp: read(reflector_cpp),
    }

    if "STREAM_MAX_DURATION" in original[cp_h] or "BlockTotEndpoint" in original[reflector_h]:
        fail("TOT180 markers already exist; refusing duplicate application")

    # CPacketStream: measure from accepted stream open, not from last packet.
    text = original[cp_h]
    text = replace_once(
        text,
        "#define STREAM_TIMEOUT      (1.600)",
        "#define STREAM_TIMEOUT      (1.600)\n"
        "#ifndef STREAM_MAX_DURATION\n"
        "#define STREAM_MAX_DURATION (180.0)\n"
        "#endif",
        "stream duration constant",
    )
    text = replace_regex_once(
        text,
        r"(^\s*bool\s+IsExpired\(void\)\s+const\s*\{[^\n]*\}\s*$)",
        r"\1\n    bool            IsMaxDurationReached(void) const { return (m_OpenTime.DurationSinceNow() >= STREAM_MAX_DURATION); }",
        "CPacketStream max-duration predicate",
    )
    text = replace_once(
        text,
        "CTimePoint          m_LastPacketTime;",
        "CTimePoint          m_LastPacketTime;\n"
        "    CTimePoint          m_OpenTime;",
        "CPacketStream open-time field",
    )
    write(cp_h, text)

    text = original[cp_cpp]
    text = replace_regex_once(
        text,
        r"(m_CachedOwnerIp\s*=\s*client->GetIp\(\);\s*"
        r"m_bHasCachedOwnerIp\s*=\s*true;\s*)"
        r"(m_LastPacketTime\.Now\(\);)",
        r"\1m_OpenTime.Now();\n        \2",
        "CPacketStream::Open start time",
    )
    write(cp_cpp, text)

    # CProtocol: enforce the cap for every protocol using the shared stream path.
    text = original[protocol_cpp]
    text = replace_once(
        text,
        "#include <random>\n",
        "#include <random>\n#include <iostream>\n",
        "cprotocol iostream include",
    )
    text = replace_once(
        text,
        "void CProtocol::OnDvFramePacketIn(CDvFramePacket *Frame, const CIp *Ip)\n{\n",
        "void CProtocol::OnDvFramePacketIn(CDvFramePacket *Frame, const CIp *Ip)\n"
        "{\n"
        "    // Drop all voice frames from a TOT-limited endpoint. This also\n"
        "    // prevents late-entry buffering from reopening the timed-out TX.\n"
        "    if ( g_Reflector.IsTotBlocked(Ip, true) )\n"
        "    {\n"
        "        delete Frame;\n"
        "        return;\n"
        "    }\n\n",
        "DV frame TOT gate",
    )
    text = replace_once(
        text,
        "void CProtocol::OnDvLastFramePacketIn(CDvLastFramePacket *Frame, const CIp *Ip)\n{\n",
        "void CProtocol::OnDvLastFramePacketIn(CDvLastFramePacket *Frame, const CIp *Ip)\n"
        "{\n"
        "    // EOT releases the temporary TX lock; the client connection remains online.\n"
        "    if ( g_Reflector.IsTotBlocked(Ip, false) )\n"
        "    {\n"
        "        g_Reflector.ReleaseTotBlock(Ip);\n"
        "        delete Frame;\n"
        "        return;\n"
        "    }\n\n",
        "DV last-frame TOT release",
    )

    timeout_body = """void CProtocol::CheckStreamsTimeout(void)
{
    for ( int i = 0; i < (int)m_Streams.size(); i++ )
    {
        m_Streams[i]->Lock();

        const bool expired = m_Streams[i]->IsExpired();
        const bool maxDurationReached = m_Streams[i]->IsMaxDurationReached();
        const uint16 streamId = m_Streams[i]->GetStreamId();
        const CIp *ownerIp = m_Streams[i]->GetOwnerIp();

        // Register the endpoint before unlocking/closing. This prevents a
        // continuing PTT, including a late-entry/new-SID header, from
        // immediately opening another stream on the same client connection.
        if ( maxDurationReached && !expired && ownerIp != NULL )
        {
            g_Reflector.BlockTotEndpoint(streamId, ownerIp);
        }

        if ( expired || maxDurationReached )
        {
            m_Streams[i]->Unlock();

            if ( maxDurationReached && !expired )
            {
                std::cout << "TX time limit reached for stream " << streamId
                          << " after " << STREAM_MAX_DURATION
                          << " seconds" << std::endl;
            }

            g_Reflector.CloseStream(m_Streams[i]);
            m_Streams.erase(m_Streams.begin() + i);
            i--;
        }
        else
        {
            m_Streams[i]->Unlock();
        }
    }
}"""
    text = replace_function(
        text,
        "void CProtocol::CheckStreamsTimeout(void)",
        timeout_body,
        "CProtocol::CheckStreamsTimeout",
    )
    write(protocol_cpp, text)

    # CReflector: temporary block is keyed by the exact remote UDP endpoint,
    # not just stream ID. A changed SID cannot bypass a continuous-TX cutoff,
    # and another station behind the same NAT has a different translated port.
    text = original[reflector_h]
    text = replace_once(
        text,
        "#include <mutex>\n",
        "#include <mutex>\n#include <vector>\n",
        "creflector vector include",
    )
    text = replace_once(
        text,
        "bool CloseStream(CPacketStream *);",
        "bool CloseStream(CPacketStream *);\n"
        "    void BlockTotEndpoint(uint16 streamId, const CIp *ip);\n"
        "    bool IsTotBlocked(const CIp *ip, bool touch = false);\n"
        "    void ReleaseTotBlock(const CIp *ip);",
        "CReflector TOT public API",
    )
    text = replace_once(
        text,
        "protected:\n    // identity",
        "protected:\n"
        "    struct CTotBlock\n"
        "    {\n"
        "        uint16      m_StreamId;\n"
        "        CIp         m_Ip;\n"
        "        CTimePoint  m_LastActivity;\n"
        "\n"
        "        CTotBlock(uint16 streamId, const CIp &ip)\n"
        "            : m_StreamId(streamId), m_Ip(ip)\n"
        "        {\n"
        "            m_LastActivity.Now();\n"
        "        }\n"
        "    };\n"
        "\n"
        "    // identity",
        "CReflector TOT block structure",
    )
    text = replace_once(
        text,
        "m_Notifications;",
        "m_Notifications;\n"
        "    std::vector<CTotBlock> m_TotBlocks;\n"
        "    std::mutex             m_TotBlocksMutex;",
        "CReflector TOT block storage",
    )
    write(reflector_h, text)

    text = original[reflector_cpp]
    text = replace_once(
        text,
        "if ( !m_Clients.IsClient(client) || client->IsAMaster() )\\n    {\\n        return NULL;\\n    }",
        "if ( !m_Clients.IsClient(client) || client->IsAMaster() )\\n    {\\n        return NULL;\\n    }\\n"
        "    if ( IsTotBlocked(&(client->GetIp()), true) )\\n"
        "        return NULL;",
        "CReflector::OpenStream TOT gate",
    )
    text = replace_once(
        text,
        "if (pausedDmr(client, DvHeader->GetMyCallsign())) return false;",
        "if ( !m_Clients.IsClient(client) || client->IsAMaster() ||\\n"
        "     IsTotBlocked(&(client->GetIp()), true) ||\\n"
        "     pausedDmr(client, DvHeader->GetMyCallsign()) )\\n"
        "    return false;",
        "CReflector::TryLateEntry TOT gate",
    )
    text = replace_once(
        text,
        "if ( !m_Clients.IsClient(client) || client->IsAMaster() || pausedDmr(client, pending.GetHeader()->GetMyCallsign()) )",
        "if ( !m_Clients.IsClient(client) || client->IsAMaster() ||\\n"
        "         pausedDmr(client, pending.GetHeader()->GetMyCallsign()) ||\\n"
        "         IsTotBlocked(&(client->GetIp()), true) )",
        "CReflector::PromotePendingEntry TOT gate",
    )

    methods = """void CReflector::BlockTotEndpoint(uint16 streamId, const CIp *ip)
{
    if ( (streamId == 0) || (ip == NULL) )
        return;

    std::lock_guard<std::mutex> lock(m_TotBlocksMutex);

    for ( auto it = m_TotBlocks.begin(); it != m_TotBlocks.end(); )
    {
        if ( it->m_LastActivity.DurationSinceNow() > STREAM_TIMEOUT )
        {
            it = m_TotBlocks.erase(it);
            continue;
        }

        if ( it->m_Ip == *ip )
        {
            it->m_StreamId = streamId;
            it->m_LastActivity.Now();
            return;
        }
        ++it;
    }

    m_TotBlocks.push_back(CTotBlock(streamId, *ip));
    std::cout << "TX TOT block started for stream " << streamId
              << "; endpoint remains connected until EOT or "
              << STREAM_TIMEOUT << " seconds idle" << std::endl;
}

bool CReflector::IsTotBlocked(const CIp *ip, bool touch)
{
    if ( ip == NULL )
        return false;

    std::lock_guard<std::mutex> lock(m_TotBlocksMutex);

    for ( auto it = m_TotBlocks.begin(); it != m_TotBlocks.end(); )
    {
        if ( it->m_LastActivity.DurationSinceNow() > STREAM_TIMEOUT )
        {
            it = m_TotBlocks.erase(it);
            continue;
        }

        // CIp equality includes the remote UDP port. Two operators behind
        // the same public NAT are therefore not penalized as one endpoint.
        if ( it->m_Ip == *ip )
        {
            if ( touch )
                it->m_LastActivity.Now();
            return true;
        }
        ++it;
    }

    return false;
}

void CReflector::ReleaseTotBlock(const CIp *ip)
{
    if ( ip == NULL )
        return;

    std::lock_guard<std::mutex> lock(m_TotBlocksMutex);

    for ( auto it = m_TotBlocks.begin(); it != m_TotBlocks.end(); )
    {
        if ( it->m_Ip == *ip )
            it = m_TotBlocks.erase(it);
        else
            ++it;
    }
}

"""
    text = replace_once(
        text,
        "bool CReflector::CloseStream(CPacketStream *stream)",
        methods + "bool CReflector::CloseStream(CPacketStream *stream)",
        "CReflector TOT endpoint methods",
    )
    write(reflector_cpp, text)

    # Fail closed if any required behavior is absent after transformation.
    checks = {
        cp_h: ["STREAM_MAX_DURATION", "IsMaxDurationReached", "m_OpenTime"],
        cp_cpp: ["m_OpenTime.Now()"],
        protocol_cpp: ["IsTotBlocked(Ip, true)", "ReleaseTotBlock(Ip)", "TX time limit reached"],
        reflector_h: ["BlockTotEndpoint", "IsTotBlocked", "m_TotBlocksMutex"],
        reflector_cpp: ["BlockTotEndpoint", "IsTotBlocked", "ReleaseTotBlock", "PromotePendingEntry"],
    }
    for path, markers in checks.items():
        result = read(path)
        for marker in markers:
            if marker not in result:
                fail(f"post-apply verification failed for {path}: missing {marker!r}")

    print("TOT180 G3/NAT + XOMBE V13 applied successfully.")
    print("Behavior: close DV TX at 180 seconds; keep client connected;")
    print("block same UDP endpoint until EOT or 1.6 seconds without frames.")
    print("Changed files: cpacketstream.h, cpacketstream.cpp, cprotocol.cpp, creflector.h, creflector.cpp")


if __name__ == "__main__":
    main()
