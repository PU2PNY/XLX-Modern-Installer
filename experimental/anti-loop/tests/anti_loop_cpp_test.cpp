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
static void tx(CGateKeeper &g, const CCallsign &cs, char module, int proto, int ms=60)
{
    g.ReportStreamOpen(module, cs, proto);
    std::this_thread::sleep_for(std::chrono::milliseconds(ms));
    const auto eot = std::chrono::steady_clock::now();
    g.ReportStreamClose(module, cs, 10, false, proto, eot);
}
int main()
{
    CCallsign cs("PY1MBY");

    // Three short TX are not enough; the fourth consecutive short TX blocks.
    CGateKeeper g;
    tx(g,cs,'C',PROTOCOL_DMRMMDVM);
    tx(g,cs,'C',PROTOCOL_DMRMMDVM);
    tx(g,cs,'C',PROTOCOL_DMRMMDVM);
    assert(!g.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));
    tx(g,cs,'C',PROTOCOL_DMRMMDVM);
    assert(g.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));
    assert(!g.IsCallsignLoopBlocked(cs,NULL,'A',PROTOCOL_DMRMMDVM));
    assert(!g.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_YSF));

    // A gap above two seconds resets the consecutive sequence.
    CGateKeeper gap;
    tx(gap,cs,'C',PROTOCOL_DMRMMDVM);
    tx(gap,cs,'C',PROTOCOL_DMRMMDVM);
    tx(gap,cs,'C',PROTOCOL_DMRMMDVM);
    std::this_thread::sleep_for(std::chrono::milliseconds(2100));
    tx(gap,cs,'C',PROTOCOL_DMRMMDVM);
    assert(!gap.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));

    // A TX longer than ten seconds resets the sequence, even if it follows three short TX.
    CGateKeeper longTx;
    tx(longTx,cs,'C',PROTOCOL_DMRMMDVM);
    tx(longTx,cs,'C',PROTOCOL_DMRMMDVM);
    tx(longTx,cs,'C',PROTOCOL_DMRMMDVM);
    longTx.ReportStreamOpen('C',cs,PROTOCOL_DMRMMDVM);
    std::this_thread::sleep_for(std::chrono::milliseconds(10100));
    longTx.ReportStreamClose('C',cs,500,false,PROTOCOL_DMRMMDVM,
                             std::chrono::steady_clock::now());
    assert(!longTx.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));

    // Echo/test module E is exempt.
    CGateKeeper echo;
    for(int i=0;i<6;i++) {
        echo.ReportStreamOpen('E',cs,PROTOCOL_DMRMMDVM);
        echo.ReportStreamClose('E',cs,10,false,PROTOCOL_DMRMMDVM,
                               std::chrono::steady_clock::now());
    }
    assert(!echo.IsCallsignLoopBlocked(cs,NULL,'E',PROTOCOL_DMRMMDVM));

    // The block is visible to the panel, and manual release is consumed on the next header check.
    std::ifstream active(std::string(XLX_LOOP_TEST_STATE_DIR)+"/loop-active-detail");
    std::string activeLine;
    assert(std::getline(active,activeLine));
    assert(activeLine.find("PY1MBY C 6 ")==0);
    active.close();
    {
        std::ofstream request(std::string(XLX_LOOP_TEST_STATE_DIR)+"/loop-unblock",std::ios::app);
        request << "PY1MBY C " << PROTOCOL_DMRMMDVM << "\n";
    }
    assert(!g.IsCallsignLoopBlocked(cs,NULL,'C',PROTOCOL_DMRMMDVM));
    std::ifstream after(std::string(XLX_LOOP_TEST_STATE_DIR)+"/loop-active-detail");
    assert(!std::getline(after,activeLine));

    std::cout << "ANTI_LOOP_CPP_TESTS_PASS" << std::endl;
    return 0;
}
