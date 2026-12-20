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
int main() {
    g_Reflector.SetCallsign(CCallsign("XLX999"));
    g_Reflector.SetListenIp(loopback);
    int receiver=socket(AF_INET,SOCK_DGRAM,0);
    sockaddr_in addr{}; addr.sin_family=AF_INET; addr.sin_addr.s_addr=htonl(INADDR_LOOPBACK);
    socklen_t len=sizeof(addr);
    assert(receiver>=0 && bind(receiver,(sockaddr*)&addr,len)==0);
    assert(getsockname(receiver,(sockaddr*)&addr,&len)==0); loopback.SetPort(addr.sin_port);
    auto *c = new CDmrmmdvmClient(station,loopback,'C'); add(c);
    for (unsigned i=1;i<=3;i++) tx(c,station,i,true);
    removeClient(c);
    c=new CDmrmmdvmClient(station,loopback,'C'); add(c);
    for (unsigned i=4;i<=6;i++) tx(c,station,i,true);
    tx(c,station,7,false);
    c->Alive(); assert(c->IsAlive() && c->GetReflectorModule()=='C' && !c->IsAMaster());
    TestProtocol protocol;
    protocol.sendToListeners();
    pollfd incoming{receiver,POLLIN,0};
    assert(poll(&incoming,1,1000)==1);
    char packet[64]; assert(recv(receiver,packet,sizeof(packet),0)==55 && std::memcmp(packet,"DMRD",4)==0);
    close(receiver);
    CCallsign burstUser("N0BUR",1234569);
    for (unsigned i=100;i<106;i++) tx(c,burstUser,i,true);
    tx(c,burstUser,106,false);
    assert(c->IsAlive() && !c->IsAMaster());
    tx(c,burstUser,107,true,'E');
    CCallsign echoUser("N0ECH",1234570);
    for (unsigned i=200;i<209;i++) tx(c,echoUser,i,true,'E');
    tx(c,echoUser,210,true);

    // Different operator using the same client can still open/close a stream.
    tx(c,CCallsign("N0ABC",1234568),8,true);
    removeClient(c);
    auto *ysf=new CYsfClient(station,loopback,'C'); add(ysf); tx(ysf,station,9,true); removeClient(ysf);
    auto *dcs=new CDcsClient(station,loopback,'C'); add(dcs); tx(dcs,station,10,true); removeClient(dcs);
    std::cout << "DMR admission, late-entry denial, keepalive, other operator, YSF and DCS admission PASS" << std::endl;
}

