#include "main.h"
#define protected public
#include "creflector.h"
#include "cysfprotocol.h"
#include "cysfclient.h"
#include "cdmrmmdvmprotocol.h"
#include "cdcsprotocol.h"
#undef protected
#include <cassert>
#include <thread>
#include <memory>
#include <fstream>
#include <cstring>
#include "cdmriddirhttp.h"
#include "cysfpayload.h"
#include "ccrc.h"

struct Receiver {
 int fd; CIp ip;
 Receiver() : ip("127.0.0.1") {
  fd=socket(AF_INET,SOCK_DGRAM,0); assert(fd>=0);
  sockaddr_in a={};a.sin_family=AF_INET;a.sin_addr.s_addr=htonl(INADDR_LOOPBACK);
  assert(bind(fd,(sockaddr*)&a,sizeof(a))==0);socklen_t n=sizeof(a);
  assert(getsockname(fd,(sockaddr*)&a,&n)==0);ip.SetPort(a.sin_port);
  timeval timeout={0,200000};setsockopt(fd,SOL_SOCKET,SO_RCVTIMEO,&timeout,sizeof(timeout));
 }
 ~Receiver(){close(fd);}
 void expect(const CBuffer &b){uint8 data[200];auto n=recv(fd,data,sizeof(data),0);assert(n==(int)b.size());assert(memcmp(data,b.data(),n)==0);}
 void silent(){uint8 b[200];assert(recv(fd,b,sizeof(b),0)<0);}
};
static void key(const char *v){std::ofstream f("/etc/xlx-modern/ysf-vd1.conf");f<<v<<"\n";f.close();assert(f.good());}
class TestPeer : public CYsfClient { public: TestPeer(const CIp &ip):CYsfClient(CCallsign("PU2PRR"),ip,'C'){} bool IsPeer(void) const {return true;} };
static CBuffer vw(CYsfProtocol &ysf,const CDvHeaderPacket &h,uint8 fi) {
 CBuffer b;assert(ysf.EncodeDvHeaderPacket(h,&b));CYSFFICH f;
 assert(f.decode(b.data()+40));f.setDT(YSF_DT_VD_MODE1);f.setFI(fi);if(fi==YSF_FI_HEADER) f.setSQ(12);
 f.encode(b.data()+40);return b;
}
static void deliver(CYsfProtocol &ysf){
 for(int k=0;k<500;++k){
  ysf.m_Queue.Lock();bool ready=!ysf.m_Queue.empty();ysf.m_Queue.Unlock();
  if(ready){ysf.HandleQueue();return;}std::this_thread::sleep_for(std::chrono::milliseconds(2));
 } assert(false);
}
int main(){
 key("0");
 unsetenv("XLX_TX_TURN_GUARD");
 CBuffer db; const char *ids="7246001;PU2AAA\n7246000;PU2TST\n7246002;PU2RXA\n7246003;PU2RXB\n7246004;PU2PRR\n"; db.Set((const uint8*)ids,strlen(ids)+1);assert(g_DmridDir.RefreshContent(db));
 g_Reflector.SetCallsign(CCallsign("XLX999"));g_Reflector.SetListenIp(CIp("127.0.0.1"));
 for(auto &p:g_Reflector.m_Protocols.m_Protocols)p=new CProtocol;
 auto *ysf=new CYsfProtocol;delete g_Reflector.m_Protocols.m_Protocols[6];g_Reflector.m_Protocols.m_Protocols[6]=ysf;
 assert(ysf->AcceptsYsfVw());assert(!CDcsProtocol().AcceptsYsfVw());assert(!CDmrmmdvmProtocol().AcceptsYsfVw());
 ysf->m_ReflectorCallsign=CCallsign("YSF999");assert(ysf->m_Socket.Open(0));
 Receiver tx,rx,other,peer;
 auto add=[&](const char *call,Receiver &r,char module){auto*c=new CYsfClient(CCallsign(call),r.ip,module);g_Reflector.GetClients()->AddClient(c);g_Reflector.ReleaseClients();return c;};
 auto *sender=add("PU2TST",tx,'B');add("PU2RXA",rx,'C');add("PU2RXB",other,'B');
 g_Reflector.GetClients()->AddClient(new TestPeer(peer.ip));g_Reflector.ReleaseClients();
 CCallsign my("PU2AAA"),ur("CQCQCQ"),rpt1("PU2TST"),rpt2("XLX999");rpt1.SetModule('B');rpt2.SetModule('C');
 CDvHeaderPacket base(my,ur,rpt1,rpt2,ysf->IpToStreamId(tx.ip),0);
 CBuffer header=vw(*ysf,base,YSF_FI_HEADER);CYSFFICH fich;
 assert(!ysf->IsValidDvPacket(header,&fich));key("junk");assert(!ysf->IsValidDvPacket(header,&fich));key("1");assert(ysf->IsValidDvPacket(header,&fich));
 CBuffer bad(header);bad.resize(154);assert(!ysf->IsValidDvPacket(bad,&fich));
 CDvHeaderPacket *parsed=nullptr;CDvFramePacket *frames[5]={};
 assert(ysf->IsValidDvHeaderPacket(tx.ip,fich,header,&parsed,frames));delete frames[0];delete frames[1];
 parsed->SetRpt2Module('C'); parsed->SetYsfVwWire(header.data(),tx.ip);
 auto clone=std::unique_ptr<CPacket>(parsed->Duplicate());assert(clone->IsYsfVw());assert(clone->GetYsfVwWire()==parsed->GetYsfVwWire());
 g_Reflector.m_bStopThreads=false;auto *stream=&g_Reflector.m_Streams[g_Reflector.GetModuleIndex('C')];
 std::thread router([&]{CReflector::RouterThread(&g_Reflector,stream);});
 delete parsed; sockaddr_in dst={}; socklen_t dstlen=sizeof(dst); assert(getsockname(ysf->m_Socket.GetSocket(), (sockaddr*)&dst,&dstlen)==0); auto inject=[&](const CBuffer &b){assert(sendto(tx.fd,b.data(),b.size(),0,(sockaddr*)&dst,sizeof(dst))==(ssize_t)b.size()); ysf->RxTask();}; inject(header);assert(sender->GetReflectorModule()=='C');assert(stream->IsYsfVw());assert(stream->m_CodecStream==nullptr);
 deliver(*ysf);rx.expect(header);tx.silent();other.silent();peer.silent();
 key("0");assert(!ysf->IsValidDvPacket(header,&fich));
 CBuffer dn;assert(ysf->EncodeDvHeaderPacket(base,&dn));assert(ysf->IsValidDvPacket(dn,&fich));
 for(int i=0;i<g_Reflector.m_Protocols.Size();++i)if(i!=6){auto*q=g_Reflector.m_Protocols.GetProtocol(i)->GetQueue();assert(q->empty());g_Reflector.m_Protocols.GetProtocol(i)->ReleaseQueue();}
 // A DN EOT must not tear down the VW stream.
 CBuffer dnlast;assert(ysf->EncodeDvLastPacket(base,&dnlast)); assert(fich.decode(dnlast.data()+40)); assert(!ysf->IsValidDvLastFramePacket(tx.ip,fich,dnlast,frames)); assert(stream->IsOpen());

 CBuffer mismatch=vw(*ysf,base,YSF_FI_TERMINATOR);
 assert(fich.decode(mismatch.data()+40));fich.setDT(YSF_DT_VOICE_FR_MODE);fich.encode(mismatch.data()+40);
 inject(mismatch);rx.silent();assert(stream->IsOpen());
 CBuffer voice=vw(*ysf,base,YSF_FI_COMMUNICATIONS);assert(fich.decode(voice.data()+40));
 inject(voice);deliver(*ysf);rx.expect(voice);tx.silent();other.silent();peer.silent();
 CBuffer last=vw(*ysf,base,YSF_FI_TERMINATOR);assert(fich.decode(last.data()+40));inject(last);deliver(*ysf);rx.expect(last);assert(!stream->IsOpen());tx.silent();
 ysf->m_Streams.clear();
 key("1");auto *totHeader=new CDvHeaderPacket(base);totHeader->SetStreamId(ysf->AllocateNewStreamIdForSource(tx.ip));totHeader->SetYsfVwWire(header.data(),tx.ip);
 assert(ysf->OnDvHeaderPacketIn(totHeader,tx.ip));deliver(*ysf);rx.expect(header);
 stream->m_OpenTime.m_TimePoint=std::chrono::steady_clock::now()-std::chrono::seconds(181);stream->m_LastPacketTime.Now();
 ysf->CheckStreamsTimeout();assert(!stream->IsOpen());assert(g_Reflector.IsTotBlocked(&tx.ip,false));
 assert(fich.decode(last.data()+40));ysf->OnVwPacketIn(last,tx.ip,fich);assert(!g_Reflector.IsTotBlocked(&tx.ip,false));
 CBuffer status;status.Set((const uint8*)"YSFS",4);inject(status);uint8 response[256];auto n=recv(tx.fd,response,sizeof(response),0);assert(n>4 && memcmp(response,"YSFS",4)==0); CBuffer poll;ysf->EncodePollPacket(&poll,CCallsign("PU2TST"));inject(poll); n=recv(tx.fd,response,sizeof(response),0);assert(n==14 && memcmp(response,"YSFP",4)==0); std::cout<<"DG-ID, status, keepalive PASS"<<std::endl; 
auto wires=[&](uint8 code,const char *sub,const char *arg,int expected){
 CBuffer b;assert(ysf->EncodeDvHeaderPacket(base,&b));CYSFFICH f;assert(f.decode(b.data()+40));f.setDT(YSF_DT_DATA_FR_MODE);f.setFI(YSF_FI_COMMUNICATIONS);f.setFN(1);f.setFT(1);f.encode(b.data()+40);
 uint8 cmd[20];memset(cmd,' ',20);cmd[0]=0;cmd[1]=0x5D;cmd[2]=code;cmd[3]=0x5F;memcpy(cmd+5,sub,2);memcpy(cmd+7,arg,3);cmd[18]=3;cmd[19]=CCRC::addCRC(cmd,19);
 CYSFPayload p;p.writeDataFRModeData2(cmd,b.data()+35);inject(b);
 auto *q=ysf->m_WiresxCmdHandler.GetCmdQueue();assert(!q->empty());assert(q->front().GetCmd()==expected);ysf->m_WiresxCmdHandler.ReleaseCmdQueue();
 std::this_thread::sleep_for(std::chrono::milliseconds(1050));ysf->m_WiresxCmdHandler.Task();
 auto *out=ysf->m_WiresxCmdHandler.GetPacketQueue();assert(!out->empty());while(!out->empty())out->pop();ysf->m_WiresxCmdHandler.ReleasePacketQueue();
};
wires(0x71,"00","000",WIRESX_CMD_DX_REQ);
wires(0x66,"01","001",WIRESX_CMD_ALL_REQ);
wires(0x66,"11","001",WIRESX_CMD_SEARCH_REQ);
wires(0x23,"00","002",WIRESX_CMD_CONN_REQ);assert(sender->GetReflectorModule()=='B');
wires(0x2A,"00","000",WIRESX_CMD_DISC_REQ);assert(sender->GetReflectorModule()==' ');
std::cout<<"WIRESX DX/ALL/SEARCH/CONNECT/DISCONNECT PASS"<<std::endl;
g_Reflector.m_bStopThreads=true;router.join();ysf->m_Streams.clear();
 std::cout<<"vw_env_transport=PASS: opt-in, bad length, wire cloning, real router isolation, header/voice/EOT UDP bit identity, owner/module isolation, DN EOT rejection, no transcoder"<<std::endl;
}