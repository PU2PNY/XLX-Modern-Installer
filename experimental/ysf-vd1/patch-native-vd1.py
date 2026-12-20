from pathlib import Path
import sys
p=Path(sys.argv[1]);s=p.read_text()
def rep(a,b,n=1):
 global s
 assert s.count(a)==n,(a,s.count(a))
 s=s.replace(a,b)
rep('bool CYsfProtocol::IsValidDvPacket(const CBuffer &Buffer, CYSFFICH *Fich)','''// Native VD1 is opt-in and deliberately never enters AMBE transcoding.
static bool YsfVd1EnabledAtAdmission()
{
    FILE *f=::fopen("/etc/xlx-modern/ysf-vd1.conf","r");
    if (!f) return false;
    char v[4]={0,0,0,0};
    size_t n=::fread(v,1,sizeof(v),f);
    ::fclose(f);
    return (n==1 && v[0]=='1') || (n==2 && v[0]=='1' && v[1]=='\\n');
}

bool CYsfProtocol::IsValidDvPacket(const CBuffer &Buffer, CYSFFICH *Fich)''')
rep('if (Fich.getDT() == YSF_DT_VOICE_FR_MODE && Fich.getFI() != YSF_FI_HEADER)','if ((Fich.getDT() == YSF_DT_VOICE_FR_MODE || Fich.getDT() == YSF_DT_VD_MODE1) && Fich.getFI() != YSF_FI_HEADER)')
rep('if (Fich.getDT() == YSF_DT_VOICE_FR_MODE)\n                    {','if (Fich.getDT() == YSF_DT_VOICE_FR_MODE || Fich.getDT() == YSF_DT_VD_MODE1)\n                    {')
rep('                    (Fich->getFI() != YSF_FI_HEADER || VwEnabledAtAdmission()));','                    (Fich->getFI() != YSF_FI_HEADER || VwEnabledAtAdmission())) ||\n                    (Fich->getDT() == YSF_DT_VD_MODE1 &&\n                    (Fich->getFI() != YSF_FI_HEADER || YsfVd1EnabledAtAdmission()));')
rep('    const bool active=stream->IsOpen() && stream->IsYsfVw() && owner && *owner==ip;','''    bool active=stream->IsOpen() && stream->IsYsfVw() && owner && *owner==ip;
    if (active)
    {
        const auto &headerWire=stream->GetDvHeader().GetYsfVwWire();
        CYSFFICH headerFich;
        // Decoder API is non-const; decode a private copy, never mutate the stored frame.
        std::vector<uint8> headerCopy(headerWire);
        active=headerCopy.size()==155 && headerFich.decode(headerCopy.data()+40) &&
            headerFich.getDT()==fich.getDT();
    }''')
p.write_text(s)
