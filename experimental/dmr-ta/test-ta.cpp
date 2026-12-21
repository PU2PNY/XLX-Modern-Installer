#include "main.h"
#include <fstream>
#include <cassert>
#include <cstdlib>
#include <cstring>
#define protected public
#include "creflector.h"
#include "cdmrmmdvmprotocol.h"
#undef protected
#include "cdmriddirhttp.h"
int main(int argc,char**argv) {
 assert(argc==5);
 const char *call=argv[1]; char mod=argv[2][0]; const bool on=argv[3][0]=='1';
 if(on)setenv("XLX_DMR_TA_TX","1",1);else unsetenv("XLX_DMR_TA_TX");
 CBuffer db; std::string entries=std::string("7246001;")+call+"\n7246002;PU2TST\n";
 db.Set((const uint8*)entries.c_str(),entries.size()+1); assert(g_DmridDir.RefreshContent(db));
 g_Reflector.SetCallsign(CCallsign("XLX999"));
 CCallsign my(call),ur("CQCQCQ"),rpt1("PU2TST"),rpt2("XLX999");rpt2.SetModule(mod);
 assert(my.GetDmrid()==7246001);
 CDvHeaderPacket hdr(my,ur,rpt1,rpt2,1234,0); hdr.SetModuleId(mod);
 CDmrmmdvmProtocol d;
 auto &cache=d.m_StreamsCache[g_Reflector.GetModuleIndex(mod)];
 d.EncodeEmbeddedLC(cache.m_embeddedLC,my.GetDmrid());
#ifdef CANDIDATE
 d.PrepareTalkerAlias(cache,my,mod);
#endif
 std::ofstream f(argv[4],std::ios::binary);
 CBuffer header,last; assert(d.EncodeDvHeaderPacket(hdr,0,&header)); f.write((const char*)header.data(),header.size());
 uint8 ambe[9]={0x10,0x32,0x54,0x76,0x98,0xba,0xdc,0xfe,0x21},sync[7]={};
 // 55 superframes force 8-bit seq wrap, alternating LC must not drift.
 for(unsigned i=0;i<330;i++) {
  CDvFramePacket a(ambe,sync,1234,i%6,1),b(ambe,sync,1234,i%6,2),c(ambe,sync,1234,i%6,3);
  CBuffer frame; d.EncodeDvPacket(hdr,a,b,c,(i+1)&255,&frame);
  assert(frame.size()==55); f.write((const char*)frame.data(),55);
 }
 d.EncodeDvLastPacket(hdr,331&255,&last); f.write((const char*)last.data(),last.size());
#ifdef CANDIDATE
 // A new stream or module must clear prior alias state.
 d.PrepareTalkerAlias(cache,my,'B');assert(cache.m_aliasCount==0);
 unsetenv("XLX_DMR_TA_TX");d.PrepareTalkerAlias(cache,my,'C');assert(cache.m_aliasCount==0);
#endif
 assert(f.good());
}
