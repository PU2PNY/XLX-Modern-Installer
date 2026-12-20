#include "txpause.h"
#include <cassert>
using namespace txpause;
int main() {
 Time t=Clock::now(); Burst b; Stations s;
 int starts[]={0,3,6,6,10,13}; int ends[]={1,5,6,10,12,13};
 for(int i=0;i<6;i++){b.begin("LAB",100+i,t+Seconds(starts[i]));
 assert(b.finish("LAB",100+i,t+Seconds(ends[i]))==(i==5));}
 assert(s.pause("LAB",t+Seconds(13))); assert(!s.pause("LAB",t+Seconds(20)));
 assert(s.blocked("LAB",t+Seconds(312))); assert(!s.blocked("LAB",t+Seconds(313)));
 assert(!s.blocked("OTHER",t+Seconds(14)));
 for(int i=0;i<30;i++){b.begin("LAB",100,t+Seconds(i)); assert(!b.finish("LAB",100,t+Seconds(i)));}
 b.reset();
 for(int i=0;i<30;i++){b.begin("LAB",100+i,t+Seconds(10*i)); assert(!b.finish("LAB",100+i,t+Seconds(10*i+1)));}
 b.reset();
 for(int i=0;i<30;i++){b.begin(i%2?"LAB":"OTHER",100+i,t+Seconds(i)); assert(!b.finish(i%2?"LAB":"OTHER",100+i,t+Seconds(i)));}
 b.reset();
 for(int i=0;i<10;i++){b.begin("LAB",100+i,t+Seconds(i*8)); assert(!b.finish("LAB",100+i,t+Seconds(i*8+6)));}
}
