#include <cassert>
#include <iostream>
#include "cjitterreplayguard.h"

int main()
{
    CJitterReplayGuard noReplay;
    assert(!noReplay.ShouldApplyOverrun());
    noReplay.OnRelease();
    assert(noReplay.ShouldApplyOverrun());

    CJitterReplayGuard replay25;
    replay25.BeginInitialReplay(25);
    assert(!replay25.ShouldApplyOverrun());
    for (unsigned int i = 0; i < 24; ++i) {
        replay25.OnRelease();
        assert(!replay25.ShouldApplyOverrun());
    }
    assert(replay25.GetInitialReplayRemaining() == 1);
    replay25.OnRelease();
    assert(replay25.GetInitialReplayRemaining() == 0);
    assert(replay25.ShouldApplyOverrun());

    CJitterReplayGuard replay100;
    replay100.BeginInitialReplay(100);
    for (unsigned int i = 0; i < 99; ++i) {
        replay100.OnRelease();
        assert(!replay100.ShouldApplyOverrun());
    }
    replay100.OnRelease();
    assert(replay100.ShouldApplyOverrun());

    std::cout << "JITTER_REPLAY_GUARD_PASS" << std::endl;
    return 0;
}
