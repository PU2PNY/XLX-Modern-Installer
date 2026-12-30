import socket,time,struct,select
R='82.152.175.30'; target=(R,30051)
def cs(x,n=8):return x.ljust(n)[:n].encode()
def client(call,suffix='D'):
 s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM);s.bind(('127.0.0.2',0));s.setblocking(False)
 s.sendto(cs(call)+suffix.encode()+b'C'+b'\0'*509,target);return s
A=client('PU2AAA');B=client('PU2AAA');C=client('PU2BBB');S=[A,B,C];ack=set();counts=[0,0,0]
def drain(t):
 end=time.monotonic()+t
 while time.monotonic()<end:
  for s in select.select(S,[],[],min(.02,max(0,end-time.monotonic())))[0]:
   while 1:
    try:d=s.recv(4096)
    except BlockingIOError:break
    if b'ACK' in d:ack.add(S.index(s))
    if len(d)>=100 and d[:4]==b'0001':counts[S.index(s)]+=1
drain(4);print('ACK',len(ack),[s.getsockname()[1] for s in S]);assert len(ack)==3
def voice(sender,call,sid,n):
 for i in range(n):
  h=b'0001'+b'\0'*3+cs('DCS026 C')+cs(call+' D')+cs('CQCQCQ')+cs(call)+b'TEST'
  b=h+struct.pack('<H',sid)+bytes([i%21|(64 if i==n-1 else 0)])+bytes.fromhex('9e8d3288261a3f61e8')+b'\x55\x2d\x16'+bytes([i&255,0,0,1])+b'\0'*38
  assert len(b)==100
  sender.sendto(b,target);drain(.02)
 drain(1.5)
voice(A,'PU2AAA',41001,160);print('A TX egress',counts);assert counts[2]>0
alias=counts[1]; counts[:]=[0,0,0]
voice(C,'PU2BBB',41002,120);print('C TX egress',counts)
assert counts[0]+counts[1]>0
print('RESULT alias_echo=%d duplicate_egress=%d distinct_gateway=%d'%(alias,int(counts[0]>0 and counts[1]>0),int(counts[0]+counts[1]>0)))
