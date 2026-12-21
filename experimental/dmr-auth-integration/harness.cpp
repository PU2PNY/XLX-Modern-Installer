#include "main.h"
#include "creflector.h"
#include "cdmrmmdvmprotocol.h"
#include "cdmriddirhttp.h"
#include <thread>
#include <chrono>
CReflector g_Reflector;
int main(){
    CBuffer db;std::string entries="7246001;PU2TST\n7246002;PU2AAA\n7246003;PU2BBB\n";
    db.Set(reinterpret_cast<const uint8*>(entries.c_str()),entries.size()+1);
    if(!g_DmridDir.RefreshContent(db))return 2;
    g_Reflector.SetCallsign(CCallsign("XLX999"));g_Reflector.SetListenIp(CIp("127.0.0.1"));
    CDmrmmdvmProtocol d;
    if(!d.Init())return 3;
    std::cout<<"AUTH_LAB_READY"<<std::endl;
    std::this_thread::sleep_for(std::chrono::seconds(35));
    d.Close();return 0;
}
