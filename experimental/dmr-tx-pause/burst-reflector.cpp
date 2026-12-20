// Uses XLXD's normal stream admission/closure and client registry. No sockets or RF.
#include "main.h"
#include "creflector.h"
#include "cdmrmmdvmclient.h"
#include "cdmrmmdvmprotocol.h"
#include <poll.h>
#include "cysfclient.h"
#include "cdcsclient.h"
#include <cassert>

class TestProtocol : public CDmrmmdvmProtocol {
public:
    void sendToListeners() {
        assert(m_Socket.Open(0));
        CCallsign target("XLX999"); target.SetModule('C');
        CDvHeaderPacket hdr(CCallsign("N0ABC",1234568),CCallsign("CQCQCQ"),target,target,101,0);
        CBuffer frame;
        assert(EncodeDvHeaderPacket(hdr,0,&frame));
        SendToModuleClients(2,frame,101);
    }
};
static CIp loopback("127.0.0.1");
static const CCallsign station("N0LAB", 1234567);
static void add(CClient *c) { g_Reflector.GetClients()->AddClient(c); g_Reflector.ReleaseClients(); }
static void removeClient(CClient *c) { g_Reflector.GetClients()->RemoveClient(c); g_Reflector.ReleaseClients(); }
static void tx(CClient *c, CCallsign user, unsigned sid, bool expect, char module='C') {
    CCallsign target("XLX999"); target.SetModule(module);
    auto *header = new CDvHeaderPacket(user, CCallsign("CQCQCQ"), c->GetCallsign(), target, sid, 0);
    g_Reflector.GetClients();
    auto *s = g_Reflector.OpenStream(header, c);
    assert(bool(s) == expect);
    if (!s) { assert(!g_Reflector.TryLateEntry(header,c)); delete header; }
    g_Reflector.ReleaseClients();
    if (s) {
        s->Lock(); while (!s->empty()) {delete s->front(); s->pop();} s->Unlock();
        assert(g_Reflector.CloseStream(s));
    }
}
int main(){
 g_Reflector.SetCallsign(CCallsign("XLX999"));g_Reflector.SetListenIp(loopback);
 int receiver=socket(AF_INET,SOCK_DGRAM,0);
 sockaddr_in addr{};addr.sin_family=AF_INET;addr.sin_addr.s_addr=htonl(INADDR_LOOPBACK);
 socklen_t len=sizeof(addr);assert(receiver>=0&&bind(receiver,(sockaddr*)&addr,len)==0);
 assert(getsockname(receiver,(sockaddr*)&addr,&len)==0);loopback.SetPort(addr.sin_port);
 auto *d=new CDmrmmdvmClient(station,loopback,'C');add(d);
 CCallsign a("N0BUR",1234569);for(unsigned i=100;i<104;i++)tx(d,a,i,true);
 tx(d,a,104,false);assert(d->IsAlive()&&!d->IsAMaster());
 tx(d,a,105,true,'E');tx(d,CCallsign("N0ABC",1234568),106,true);
 TestProtocol protocol;protocol.sendToListeners();
 pollfd incoming{receiver,POLLIN,0};assert(poll(&incoming,1,1000)==1);char packet[64];assert(recv(receiver,packet,sizeof(packet),0)==55);close(receiver);
 removeClient(d);
 auto *y=new CYsfClient(station,loopback,'C');add(y);
 CCallsign b("N0YSF",1234570);for(unsigned i=200;i<204;i++)tx(y,b,i,true);
 tx(y,b,204,false); assert(y->IsAlive()&&!y->IsAMaster()); tx(y,a,205,false);tx(y,b,206,true,'E');
 removeClient(y);
 auto *c=new CDcsClient(station,loopback,'C');add(c);
 CCallsign z("N0DCS",1234571);for(unsigned i=300;i<304;i++)tx(c,z,i,true);
 tx(c,z,304,false);assert(c->IsAlive()&&!c->IsAMaster());tx(c,z,306,true,'E');
 CCallsign e("N0ECH",1234572);for(unsigned i=400;i<407;i++)tx(c,e,i,true,'E');
 tx(c,e,408,true);removeClient(c);
 std::cout<<"ALL PROTOCOLS FIFTH DENIED; RX, MODULE E, CROSS MODE, OTHER OPERATOR PASS"<<std::endl;
}
