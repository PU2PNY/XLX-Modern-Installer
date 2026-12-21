# Run with PYTHONPATH=observability/dmr-data, BPTC_HELPER and BPTC_ENCODER pointing to the helper and synthetic BPTC encoder respectively.
import monitor as m, subprocess, binascii, os
m.BPTC_HELPER=os.environ['BPTC_HELPER']
def d(seq,rpt=123):return {'rpt':rpt,'src':123,'dst':456,'slot':2,'stream':'abcd','raw':bytes(4)+bytes([seq])}
def h(n):return {'src':'123','dst':'456','dpf':'0','blocks':str(n),'format':'5'}
def stat():return dict(crc_ok=0,crc_fail=0,incomplete=0)
def blocks(n,corrupt=False):
    payload=bytes(range(n*12-2))
    crc=(binascii.crc_hqx(payload,0)^65535).to_bytes(2,'big')
    data=payload+crc
    if corrupt:data=data[:-1]+bytes([data[-1]^1])
    for i in range(n):
        raw=data[i*12:(i+1)*12]
        burst=bytes.fromhex(subprocess.check_output([os.environ['BPTC_ENCODER'],raw.hex()],text=True).strip())
        b=m.bptc_decode('block',burst)
        assert bytes.fromhex(b['raw'])==raw,b
        yield b
for n in range(1,5):
    for corrupt in (False,True):
        s={}; st=stat();m.udt_begin(s,d(254),h(n),0)
        for i,b in enumerate(blocks(n,corrupt)):
            m.udt_block(s,st,d((255+i)%256),b,i+1)
            m.udt_block(s,st,d((255+i)%256),b,i+1)
        assert st['crc_fail' if corrupt else 'crc_ok']==1 and not s,st
        assert sum(st[k] for k in ('crc_ok','crc_fail','incomplete'))==1,st
s={};st=stat();m.udt_begin(s,d(1),h(2),1);m.udt_block(s,st,d(3),next(blocks(2)),2);assert st['incomplete']==1 and not s
s={};st=stat();m.udt_begin(s,d(1),h(1),1);m.udt_block(s,st,d(2,124),next(blocks(1)),2);assert st==stat() and s
assert binascii.crc_hqx(b'123456789',0)^65535==0xce3c
print('UDT SW PASS real BPTC helper 1-4 blocks, corrupt CRC, duplication, wrap, missing sequence, gateway isolation')
