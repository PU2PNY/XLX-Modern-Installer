#include "main.h"
#include "ctranscoder.h"
#include "creflector.h"
#include <cassert>
#include <cstring>
#include <iostream>

class TestTranscoder : public CTranscoder {
public:
    void encode(CBuffer *b, uint8 in, uint8 out1, uint8 out2, uint8 out3) {
        EncodeOpenstreamPacket(b, in, out1, out2, out3);
    }
};

int main() {
    g_Reflector.SetCallsign(CCallsign("XLX026"));
    TestTranscoder transcoder;

    CBuffer legacy;
    transcoder.encode(&legacy, CODEC_AMBEPLUS, CODEC_AMBE2PLUS, CODEC_NONE, CODEC_NONE);
    assert(legacy.size() == 17);
    assert(std::memcmp(legacy.data(), "AMBEDOS", 7) == 0);
    assert(legacy.data()[15] == CODEC_AMBEPLUS);
    assert(legacy.data()[16] == CODEC_AMBE2PLUS);

    CBuffer multi;
    transcoder.encode(&multi, CODEC_AMBEPLUS, CODEC_AMBE2PLUS, CODEC_CODEC2, CODEC_IMBE);
    assert(multi.size() == 19);
    assert(std::memcmp(multi.data(), "AMBEDOS", 7) == 0);

    std::cout << "AMBEDOS legacy 17-byte handshake PASS; multi-codec 19-byte format remains conditional PASS" << std::endl;
}
