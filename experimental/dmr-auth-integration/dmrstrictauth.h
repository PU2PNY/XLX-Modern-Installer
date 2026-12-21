// Optional strict MMDVM gateway authentication. Linux SHA-256 via AF_ALG.
// Gateway authentication alone does not authenticate an individual RF user.
#pragma once
#include <array>
#include <chrono>
#include <cstdint>
#include <cstring>
#include <cstdlib>
#include <map>
#include <sstream>
#include <string>
#include <fcntl.h>
#include <linux/if_alg.h>
#include <sys/random.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <unistd.h>

class DmrStrictAuth {
    using Clock=std::chrono::steady_clock;
    struct Entry {
        std::string secret;
        CIp pending, live;
        Clock::time_point until{}, expires{}, retry{};
        uint32_t salt=0;
        bool waiting=false, connected=false;
    };
    std::map<uint32_t,Entry> entries;
    bool enabled=false;
    static uint32_t id(const uint8_t *p) {
        return (uint32_t(p[0])<<24)|(uint32_t(p[1])<<16)|(uint32_t(p[2])<<8)|uint32_t(p[3]);
    }
    static bool tag(const CBuffer& b,const char *s,size_t n) {
        return b.size()>=n && !std::memcmp(b.data(),s,n);
    }
    static bool digest(uint32_t salt,const std::string& key,std::array<uint8_t,32>& out) {
        int fd=socket(AF_ALG,SOCK_SEQPACKET|SOCK_CLOEXEC,0);
        if(fd<0)return false;
        sockaddr_alg addr{};addr.salg_family=AF_ALG;
        std::memcpy(addr.salg_type,"hash",5);std::memcpy(addr.salg_name,"sha256",7);
        int op=bind(fd,reinterpret_cast<sockaddr*>(&addr),sizeof(addr))==0?accept4(fd,nullptr,nullptr,SOCK_CLOEXEC):-1;
        close(fd);
        if(op<0)return false;
        std::array<uint8_t,68> in{};
        std::memcpy(in.data(),&salt,4);std::memcpy(in.data()+4,key.data(),64);
        bool ok=send(op,in.data(),in.size(),0)==ssize_t(in.size()) && recv(op,out.data(),out.size(),0)==ssize_t(out.size());
        close(op);return ok;
    }
public:
    bool active() const {return enabled;}
    bool load(const char* path) {
        entries.clear();enabled=path!=nullptr;
        if(!enabled)return true;
        int fd=open(path,O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK);
        if(fd<0)return false;
        struct stat st{};
        if(fstat(fd,&st)||!S_ISREG(st.st_mode)||(st.st_mode&077)!=0||st.st_uid!=geteuid()||st.st_size<=0||st.st_size>300000){close(fd);return false;}
        std::string contents(size_t(st.st_size),'\0');size_t off=0;
        while(off<contents.size()){ssize_t n=read(fd,&contents[off],contents.size()-off);if(n<=0){close(fd);return false;}off+=size_t(n);}
        close(fd);
        std::istringstream lines(contents);std::string line;
        while(std::getline(lines,line)){
            std::istringstream row(line);uint64_t gateway;std::string key,extra;
            if(!(row>>gateway>>key)||row>>extra||gateway<1||gateway>0xffffffffULL||key.size()!=64||key.find_first_not_of("0123456789abcdefABCDEF")!=std::string::npos||entries.count(uint32_t(gateway))||entries.size()>=4096)return false;
            entries[uint32_t(gateway)].secret=key;
        }
        std::array<uint8_t,32> test{};
        return !entries.empty() && digest(0,entries.begin()->second.secret,test);
    }
    bool challenge(uint32_t gateway,const CIp& ip,uint32_t& salt) {
        if(!enabled)return true;
        auto it=entries.find(gateway);if(it==entries.end())return false;
        auto& e=it->second;auto now=Clock::now();
        if(e.connected&&now<e.expires&&!(e.live==ip))return false;
        if(e.waiting&&now<e.until){if(!(e.pending==ip))return false;salt=e.salt;return true;}
        if(now<e.retry)return false;
        if(getrandom(&e.salt,sizeof(e.salt),0)!=sizeof(e.salt))return false;
        e.pending=ip;e.until=now+std::chrono::seconds(10);e.waiting=true;salt=e.salt;return true;
    }
    bool verify(uint32_t gateway,const CIp& ip,const uint8_t* proof) {
        if(!enabled)return true;
        auto it=entries.find(gateway);if(it==entries.end())return false;
        auto& e=it->second;auto now=Clock::now();
        if(!e.waiting||now>=e.until||!(e.pending==ip))return false;
        e.waiting=false;e.retry=now+std::chrono::seconds(1);
        std::array<uint8_t,32> expected{};
        if(!digest(e.salt,e.secret,expected))return false;
        volatile uint8_t diff=0;for(size_t i=0;i<expected.size();++i)diff|=expected[i]^proof[i];
        if(diff)return false;
        for(auto& p:entries)if(p.first!=gateway&&p.second.connected&&now<p.second.expires&&p.second.live==ip)return false;
        e.live=ip;e.connected=true;e.expires=now+std::chrono::seconds(DMRMMDVM_KEEPALIVE_TIMEOUT);return true;
    }
    bool permit(const CBuffer& b,const CIp& ip) {
        if(!enabled)return true;
        if((b.size()==8&&tag(b,"RPTL",4))||(b.size()==40&&tag(b,"RPTK",4)))return true;
        uint32_t gateway;bool ping=false,disconnect=false;
        if(b.size()==55&&tag(b,"DMRD",4))gateway=id(b.data()+11);
        else if(b.size()==11&&tag(b,"RPTPING",7)){gateway=id(b.data()+7);ping=true;}
        else if(b.size()==9&&tag(b,"RPTCL",5)){gateway=id(b.data()+5);disconnect=true;}
        else if((b.size()==302&&tag(b,"RPTC",4))||(b.size()>=8&&b.size()<=512&&tag(b,"RPTO",4)))gateway=id(b.data()+4);
        else return false;
        auto it=entries.find(gateway);if(it==entries.end())return false;
        auto& e=it->second;auto now=Clock::now();
        if(!e.connected||now>=e.expires||!(e.live==ip))return false;
        if(ping)e.expires=now+std::chrono::seconds(DMRMMDVM_KEEPALIVE_TIMEOUT);
        if(disconnect){e.connected=false;e.waiting=false;}
        return true;
    }
};
