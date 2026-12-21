from pathlib import Path
p=Path('cdmrmmdvmprotocol.cpp');s=p.read_text()
def sub(a,b):
 global s
 assert s.count(a)==1,(a,s.count(a))
 s=s.replace(a,b)
sub('#include "ccrc.h"','#include "ccrc.h"\n#include "dmrstrictauth.h"\n\nstatic DmrStrictAuth strictAuth;')
sub('    // base class\n    ok = CProtocol::Init();','    if (!strictAuth.load(std::getenv("XLX_DMR_AUTH_FILE"))) {\n        std::cerr << "DMR strict authentication configuration rejected" << std::endl;\n        return false;\n    }\n    // base class\n    ok = CProtocol::Init();')
sub('if ( m_Socket.Receive(&Buffer, &Ip, 20) != -1 )','if ( m_Socket.Receive(&Buffer, &Ip, 20) != -1 && strictAuth.permit(Buffer, Ip) )')
sub('if ( g_GateKeeper.MayLink(Callsign, Ip, PROTOCOL_DMRMMDVM) )\n            {\n                // acknowledge the request\n                EncodeConnectAckPacket(&Buffer, Callsign, m_uiAuthSeed);','uint32 seed=m_uiAuthSeed;\n            if ( g_GateKeeper.MayLink(Callsign, Ip, PROTOCOL_DMRMMDVM) && strictAuth.challenge(Callsign.GetDmrid(), Ip, seed) )\n            {\n                // acknowledge the request\n                EncodeConnectAckPacket(&Buffer, Callsign, seed);')
sub('if ( g_GateKeeper.MayLink(Callsign, Ip, PROTOCOL_DMRMMDVM) )\n            {\n                // acknowledge the request\n                EncodeAckPacket','if ( g_GateKeeper.MayLink(Callsign, Ip, PROTOCOL_DMRMMDVM) && strictAuth.verify(Callsign.GetDmrid(), Ip, Buffer.data()+8) )\n            {\n                // acknowledge the request\n                EncodeAckPacket')
sub('    if ( (Buffer.size() == 13) && (Buffer.Compare(tag, sizeof(tag)) == 0) )\n    {\n        uint32 uiRptrId = MAKEDWORD(MAKEWORD(Buffer.data()[7],Buffer.data()[6]),MAKEWORD(Buffer.data()[5],Buffer.data()[4]));','    if ( strictAuth.active() && Buffer.size()==9 && Buffer.Compare(tag,sizeof(tag))==0 )\n    {\n        uint32 uiRptrId = MAKEDWORD(MAKEWORD(Buffer.data()[8],Buffer.data()[7]),MAKEWORD(Buffer.data()[6],Buffer.data()[5]));\n        callsign->SetDmrid(uiRptrId,true);\n        callsign->SetModule(MMDVM_MODULE_ID);\n        return callsign->IsValid();\n    }\n    if ( (Buffer.size() == 13) && (Buffer.Compare(tag, sizeof(tag)) == 0) )\n    {\n        uint32 uiRptrId = MAKEDWORD(MAKEWORD(Buffer.data()[7],Buffer.data()[6]),MAKEWORD(Buffer.data()[5],Buffer.data()[4]));')
p.write_text(s)
