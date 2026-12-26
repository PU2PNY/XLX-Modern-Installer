#include "main.h"
#include "creflector.h"
#include "cgatekeeper.h"
#include <cassert>
#include <chrono>
#include <thread>
#include <fstream>
#include <string>
#ifndef XLX_LOOP_TEST_STATE_DIR
#error "XLX_LOOP_TEST_STATE_DIR must point to an isolated temporary directory"
#endif
CReflector g_Reflector;
static uint16 nextTestSid=100;
static void tx(CGateKeeper &g,const CCallsign &cs,char module,int protocol,int ms=60,uint16 sid=0)
{
    if(!sid) sid=nextTestSid++;
    g.ReportRapidStreamOpen(module,cs,protocol,sid);
    std::this_thread::sleep_for(std::chrono::milliseconds(ms));
    g.ReportRapidStreamClose(module,cs,protocol,sid,std::chrono::steady_clock::now());
}
int main()
{
    CCallsign cs("PY1MBY");

    // Three TX do not block; the fourth consecutive short TX blocks only this key.
    CGateKeeper g;
    CIp testIp;
    assert(g.MayTransmit(cs,testIp,PROTOCOL_DMRMMDVM,'C'));
    tx(g,cs,'C',PROTOCOL_DMRMMDVM);
    tx(g,cs,'C',PROTOCOL_DMRMMDVM);
    tx(g,cs,'C',PROTOCOL_DMRMMDVM);
    assert(!g.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));
    tx(g,cs,'C',PROTOCOL_DMRMMDVM);
    assert(g.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));
    assert(!g.MayTransmit(cs,testIp,PROTOCOL_DMRMMDVM,'C'));
    std::ifstream beforeRetry(std::string(XLX_LOOP_TEST_STATE_DIR)+"/rapid-loop-active-detail");
    std::string expiryBefore; assert(std::getline(beforeRetry,expiryBefore)); beforeRetry.close();
    assert(!g.MayTransmit(cs,testIp,PROTOCOL_DMRMMDVM,'C')); // retries do not renew the block
    std::ifstream afterRetry(std::string(XLX_LOOP_TEST_STATE_DIR)+"/rapid-loop-active-detail");
    std::string expiryAfter; assert(std::getline(afterRetry,expiryAfter)); afterRetry.close();
    assert(expiryBefore==expiryAfter);
    CCallsign other("PY2ABC");
    assert(g.MayTransmit(other,testIp,PROTOCOL_DMRMMDVM,'C'));
    for(int i=0;i<4;++i) tx(g,cs,'C',PROTOCOL_XLX);
    assert(!g.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_XLX)); // interlinks are exempt
    assert(g.MayTransmit(cs,testIp,PROTOCOL_DMRMMDVM,'A'));
    assert(g.MayTransmit(cs,testIp,PROTOCOL_YSF,'C'));
    assert(!g.IsCallsignLoopBlocked(cs,NULL,'A',PROTOCOL_DMRMMDVM));
    assert(!g.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_YSF));

    // Gap >2 seconds resets the sequence.
    CGateKeeper gap;
    tx(gap,cs,'C',PROTOCOL_DMRMMDVM);
    tx(gap,cs,'C',PROTOCOL_DMRMMDVM);
    tx(gap,cs,'C',PROTOCOL_DMRMMDVM);
    std::this_thread::sleep_for(std::chrono::milliseconds(2100));
    tx(gap,cs,'C',PROTOCOL_DMRMMDVM);
    assert(!gap.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));

    // TX >10 seconds resets the sequence.
    CGateKeeper longTx;
    tx(longTx,cs,'C',PROTOCOL_DMRMMDVM);
    tx(longTx,cs,'C',PROTOCOL_DMRMMDVM);
    tx(longTx,cs,'C',PROTOCOL_DMRMMDVM);
    longTx.ReportRapidStreamOpen('C',cs,PROTOCOL_DMRMMDVM,900);
    std::this_thread::sleep_for(std::chrono::milliseconds(10100));
    longTx.ReportRapidStreamClose('C',cs,PROTOCOL_DMRMMDVM,900,std::chrono::steady_clock::now());
    assert(!longTx.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));

    // Repeated SID after close is a retry/late-entry, not another PTT.
    CGateKeeper sidGuard;
    tx(sidGuard,cs,'C',PROTOCOL_DMRMMDVM,60,501);
    tx(sidGuard,cs,'C',PROTOCOL_DMRMMDVM,60,502);
    tx(sidGuard,cs,'C',PROTOCOL_DMRMMDVM,60,502); // duplicate SID resets sequence
    tx(sidGuard,cs,'C',PROTOCOL_DMRMMDVM,60,503);
    tx(sidGuard,cs,'C',PROTOCOL_DMRMMDVM,60,504);
    tx(sidGuard,cs,'C',PROTOCOL_DMRMMDVM,60,505);
    assert(!sidGuard.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));
    tx(sidGuard,cs,'C',PROTOCOL_DMRMMDVM,60,506);
    assert(sidGuard.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));

    // Duplicate header for an already-open SID is counted once only.
    CGateKeeper duplicateHeader;
    duplicateHeader.ReportRapidStreamOpen('C',cs,PROTOCOL_DMRMMDVM,601);
    duplicateHeader.ReportRapidStreamOpen('C',cs,PROTOCOL_DMRMMDVM,601);
    duplicateHeader.ReportRapidStreamClose('C',cs,PROTOCOL_DMRMMDVM,601,std::chrono::steady_clock::now());
    tx(duplicateHeader,cs,'C',PROTOCOL_DMRMMDVM);
    tx(duplicateHeader,cs,'C',PROTOCOL_DMRMMDVM);
    assert(!duplicateHeader.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));
    tx(duplicateHeader,cs,'C',PROTOCOL_DMRMMDVM);
    assert(duplicateHeader.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));

    // Overlapping streams are ignored; they cannot become a false sequence.
    CGateKeeper overlap;
    CCallsign otherOverlap("PY2ABC");
    overlap.ReportRapidStreamOpen('C',cs,PROTOCOL_DMRMMDVM,701);
    overlap.ReportRapidStreamOpen('C',otherOverlap,PROTOCOL_DMRMMDVM,702);
    overlap.ReportRapidStreamClose('C',cs,PROTOCOL_DMRMMDVM,701,std::chrono::steady_clock::now());
    overlap.ReportRapidStreamClose('C',otherOverlap,PROTOCOL_DMRMMDVM,702,std::chrono::steady_clock::now());
    for(int i=0;i<4;++i) tx(overlap,cs,'C',PROTOCOL_DMRMMDVM);
    assert(overlap.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));

    // Orphan close/late-entry without an admitted open is not counted.
    CGateKeeper lateEntry;
    lateEntry.ReportRapidStreamClose('C',cs,PROTOCOL_DMRMMDVM,999,std::chrono::steady_clock::now());
    assert(!lateEntry.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));

    // Module E remains exempt.
    CGateKeeper echo;
    for(int i=0;i<6;i++) tx(echo,cs,'E',PROTOCOL_DMRMMDVM);
    assert(!echo.IsCallsignLoopBlocked(cs,NULL,'E',PROTOCOL_DMRMMDVM));

    // Status snapshot and exact manual release, with no daemon restart.
    std::ifstream active(std::string(XLX_LOOP_TEST_STATE_DIR)+"/rapid-loop-active-detail");
    std::ifstream rapidPublic(std::string(XLX_LOOP_TEST_STATE_DIR)+"/rapid-loop-active");
    std::ifstream legacyPublic(std::string(XLX_LOOP_TEST_STATE_DIR)+"/loop-active");
    std::string line;
    assert(rapidPublic.good());
    assert(!legacyPublic.good()); // never overwrite the legacy detector/DMR pause state
    assert(std::getline(active,line));
    assert(line.find("PY1MBY C 6 ")==0);
    active.close();
    {
        std::ofstream request(std::string(XLX_LOOP_TEST_STATE_DIR)+"/loop-unblock",std::ios::app);
        request << "PY1MBY C " << PROTOCOL_DMRMMDVM << "\n";
    }
    assert(!g.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));
    std::ifstream after(std::string(XLX_LOOP_TEST_STATE_DIR)+"/rapid-loop-active-detail");
    assert(!std::getline(after,line));

    std::cout << "COMBINED_ANTI_LOOP_CPP_TESTS_PASS" << std::endl;
    return 0;
}
