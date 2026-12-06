import sys
import unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"observability/transmission-analyzer"))
from rx_quality import Receiver

class ReceptionTests(unittest.TestCase):
    def exercise(self, port, build, period, header=None, modulo=256):
        rx=Receiver()
        def send(p,t):
            rx.feed("192.0.2.1",32000,port,bytes(p),100+t)
        if header: send(header,0)
        for i in (0,1,3):send(build(i),i*period)
        row,=rx.snapshot(100+3*period)
        self.assertEqual((row["received"],row["missing"]),(3,1))
        send(build(2),3.1*period)
        send(build(3),3.2*period)
        row,=rx.snapshot(100+4*period)
        self.assertEqual((row["received"],row["missing"]),(4,0))
        self.assertEqual(rx.snapshot(104),[])
    def test_ysf(self):
        def pkt(i):
            p=bytearray(155);p[:4]=b"YSFD";p[14:24]=b"TEST      ";p[34]=i<<1;return p
        self.exercise(42000,pkt,.1)
    def test_dmr(self):
        def pkt(i):
            p=bytearray(55);p[:4]=b"DMRD";p[4]=i;p[16]=9;return p
        self.exercise(62030,pkt,.06)
    def test_dmrplus(self):
        def pkt(i):
            p=bytearray(72);p[8]=1;p[4]=i;p[16]=0x22;p[62]=1;p[20]=1;return p
        self.exercise(8880,pkt,.06)
    def test_dstar(self):
        for port in (20001,30001,40000):
            def pkt(i,header=False):
                p=bytearray(56 if header else 27);p[:4]=b"DSVT";p[4]=16 if header else 32;p[8]=32;p[12]=7;p[14]=i
                if header:p[42:50]=b"TEST    "
                return (bytes([len(p)+2,128])+p) if port==20001 else p
            self.exercise(port,pkt,.02,pkt(0,True))
    def test_dcs(self):
        def pkt(i):
            p=bytearray(100);p[:4]=b"0001";p[31:39]=b"TEST    ";p[43]=7;p[45]=i;return p
        self.exercise(30051,pkt,.02)
if __name__=="__main__":unittest.main()

