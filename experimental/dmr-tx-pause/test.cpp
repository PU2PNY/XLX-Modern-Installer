#include "txpause.h"
#include <cassert>
using namespace txpause;
int main() {
    const Time start = Clock::now();
    Session s(start);
    auto end = [&](unsigned sid, int begin, int duration) {
        s.begin(sid, start + Seconds(begin));
        return s.finish(sid, start + Seconds(begin + duration));
    };
    assert(!end(1,0,1));
    assert(!end(1,2,1)); // duplicate SID
    assert(!end(2,4,3)); // long stream
    assert(!end(3,8,2));
    assert(end(4,15,1));
    assert(!end(5,17,1)); // at most one episode per login
    Session stale(start);
    stale.begin(1,start+Seconds(16));
    assert(!stale.finish(1,start+Seconds(17)));
    Stations calls;
    assert(!calls.episode("N0LAB",start));
    assert(!calls.blocked("N0LAB",start));
    auto second=start+Seconds(300);
    assert(calls.episode("N0LAB",second));
    assert(calls.blocked("N0LAB",second+Seconds(299)));
    assert(!calls.blocked("N0XYZ",second));
    assert(!calls.episode("N0LAB",second+Seconds(299))); // never extend deadline
    assert(!calls.blocked("N0LAB",second+Seconds(300)));
    assert(!calls.episode("N0LAB",second+Seconds(300)));
    assert(!calls.episode("N0LAB",second+Seconds(601)));
}
