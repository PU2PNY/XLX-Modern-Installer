#!/usr/bin/env python3
"""Laboratory MMDVM authentication + destination policy. No network service or radio forwarding."""
import hashlib
import hmac
import secrets
import time
from dataclasses import dataclass

@dataclass(frozen=True)
class Enrollment:
    secret: bytes
    subscribers: frozenset

class Gate:
    def __init__(self, enrollments, clock=time.monotonic):
        if any(not isinstance(i, int) or not 1 <= i <= 0xffffffff
               or len(e.secret) < 32 or not e.subscribers
               or any(not 1 <= s <= 0xffffff for s in e.subscribers)
               for i, e in enrollments.items()):
            raise ValueError("invalid enrollment")
        self.enrollments = dict(enrollments)
        self.clock = clock
        self.pending = {}
        self.live = {}

    def _expire(self):
        now = self.clock()
        for mapping in (self.pending, self.live):
            for k, v in list(mapping.items()):
                if now >= v[-1]:
                    del mapping[k]

    def challenge(self, endpoint, packet):
        self._expire()
        if len(packet) != 8 or packet[:4] != b'RPTL':
            return None
        gateway = int.from_bytes(packet[4:8], 'big')
        if gateway not in self.enrollments:
            return None
        # At most one pending challenge per enrolled gateway.
        self.pending[gateway] = (endpoint, secrets.token_bytes(4), self.clock()+10)
        return b'RPTACK' + self.pending[gateway][1]

    def verify(self, endpoint, packet):
        self._expire()
        if len(packet) != 40 or packet[:4] != b'RPTK':
            return False
        gateway = int.from_bytes(packet[4:8], 'big')
        pending = self.pending.get(gateway)
        if pending is None or pending[0] != endpoint:
            return False
        del self.pending[gateway]  # single attempt; no reusable proof
        expected = hashlib.sha256(pending[1]+self.enrollments[gateway].secret).digest()
        if not hmac.compare_digest(expected, packet[8:]):
            return False
        # One active endpoint per gateway, authenticated session only.
        self.live[gateway] = (endpoint, self.clock()+30)
        return True

    def destination(self, gateway, endpoint, source_id, dest_id):
        self._expire()
        session = self.live.get(gateway)
        if not session or session[0] != endpoint:
            return None
        if source_id not in self.enrollments[gateway].subscribers:
            return None
        # A gateway can be explicitly trusted for its enrolled subscribers;
        # this is NOT cryptographic authentication of an RF user.
        candidates = [(g, ep) for g,(ep,_) in self.live.items()
                      if dest_id in self.enrollments[g].subscribers]
        if len(candidates) != 1 or candidates[0][0] == gateway:
            return None
        return candidates[0][1]

def selftest():
    # All endpoints/IDs are synthetic; all secrets freshly generated.
    now = [0]
    a,b,c = ('127.0.0.1',10001),('127.0.0.1',10002),('127.0.0.1',10003)
    ka,kb,kc = [secrets.token_hex(32).encode() for _ in range(3)]
    gate = Gate({1001:Enrollment(ka,frozenset({11})),
                 1002:Enrollment(kb,frozenset({22})),
                 1003:Enrollment(kc,frozenset({22}))}, lambda:now[0])
    def login(ep,i,key):
        header=i.to_bytes(4,'big')
        ack=gate.challenge(ep,b'RPTL'+header)
        assert ack and len(ack)==10
        return b'RPTK'+header+hashlib.sha256(ack[6:]+key).digest()
    msg=login(a,1001,ka)
    assert not gate.verify(c,msg)
    assert gate.verify(a,msg)
    assert not gate.verify(a,msg)
    assert gate.destination(1001,a,11,22) is None
    assert not gate.verify(b,login(b,1002,ka))
    assert gate.verify(b,login(b,1002,kb))
    assert gate.destination(1001,a,11,22)==b
    assert gate.destination(1001,c,11,22) is None
    assert gate.destination(1001,a,33,22) is None
    assert gate.verify(c,login(c,1003,kc))
    assert gate.destination(1001,a,11,22) is None
    msg=login(a,1001,ka);now[0]=11
    assert not gate.verify(a,msg)
    now[0]=31
    assert gate.destination(1001,a,11,22) is None
    assert gate.challenge(a,b'RPTL'+(9999).to_bytes(4,'big')) is None
    print('PASS: correct/incorrect proof, endpoint binding, replay, expiration, offline, ambiguous, unauthorized source and unknown gateway')

if __name__=='__main__':
    selftest()
