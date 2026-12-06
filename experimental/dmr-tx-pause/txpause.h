#pragma once
#include <algorithm>
#include <array>
#include <chrono>
#include <cstdlib>
#include <cstring>
#include <map>
#include <string>

namespace txpause {
using Clock = std::chrono::steady_clock;
using Time = Clock::time_point;
using Seconds = std::chrono::seconds;

inline bool enabled() {
    static const bool value = std::getenv("XLX_DMR_TX_PAUSE") &&
        std::strcmp(std::getenv("XLX_DMR_TX_PAUSE"), "1") == 0;
    return value;
}

// One instance per authenticated client. All accesses hold the XLXD clients lock.
struct Session {
    explicit Session(Time login = Clock::now()) : login(login) {}
    Time login, opened;
    std::array<unsigned, 3> ids{};
    unsigned count = 0, pending = 0;

    void begin(unsigned sid, Time now) {
        pending = count < ids.size() && now - login <= Seconds(15) ? sid : 0;
        opened = now;
    }

    bool finish(unsigned sid, Time now) {
        const bool eligible = pending && sid == pending && now - opened <= Seconds(2);
        pending = 0;
        if (!eligible || std::find(ids.begin(), ids.end(), sid) != ids.end())
            return false;
        ids[count++] = sid;
        return count == ids.size();
    }
};

struct Record { bool paused; Time until; };
class Stations {
public:
    bool blocked(const std::string &call, Time now) const {
        auto i = records.find(call);
        return i != records.end() && i->second.paused && now < i->second.until;
    }
    bool episode(const std::string &call, Time now) {
        for (auto i = records.begin(); i != records.end();) {
            if (now > i->second.until || (i->second.paused && now == i->second.until))
                i = records.erase(i);
            else ++i;
        }
        auto i = records.find(call);
        if (i == records.end()) {
            if (records.size() < 1024) records.emplace(call, Record{false, now + Seconds(300)});
            return false;
        }
        if (i->second.paused) return false;
        i->second = {true, now + Seconds(300)};
        return true;
    }
    std::map<std::string, Record> records;
};
}
