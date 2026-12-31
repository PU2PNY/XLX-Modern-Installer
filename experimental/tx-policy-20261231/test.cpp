#include "txpolicy.h"
#include <cassert>
#include <iostream>
using txpolicy::Module;
int main(){
 Module a; for(int i=0;i<4;i++){a.start("A",42,i*2); assert(a.finish("A",42,i*2+1)==(i==3?300:0));}
 Module b; for(int i=0;i<4;i++){b.start("A",i+1,i*4); assert(b.finish("A",i+1,i*4+1)==0);}
 Module c; c.start("B",1,0); assert(!c.finish("B",1,1)); for(int i=0;i<3;i++){double t=2+i*24;c.start("A",10+i,t); assert(c.finish("A",10+i,t+11)==(i==2?7:0)); if(i!=2){c.start("B",20+i,t+14); assert(!c.finish("B",20+i,t+23));}}
 Module d; d.start("A",1,0); d.start("A",1,0.1); assert(!d.finish("A",2,1)); assert(!d.finish("A",1,1)); assert(!d.finish("A",1,1.1));
 Module e; for(int i=0;i<4;i++){e.start(i%2?"B":"A",i+1,i*4); assert(!e.finish(i%2?"B":"A",i+1,i*4+1));}
 std::cout<<"TX_POLICY_UNIT_PASS\n";
}
