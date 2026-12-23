#include "txpause.h"
#include <cassert>
using namespace txpause;
int main(){
 Time t=Clock::now(); using Ms=std::chrono::milliseconds;
 // Actual observed incident, anonymized; starts and closures relative to first open.
 int starts[]={0,6539,7673,11331,12477}; int ends[]={6258,7315,11042,12121};
 Burst b; Stations p;
 for(int i=0;i<4;i++){assert(!b.nextWouldBlock("LAB",t+Ms(starts[i]))); b.begin("LAB",i+1,t+Ms(starts[i])); b.finish("LAB",i+1,t+Ms(ends[i]));}
 assert(b.nextWouldBlock("LAB",t+Ms(starts[4])));
 assert(p.pause("LAB",t+Ms(starts[4]))); assert(!p.pause("LAB",t+Seconds(30)));
 assert(p.blocked("LAB",t+Ms(starts[4])+Seconds(299))); assert(!p.blocked("LAB",t+Ms(starts[4])+Seconds(300)));
 assert(!p.blocked("OTHER",t+Seconds(20)));
 b.reset(); for(int i=0;i<30;i++){assert(!b.nextWouldBlock("LAB",t+Seconds(i*10))); b.begin("LAB",i,t+Seconds(i*10)); b.finish("LAB",i,t+Seconds(i*10+1));}
 b.reset(); for(int i=0;i<30;i++){const char*c=i%2?"LAB":"OTHER";assert(!b.nextWouldBlock(c,t+Seconds(i)));b.begin(c,i,t+Seconds(i));b.finish(c,i,t+Seconds(i));}
 // Same SID only counts after an actual re-open; duplicate finish cannot count.
 b.reset();for(int i=0;i<4;i++){assert(!b.nextWouldBlock("LAB",t+Seconds(i))); b.begin("LAB",7,t+Seconds(i));b.finish("LAB",7,t+Seconds(i));assert(!b.finish("LAB",7,t+Seconds(i)));}
 assert(b.nextWouldBlock("LAB",t+Seconds(4)));
 assert(!b.nextWouldBlock("LAB",t+Seconds(10)));
}
