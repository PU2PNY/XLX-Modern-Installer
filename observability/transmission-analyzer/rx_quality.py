"""Passive per-transmission UDP reception. Only counters are retained."""
import json
import os
import socket
import time
from pathlib import Path
from monitor import parse_ipv4_udp

STATE = Path("/run/xlx-rx-quality/active.json")
PORTS = {42000, 62030, 8880, 30001, 30051, 20001, 40000}


def call(raw):
    return raw.decode("ascii", "ignore").strip(" \x00").upper()


def packet(port, p, ip, sport):
    # family, wire identity, XLXD stream id, operator, event, sequence, modulus, cadence
    n = len(p)
    if port == 42000 and n == 155 and p[:4] == b"YSFD":
        who = call(p[14:24])
        return "YSF", (who, call(p[4:14])), 0, who, "end" if p[34] & 1 else "voice", p[34] >> 1, 128, .1
    if port == 62030 and n == 55 and p[:4] == b"DMRD":
        wire = int.from_bytes(p[16:20], "little")
        sid = ((wire ^ (wire >> 16)) & 65535) or 1
        flags = p[15]
        kind = "voice"
        if flags & 0x20:
            kind = {1: "header", 2: "end"}.get(flags & 15)
        if kind:
            return "DMR", (wire, p[5:8], flags >> 7), sid, "", kind, p[4], 256, .06
    if port == 8880 and n == 72 and p[16] == 0x22 and p[62] == 1 and p[20] & 15 == 1:
        kind = {1: "voice", 2: "header", 3: "end"}.get(p[8])
        if kind:
            sid = (int.from_bytes(socket.inet_aton(ip), "little") ^ socket.htons(sport)) & 65535
            return "DMR", (p[68:71], p[64:67]), sid, "", kind, p[4], 256, .06
    if port == 30051 and n >= 100 and p[:4] == b"0001":
        sid = int.from_bytes(p[43:45], "little")
        who = call(p[31:39])
        return "DSTAR", (sid, who), sid, who, "end" if p[45] & 64 else "voice", p[45] & 31, 21, .02
    if port == 20001:
        if (n, p[:2]) not in ((58,b"\x3a\x80"),(29,b"\x1d\x80"),(32,b"\x20\x80")):
            return
        p = p[2:]
    if port in (20001,30001,40000) and len(p) >= 15 and p[:4] == b"DSVT" and p[8] == 32:
        sid = int.from_bytes(p[12:14], "little")
        if len(p) == 56 and p[4] == 16:
            return "DSTAR", sid, sid, call(p[42:50]), "header", 0, 21, .02
        if len(p) in (27,30) and p[4] == 32:
            end = len(p) == 30 or p[14] & 64
            return "DSTAR", sid, sid, "", "end" if end else "voice", p[14] & 31, 21, .02


class Receiver:
    def __init__(self):
        self.flows = {}

    def feed(self, ip, sport, port, payload, now):
        fields = packet(port, payload, ip, sport)
        if not fields:
            return
        family, wire, sid, who, kind, seq, mod, cadence = fields
        key = (ip, sport, port, wire)
        flow = self.flows.get(key)
        if kind == "end":
            self.flows.pop(key, None)
            return
        if flow and now - flow["seen"] > 2:
            flow = None
        if flow is None:
            if len(self.flows) >= 128 or (family == "DSTAR" and not who):
                return
            flow = self.flows[key] = dict(family=family, sid=sid, who=who, ip=ip,
                start=now, seen=now, received=0, missing=0, last=None, holes={})
        if kind == "header" or seq >= mod:
            return
        last = flow["last"]
        elapsed = now - flow["seen"]
        holes = flow["holes"]
        for old in list(holes):
            if now - holes[old] > min(.8, mod * cadence / 2):
                del holes[old]
        if seq in holes:
            del holes[seq]
            flow["missing"] -= 1
            flow["received"] += 1
            return
        if last is not None:
            delta = (seq - last) % mod
            if delta == 0:
                return
            if delta > mod // 2 and elapsed < cadence * 3:
                return
            if 2 <= delta <= min(10,mod//2) and .65*delta*cadence <= elapsed <= 1.75*delta*cadence:
                for i in range(1, delta):
                    holes[(last+i)%mod] = now
                flow["missing"] += delta-1
        flow.update(last=seq, seen=now, received=flow["received"]+1)

    def snapshot(self, now):
        self.flows = {k:v for k,v in self.flows.items() if now-v["seen"] <= 2}
        return [{k:v for k,v in f.items() if k not in ("last","holes")}
                for f in self.flows.values() if f["received"]]


def main():
    receiver = Receiver()
    sock = socket.socket(socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_UDP)
    sock.settimeout(1)
    next_write = 0
    previous = None
    while True:
        try:
            raw = sock.recv(65535)
        except socket.timeout:
            raw = b""
        now = time.time()
        if raw:
            parsed = parse_ipv4_udp(raw)
            if parsed and parsed[3] in PORTS:
                ip, _, sport, port, payload = parsed
                receiver.feed(ip, sport, port, payload, now)
        if time.monotonic() >= next_write:
            rows = receiver.snapshot(now)
            if rows != previous:
                temp = STATE.with_suffix(".tmp")
                temp.write_text(json.dumps(rows), encoding="utf-8")
                os.replace(temp, STATE)
                previous = rows
            next_write = time.monotonic() + 0.5


if __name__ == "__main__":
    main()

