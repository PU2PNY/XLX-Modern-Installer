from pathlib import Path
import sys
root=Path(sys.argv[1])/'src'
def rep(f,a,b):
 p=root/f
 s=p.read_text()
 if f=='cysfprotocol.cpp' and a.startswith('        uint32 uiStreamId = LookupStreamIdForSource'):
  assert s.count(a)==2
  before, after=s.rsplit(a,1)
  p.write_text(before+b+after)
  return
 assert s.count(a)==1,(f,a,s.count(a))
 p.write_text(s.replace(a,b,1))
rep('cpacket.h','#define cpacket_h','#define cpacket_h\n#include <vector>\n#include "cip.h"')
rep('cpacket.h','    // set\n','    bool IsYsfVw() const { return m_VwWire.size() == 155; }\n    const std::vector<uint8>& GetYsfVwWire() const { return m_VwWire; }\n    const CIp& GetYsfVwOwner() const { return m_VwOwner; }\n    void SetYsfVwWire(const uint8 *data, const CIp &ip) { m_VwWire.assign(data,data+155); m_VwOwner=ip; }\n\n    // set\n')
rep('cpacket.h','protected:\n','protected:\n    std::vector<uint8> m_VwWire;\n    CIp m_VwOwner;\n')
rep('cdvframepacket.h','HaveTranscodableAmbe(void) const   { return true; }','HaveTranscodableAmbe(void) const   { return !IsYsfVw(); }')
rep('cpacketstream.h','    const CDvHeaderPacket &GetDvHeader','    bool IsYsfVw() const { return m_DvHeader.IsYsfVw(); }\n    const CDvHeaderPacket &GetDvHeader')
rep('cpacketstream.cpp','void CPacketStream::Push(CPacket *Packet)\n{','void CPacketStream::Push(CPacket *Packet)\n{\n    if (Packet->IsYsfVw() != IsYsfVw()) { delete Packet; return; }')
rep('cprotocol.h','    // get\n','    virtual bool AcceptsYsfVw() const { return false; }\n\n    // get\n')
rep('creflector.cpp','    uint8 inputCodec = CODEC_NONE;','    const bool nativeVw = DvHeader->IsYsfVw();\n    uint8 inputCodec = CODEC_NONE;')
rep('creflector.cpp','    if ( transcodeInputCodec != CODEC_NONE )','    if ( !nativeVw && transcodeInputCodec != CODEC_NONE )')
rep('creflector.cpp','stream->AttachCodecStream(codecStream);','stream->AttachCodecStream(codecStream, !nativeVw);')
rep('creflector.cpp','                // duplicate packet\n                CPacket *packetClone = packet->Duplicate();\n\n                // get protocol\n                CProtocol *protocol = This->m_Protocols.GetProtocol(i);','                CProtocol *protocol = This->m_Protocols.GetProtocol(i);\n                if (packet->IsYsfVw() && !protocol->AcceptsYsfVw()) continue;\n                CPacket *packetClone = packet->Duplicate();')
rep('cysfprotocol.h','    bool Init(void);','    bool Init(void);\n    bool AcceptsYsfVw() const { return true; }\n    bool VwEnabledAtAdmission() const;')
rep('cysfprotocol.h','    // queue helper','    void OnVwPacketIn(const CBuffer &, const CIp &, const CYSFFICH &);\n    // queue helper')
rep('cysfprotocol.cpp','#include <string.h>','#include <string.h>\n#include <cstdio>\n#include <cstdlib>')
rep('cysfprotocol.cpp','    // base class\n    ok = CProtocol::Init();','    std::cout << "YSF VW native-only " << (VwEnabledAtAdmission() ? "enabled" : "disabled") << std::endl;\n    // base class\n    ok = CProtocol::Init();')
rep('cysfprotocol.cpp','            if ( IsValidDvFramePacket(Ip, Fich, Buffer, Frames) )','            if (Fich.getDT() == YSF_DT_VOICE_FR_MODE && Fich.getFI() != YSF_FI_HEADER)\n            {\n                OnVwPacketIn(Buffer, Ip, Fich);\n            }\n            else if ( Fich.getDT() == YSF_DT_VD_MODE2 && IsValidDvFramePacket(Ip, Fich, Buffer, Frames) )')
rep('cysfprotocol.cpp','                if ( Header != NULL )\n                {\n                    OnDvHeaderPacketIn(Header, Ip);','                if ( Header != NULL )\n                {\n                    if (Fich.getDT() == YSF_DT_VOICE_FR_MODE)\n                    {\n                        if (isPeer) { delete Header; Header = NULL; }\n                        else Header->SetYsfVwWire(Buffer.data(), Ip);\n                    }\n                    if (Header != NULL) OnDvHeaderPacketIn(Header, Ip);')
rep('cysfprotocol.cpp','            else if ( IsValidDvLastFramePacket(Ip, Fich, Buffer, Frames) )','            else if ( Fich.getDT() == YSF_DT_VD_MODE2 && IsValidDvLastFramePacket(Ip, Fich, Buffer, Frames) )')
rep('cysfprotocol.cpp','            else if ( g_Reflector.TryLateEntry(Header, client) )','            else if ( !Header->IsYsfVw() && g_Reflector.TryLateEntry(Header, client) )')
rep('cysfprotocol.cpp','        // encode\n        buffer.clear();','        // VW uses exact wire frames and current native clients, never peer cache or transcoder.\n        if (packet->IsYsfVw())\n        {\n            const auto &wire = packet->GetYsfVwWire();\n            buffer.Set(wire.data(), wire.size());\n            CClients *clients = g_Reflector.GetClients();\n            int index=-1;\n            CClient *c=NULL;\n            while ((c=clients->FindNextClient(PROTOCOL_YSF, &index)) != NULL)\n                if (!c->IsPeer() && !c->IsAMaster() && c->GetReflectorModule() == packet->GetModuleId() && !(c->GetIp() == packet->GetYsfVwOwner()))\n                    m_Socket.SendVoice(buffer, c->GetIp());\n            g_Reflector.ReleaseClients();\n            delete packet;\n            continue;\n        }\n        // encode\n        buffer.clear();')
rep('cysfprotocol.cpp','valid = (Fich->getDT() == YSF_DT_VD_MODE2);','valid = (Fich->getDT() == YSF_DT_VD_MODE2) ||\n                    (Fich->getDT() == YSF_DT_VOICE_FR_MODE &&\n                    (Fich->getFI() != YSF_FI_HEADER || VwEnabledAtAdmission()));')
# protect against a wrong-mode DN EOT without changing other protocols
rep('cysfprotocol.cpp','        uint32 uiStreamId = LookupStreamIdForSource(Ip);\n\n        // get DV frames','        uint32 uiStreamId = LookupStreamIdForSource(Ip);\n        CPacketStream *active = GetStream(uiStreamId, &Ip);\n        if (active != NULL) { active->Lock(); bool vw=active->IsYsfVw(); active->Unlock(); if(vw) return false; }\n\n        // get DV frames')
p=root/'cysfprotocol.cpp'
p.write_text(p.read_text()+'''
bool CYsfProtocol::VwEnabledAtAdmission() const
{
    FILE *f = ::fopen("/etc/xlx-modern/ysf-vw.conf", "r");
    if (!f) { const char *v=::getenv("XLX_YSF_VW"); return v && ::strcmp(v,"1")==0; }
    char v[4]={0,0,0,0};
    size_t n=::fread(v,1,sizeof(v),f);
    ::fclose(f);
    return (n==1 && v[0]=='1') || (n==2 && v[0]=='1' && v[1]=='\\n');
}

void CYsfProtocol::OnVwPacketIn(const CBuffer &buffer, const CIp &ip, const CYSFFICH &fich)
{
    const bool last = fich.getFI()==YSF_FI_TERMINATOR;
    if (!last && fich.getFI()!=YSF_FI_COMMUNICATIONS) return;
    if (g_Reflector.IsTotBlocked(&ip, !last))
    {
        if (last) { g_Reflector.ReleaseTotBlock(&ip); ReleaseStreamIdForSource(ip); }
        return;
    }
    const uint16 sid=LookupStreamIdForSource(ip);
    CPacketStream *stream=GetStream(sid,&ip);
    if (!stream) return;
    stream->Lock();
    const CIp *owner=stream->GetOwnerIp();
    const bool active=stream->IsOpen() && stream->IsYsfVw() && owner && *owner==ip;
    stream->Unlock();
    if (!active) return;
    CDvFramePacket *frame=last ? static_cast<CDvFramePacket*>(new CDvLastFramePacket()) : new CDvFramePacket();
    frame->SetStreamId(sid);
    frame->SetYsfVwWire(buffer.data(),ip);
    if (last) { ReleaseStreamIdForSource(ip); OnDvLastFramePacketIn(static_cast<CDvLastFramePacket*>(frame), &ip); }
    else OnDvFramePacketIn(frame,&ip);
}
''')
