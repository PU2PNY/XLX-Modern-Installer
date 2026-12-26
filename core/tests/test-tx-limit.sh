#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$#" -lt 1 || ! -d "$1/src" ]]; then
  echo "Uso: $0 /caminho/para/checkout/xlxd-ja-patcheado" >&2
  exit 2
fi

SRC="$1"
ROOT="$(cd -- "$SRC" && pwd)"
BUILD="$ROOT/src"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

[[ -x "$BUILD/xlxd" ]] || {
  echo "ERRO: compile primeiro o XLXD candidato" >&2
  exit 3
}

cat > "$TMP/tot180_unit.cpp" <<'CPP'
#include "main.h"
#define protected public
#include "creflector.h"
#include "cgatekeeper.h"
#include "cpacketstream.h"
#include "cdcsprotocol.h"
#include "cysfprotocol.h"
#include "cdmrmmdvmprotocol.h"
#include "cdcsclient.h"
#include "cysfclient.h"
#include "cdmrmmdvmclient.h"
#undef protected
#include <cassert>
#include <atomic>
#include <thread>
#include <functional>
#include <cstring>
#include <chrono>
#include <iostream>
#include "cdmriddirhttp.h"

static CDvHeaderPacket header(const char* user, unsigned id, unsigned sid)
{
    CCallsign my(user, id), ur("CQCQCQ"), rpt1("PU2TST", 7246000), rpt2("XLX026");
    rpt1.SetModule('B');
    rpt2.SetModule('C');
    return CDvHeaderPacket(my, ur, rpt1, rpt2, sid, 0);
}

static void drain(CPacketStream* stream)
{
    stream->Lock();
    while (!stream->empty())
    {
        delete stream->front();
        stream->pop();
    }
    stream->Unlock();
}

static void eot(CProtocol &protocol, CPacketStream *stream, const CIp &ip)
{
    std::atomic<bool> done(false);
    std::thread router([&] {
        while (!done)
        {
            drain(stream);
            std::this_thread::yield();
        }
    });

    struct dstar_dvframe frame = {};
    protocol.OnDvLastFramePacketIn(
        new CDvLastFramePacket(&frame, stream->GetStreamId(), 0x40), &ip);

    done = true;
    router.join();
    assert(!stream->IsOpen());
    protocol.m_Streams.clear();
}

static void check_timeout(CProtocol &protocol, CPacketStream *stream)
{
    std::atomic<bool> done(false);
    std::thread router([&] {
        while (!done)
        {
            drain(stream);
            std::this_thread::yield();
        }
    });

    protocol.CheckStreamsTimeout();

    done = true;
    router.join();
}

int main()
{
    g_Reflector.SetCallsign(CCallsign("XLX026"));

    const char *ids =
        "7246001;PU2AAA\n"
        "7246002;PY2BBB\n"
        "7246003;PY2CCC\n"
        "7246000;PU2TST\n";

    CBuffer db;
    db.Set((const uint8*)ids, strlen(ids) + 1);
    assert(g_DmridDir.RefreshContent(db));

    CDcsProtocol dcs;
    CYsfProtocol ysf;
    CDmrmmdvmProtocol dmr;
    dcs.m_ReflectorCallsign = ysf.m_ReflectorCallsign =
        dmr.m_ReflectorCallsign = CCallsign("XLX026");

    CIp ip("127.0.0.1");
    ip.SetPort(htons(15000));
    CIp otherIp("127.0.0.1");
    otherIp.SetPort(htons(15001));

    auto run = [&](int proto, CProtocol &base,
                   std::function<CDvHeaderPacket*(CDvHeaderPacket&)> decode,
                   std::function<bool(CDvHeaderPacket*)> admit)
    {
        const int module = g_Reflector.GetModuleIndex('C');
        CClient *client = nullptr;

        if (proto == PROTOCOL_DCS)
            client = new CDcsClient(CCallsign("PU2TST"), ip, 'C');
        if (proto == PROTOCOL_YSF)
            client = new CYsfClient(CCallsign("PU2TST"), ip, 'C');
        if (proto == PROTOCOL_DMRMMDVM)
            client = new CDmrmmdvmClient(CCallsign("PU2TST", 7246000), ip, 'C');

        assert(client != nullptr);
        g_Reflector.GetClients()->AddClient(client);
        g_Reflector.ReleaseClients();

        auto open = [&](unsigned sid) -> bool
        {
            auto raw = header("PU2AAA", 7246001, sid);
            CDvHeaderPacket *parsed = decode(raw);
            assert(parsed != nullptr);
            return admit(parsed);
        };

        // First prove that the endpoint can open and close a normal stream.
        assert(open(101));
        assert(client->IsAMaster());
        eot(base, &g_Reflector.m_Streams[module], ip);
        assert(client->IsAlive());

        // 179 seconds is still allowed.
        assert(open(102));
        CPacketStream *stream = &g_Reflector.m_Streams[module];
        drain(stream);
        stream->Lock();
        stream->m_OpenTime.m_TimePoint =
            std::chrono::steady_clock::now() - std::chrono::seconds(179);
        g_GateKeeper.m_RapidStreamHistory[module].m_OpenTime =
            std::chrono::steady_clock::now() - std::chrono::seconds(179);
        stream->m_LastPacketTime.Now();
        stream->Unlock();

        check_timeout(base, stream);
        assert(stream->IsOpen());
        assert(client->IsAMaster());

        // 181 seconds closes the stream even though packets are still recent.
        stream->Lock();
        stream->m_OpenTime.m_TimePoint =
            std::chrono::steady_clock::now() - std::chrono::seconds(181);
        g_GateKeeper.m_RapidStreamHistory[module].m_OpenTime =
            std::chrono::steady_clock::now() - std::chrono::seconds(181);
        stream->m_LastPacketTime.Now();
        stream->Unlock();

        check_timeout(base, stream);
        assert(!stream->IsOpen());
        assert(!client->IsAMaster());
        assert(client->IsAlive());
        assert(g_Reflector.IsTotBlocked(&ip, false));
        assert(!g_Reflector.IsTotBlocked(&otherIp, false));

        // A different stream ID from the same UDP endpoint cannot bypass TOT.
        assert(!open(103));
        assert(!client->IsAMaster());

        // Frames remain blocked until EOT; EOT releases the endpoint lock.
        struct dstar_dvframe frame = {};
        base.OnDvFramePacketIn(new CDvFramePacket(&frame, 103, 0), &ip);
        assert(g_Reflector.IsTotBlocked(&ip, false));
        base.OnDvLastFramePacketIn(new CDvLastFramePacket(&frame, 103, 0x40), &ip);
        assert(!g_Reflector.IsTotBlocked(&ip, false));

        // The same connected client can transmit again after releasing PTT.
        assert(open(104));
        eot(base, &g_Reflector.m_Streams[module], ip);
        assert(client->IsAlive());

        // If EOT is lost, 1.6 seconds without frames releases the temporary lock.
        assert(open(105));
        stream = &g_Reflector.m_Streams[module];
        drain(stream);
        stream->Lock();
        stream->m_OpenTime.m_TimePoint =
            std::chrono::steady_clock::now() - std::chrono::seconds(181);
        g_GateKeeper.m_RapidStreamHistory[module].m_OpenTime =
            std::chrono::steady_clock::now() - std::chrono::seconds(181);
        stream->m_LastPacketTime.Now();
        stream->Unlock();
        check_timeout(base, stream);
        assert(!stream->IsOpen());
        assert(g_Reflector.IsTotBlocked(&ip, false));
        assert(!g_Reflector.m_TotBlocks.empty());
        g_Reflector.m_TotBlocks[0].m_LastActivity.m_TimePoint =
            std::chrono::steady_clock::now() - std::chrono::seconds(2);
        assert(!g_Reflector.IsTotBlocked(&ip, false));

        assert(open(106));
        eot(base, &g_Reflector.m_Streams[module], ip);

        // Ordinary 1.6-second inactivity timeout still works and is not TOT.
        assert(open(107));
        stream = &g_Reflector.m_Streams[module];
        stream->Lock();
        stream->m_OpenTime.Now();
        g_GateKeeper.m_RapidStreamHistory[module].m_OpenTime =
            std::chrono::steady_clock::now();
        stream->m_LastPacketTime.m_TimePoint =
            std::chrono::steady_clock::now() - std::chrono::seconds(3);
        stream->Unlock();
        check_timeout(base, stream);
        assert(!stream->IsOpen());
        assert(!g_Reflector.IsTotBlocked(&ip, false));
        assert(client->IsAlive());

        g_Reflector.GetClients()->RemoveClient(client);
        g_Reflector.ReleaseClients();

        std::cout << "TOT180 protocol PASS protocol=" << proto << std::endl;
    };

    run(PROTOCOL_DCS, dcs, [&](CDvHeaderPacket &h)
    {
        struct dstar_dvframe frame = {};
        CDvFramePacket packet(&frame, h.GetStreamId(), 0);
        CBuffer encoded;
        dcs.EncodeDvPacket(h, packet, 0, &encoded);

        CDvHeaderPacket *out = nullptr;
        CDvFramePacket *decodedFrame = nullptr;
        assert(dcs.IsValidDvPacket(encoded, &out, &decodedFrame));
        delete decodedFrame;

        CBuffer last;
        dcs.EncodeDvLastPacket(h, packet, 1, &last);
        CDvHeaderPacket *lastHeader = nullptr;
        assert(dcs.IsValidDvPacket(last, &lastHeader, &decodedFrame));
        assert(decodedFrame->IsLastPacket());
        delete decodedFrame;
        delete lastHeader;
        return out;
    }, [&](CDvHeaderPacket *h) {
        return dcs.OnDvHeaderPacketIn(h, ip);
    });

    run(PROTOCOL_YSF, ysf, [&](CDvHeaderPacket &h)
    {
        CBuffer encoded;
        assert(ysf.EncodeDvHeaderPacket(h, &encoded));
        CYSFFICH fich;
        assert(ysf.IsValidDvPacket(encoded, &fich));

        CDvHeaderPacket *out = nullptr;
        CDvFramePacket *frames[5] = {};
        assert(ysf.IsValidDvHeaderPacket(ip, fich, encoded, &out, frames));
        delete frames[0];
        delete frames[1];

        CBuffer last;
        assert(ysf.EncodeDvLastPacket(h, &last));
        assert(ysf.IsValidDvPacket(last, &fich));
        assert(ysf.IsValidDvLastFramePacket(ip, fich, last, frames));
        delete frames[0];
        delete frames[1];
        return out;
    }, [&](CDvHeaderPacket *h) {
        return ysf.OnDvHeaderPacketIn(h, ip);
    });

    run(PROTOCOL_DMRMMDVM, dmr, [&](CDvHeaderPacket &h)
    {
        CBuffer encoded;
        assert(dmr.EncodeDvHeaderPacket(h, 0, &encoded));

        CDvHeaderPacket *out = nullptr;
        uint8 cmd = 0, call = 0;
        assert(dmr.IsValidDvHeaderPacket(encoded, &out, &cmd, &call));
        assert(call == DMR_GROUP_CALL);

        CBuffer last;
        dmr.EncodeDvLastPacket(h, 1, &last);
        CDvLastFramePacket *lastFrame = nullptr;
        assert(dmr.IsValidDvLastFramePacket(last, &lastFrame));
        delete lastFrame;
        return out;
    }, [&](CDvHeaderPacket *h) {
        return dmr.OnDvHeaderPacketIn(h, ip, 0, DMR_GROUP_CALL);
    });

    std::cout << "tot180_protocol_synthetic_env=PASS" << std::endl;
}
CPP

g++ -c -std=c++11 -pthread -iquote "$BUILD" -Dmain=xlxd_original_main \
  "$BUILD/main.cpp" -o "$TMP/main-test.o"
mkdir -p "$TMP/rapid-loop"
g++ -c -std=c++11 -pthread -iquote "$BUILD" -D"XLX_LOOP_STATE_DIR=\"$TMP/rapid-loop\"" "$BUILD/cgatekeeper.cpp" -o "$TMP/cgatekeeper-test.o"
g++ -c -std=c++11 -pthread -iquote "$BUILD" \
  "$TMP/tot180_unit.cpp" -o "$TMP/tot180_unit.o"

find "$BUILD" -maxdepth 1 -type f -name '*.o' ! -name 'main.o' -print \
  | grep -v '/cgatekeeper.o$' | sort > "$TMP/objects.list"
object_count="$(wc -l < "$TMP/objects.list")"

if [[ "$object_count" -le 10 ]]; then
  echo "ERRO: objetos do build XLXD não encontrados" >&2
  exit 4
fi

g++ -std=c++11 -pthread "$TMP/tot180_unit.o" "$TMP/main-test.o" "$TMP/cgatekeeper-test.o" \
  $(cat "$TMP/objects.list") -o "$TMP/tot180_unit"

"$TMP/tot180_unit"
