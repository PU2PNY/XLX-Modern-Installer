#!/usr/bin/env python3
"""Temporary DCS feedback supervisor. Captures only in-memory frame fingerprints."""
import argparse
import collections
import hashlib
import ipaddress
import json
import os
import re
import select
import signal
import socket
import struct
import subprocess
import time
from pathlib import Path

TABLE = "xlx026_dcs_feedback_guard"
RULES = """table inet xlx026_dcs_feedback_guard {
 set ingress { typeof ip saddr . udp sport . @th,408,16; flags timeout; }
 set egress { typeof ip daddr . udp dport . @th,408,16; flags timeout; }
 chain input { type filter hook input priority -5; policy accept;
  udp dport 30051 udp length 108 @th,64,32 0x30303031 ip saddr . udp sport . @th,408,16 @ingress counter drop
 }
 chain output { type filter hook output priority -5; policy accept;
  udp sport 30051 udp length 108 @th,64,32 0x30303031 ip daddr . udp dport . @th,408,16 @egress counter drop
 }
}
"""
WINDOW = 4
TIMEOUT = 300
FILTER = "ip and udp port 30051 and udp[8:4] = 0x30303031 and udp[4:2] = 108"
STOP = False

def nft(*args, data=None, check=True):
    return subprocess.run(["nft", *args], input=data, text=True,
                          capture_output=True, timeout=10, check=check)

def ensure_table():
    current = nft("list", "table", "inet", TABLE, check=False)
    if current.returncode:
        nft("-c", "-f", "-", data=RULES)
        nft("-f", "-", data=RULES)
    else:
        # Adopt only the identical dedicated emergency table, never arbitrary rules.
        for needle in ("typeof ip saddr . udp sport . @th,408,16",
                       "typeof ip daddr . udp dport . @th,408,16",
                       "udp dport 30051 udp length 108 @th,64,32 0x30303031",
                       "udp sport 30051 udp length 108 @th,64,32 0x30303031"):
            if needle not in current.stdout:
                raise RuntimeError("unexpected existing guard table")

def peer_duplicates(path, ip):
    # XLXD emits XML-like node records with a non-XML root; match only node fields.
    try:
        raw = Path(path).read_text(errors="replace")
    except OSError:
        return []
    groups = collections.Counter()
    for node in re.findall(r"<NODE>(.*?)</NODE>", raw, re.S):
        fields = {}
        for tag in ("IP", "Callsign", "LinkedModule", "Protocol"):
            match = re.search(r"<"+tag+r">(.*?)</"+tag+r">", node, re.S)
            fields[tag] = match.group(1).strip() if match else ""
        if fields["IP"] == ip and fields["Protocol"] == "DCS":
            groups[(fields["Callsign"], fields["LinkedModule"])] += 1
    result = [k for k,v in groups.items() if v >= 2 and k[0] and k[1]]
    return result if len(result) == 1 and result[0][1] != "E" else []

def decode(frame, linktype, local):
    if linktype == 1:
        if len(frame) < 14: return
        off = 14
        typ = int.from_bytes(frame[12:14], "big")
        while typ in (0x8100, 0x88a8):
            if len(frame) < off+4: return
            typ = int.from_bytes(frame[off+2:off+4], "big")
            off += 4
        if typ != 0x0800: return
    elif linktype == 113:
        off = 16
        if frame[14:16] != b"\x08\x00": return
    elif linktype == 276:
        off = 20
        if frame[:2] != b"\x08\x00": return
    else:
        return
    p = frame[off:]
    if len(p) < 28 or p[0] >> 4 != 4 or p[9] != 17: return
    ihl = (p[0] & 15)*4
    if ihl < 20 or len(p) < ihl+108 or int.from_bytes(p[6:8],"big") & 0x3fff: return
    src, dst = socket.inet_ntoa(p[12:16]), socket.inet_ntoa(p[16:20])
    sport,dport,length = struct.unpack("!HHH", p[ihl:ihl+6])
    data = p[ihl+8:ihl+108]
    if length != 108 or data[:4] != b"0001" or data[45] & 0x40: return
    if dst == local and dport == 30051 and src != local:
        direction, remote, port = "in",src,sport
    elif src == local and sport == 30051 and dst != local:
        direction, remote, port = "out",dst,dport
    else: return
    operator = data[31:43].decode("ascii","replace").strip()
    if not operator or not re.fullmatch(r"[A-Z0-9 /-]{3,12}",operator): return
    sid = int.from_bytes(data[43:45],"little")
    fingerprint = hashlib.blake2s(data[46:55],digest_size=8).digest()
    return (remote,operator,direction,port,sid), fingerprint

def evidence(incoming, outgoing):
    if len(incoming) < 60 or len(outgoing) < 60: return
    ix, ox = collections.defaultdict(list), collections.defaultdict(list)
    for t,f in incoming: ix[f].append(t)
    for t,f in outgoing: ox[f].append(t)
    shared = set(ix) & set(ox)
    # Directionality: egress audio must precede a matching incoming frame.
    causal = sum(any(0 <= ti-to <= 2 for ti in ix[f] for to in ox[f]) for f in shared)
    ratio = causal / max(len(ix),len(ox))
    if causal >= 12 and ratio >= .60:
        return {"distinct_matches":causal,"overlap":round(ratio,3),
                "input_frames":len(incoming),"output_frames":len(outgoing)}

def pairs(flows):
    group = collections.defaultdict(lambda: [[],[]])
    for k,v in flows.items():
        if len(v) >= 60: group[k[:2]][k[2]=="out"].append((k,v))
    for (ip,operator),(incoming,outgoing) in group.items():
        for ik,iv in incoming:
            for ok,ov in outgoing:
                if ik[3] == ok[3]: continue
                match = evidence(iv,ov)
                if match: yield ik,ok,match

def wire(sid):
    return "0x"+sid.to_bytes(2,"little").hex()

def apply_block(ik,ok):
    ip=str(ipaddress.IPv4Address(ik[0]))
    data = ("add element inet "+TABLE+" ingress { "+ip+" . "+str(ik[3])+
            " . "+wire(ik[4])+" timeout 5m }\n"+
            "add element inet "+TABLE+" egress { "+ip+" . "+str(ok[3])+
            " . "+wire(ok[4])+" timeout 5m }\n")
    nft("-f","-",data=data)

def selftest():
    base=[(100+i*.02,hashlib.blake2s(str(i).encode(),digest_size=8).digest()) for i in range(120)]
    echoed=[(t+.1,h) for t,h in base]
    a=("192.0.2.1","TEST1   YSF","in",40000,29830)
    b=("192.0.2.1","TEST1   YSF","out",40001,43301)
    assert len(list(pairs({a:echoed,b:base}))) == 1
    assert not list(pairs({a:echoed,b[:3]+(40000,b[4]):base}))
    assert not list(pairs({a:echoed,("192.0.2.2",)+b[1:]:base}))
    assert not list(pairs({a:echoed,(b[0],"TEST2",*b[2:]):base}))
    silence=[(t,b"silence") for t,_ in base]
    assert not evidence(silence,silence)
    assert not evidence([(t-3,h) for t,h in base],base)
    assert wire(29830)=="0x8674" and wire(43301)=="0x25a9"
    d=bytearray(100); d[:4]=b"0001"; d[31:43]=b"TEST1   YSF "; d[43:45]=(29830).to_bytes(2,"little")
    p=bytearray(20); p[0]=0x45; p[9]=17
    p[12:16]=socket.inet_aton("192.0.2.1"); p[16:20]=socket.inet_aton("192.0.2.2")
    packet=b"\x00"*12+b"\x08\x00"+p+struct.pack("!HHHH",40000,30051,108,0)+d
    assert decode(packet,1,"192.0.2.2")[0]==a
    assert decode(packet,1,"192.0.2.3") is None
    print("SELFTEST PASS")

def main():
    global STOP
    p=argparse.ArgumentParser()
    p.add_argument("--self-test",action="store_true")
    p.add_argument("--interface")
    p.add_argument("--local-ip")
    p.add_argument("--deadline",type=float)
    p.add_argument("--nodes",default="/var/log/xlxd.xml")
    p.add_argument("--state-dir",default="/var/lib/xlx026-dcs-feedback-guard")
    args=p.parse_args()
    if args.self_test: selftest(); return
    if not all((args.interface,args.local_ip,args.deadline)): p.error("interface, local-ip and deadline required")
    args.local_ip=str(ipaddress.IPv4Address(args.local_ip))
    os.umask(0o027)
    root=Path(args.state_dir); root.mkdir(mode=0o750,parents=True,exist_ok=True)
    counts={"frames":0,"blocks":0,"unconfirmed":0,"errors":0}
    # A restart keeps the same absolute deadline and cumulative counters.
    try:
        previous=json.loads((root/"status.json").read_text())
        if previous.get("deadline")==args.deadline:
            for key in counts: counts[key]=int(previous.get(key,0))
    except (OSError,ValueError,TypeError): pass
    def event(kind,**fields):
        record=dict(time=time.strftime("%Y-%m-%dT%H:%M:%S%z"),event=kind,**fields)
        # Keep at most two bounded event files.
        log=root/"events.jsonl"
        if log.exists() and log.stat().st_size>2_000_000:
            log.replace(root/"events.previous.jsonl")
        with log.open("a") as f: f.write(json.dumps(record,ensure_ascii=True)+"\n")
        print(json.dumps(record),flush=True)
    def status(state):
        obj=dict(state=state,deadline=args.deadline,updated=time.time(),**counts)
        tmp=root/"status.tmp"; tmp.write_text(json.dumps(obj)+"\n"); tmp.replace(root/"status.json")
    def stop(*_): 
        global STOP
        STOP=True
    signal.signal(signal.SIGTERM,stop); signal.signal(signal.SIGINT,stop)
    proc=None; owned=False; final="interrupted"
    try:
        ensure_table(); owned=True
        if time.time()>=args.deadline:
            final="completed"; return
        proc=subprocess.Popen(["tcpdump","-n","-i",args.interface,"-U","-s","192","-w","-",FILTER],
                              stdout=subprocess.PIPE,bufsize=0)
        flows={}; cooldown={}; buf=bytearray(); endian=None; link=None; divisor=1e6
        next_check=next_status=0
        event("started",deadline=args.deadline); status("running")
        while not STOP and time.time()<args.deadline:
            ready,_,_=select.select([proc.stdout],[],[],1)
            if ready:
                chunk=os.read(proc.stdout.fileno(),65536)
                if not chunk: raise RuntimeError("tcpdump exited")
                buf.extend(chunk)
                if endian is None and len(buf)>=24:
                    magic=bytes(buf[:4])
                    endian={b"\xd4\xc3\xb2\xa1":"<",b"\xa1\xb2\xc3\xd4":">",
                            b"\x4d\x3c\xb2\xa1":"<",b"\xa1\xb2\x3c\x4d":">"}.get(magic)
                    if not endian: raise RuntimeError("unknown pcap magic")
                    if magic in (b"\x4d\x3c\xb2\xa1",b"\xa1\xb2\x3c\x4d"): divisor=1e9
                    link=struct.unpack_from(endian+"I",buf,20)[0]&0xffff
                    if link not in (1,113,276): raise RuntimeError("unsupported pcap linktype")
                    del buf[:24]
                while endian and len(buf)>=16:
                    sec,frac,size,_=struct.unpack_from(endian+"IIII",buf,0)
                    if size>192: raise RuntimeError("invalid pcap record")
                    if len(buf)<16+size: break
                    decoded=decode(bytes(buf[16:16+size]),link,args.local_ip)
                    del buf[:16+size]
                    if decoded:
                        key,h=decoded; counts["frames"]+=1
                        if key not in flows:
                            if len(flows)>=512: continue
                            flows[key]=collections.deque(maxlen=256)
                        flows[key].append((sec+frac/divisor,h))
            now=time.time()
            if now>=next_check:
                next_check=now+1
                for k,v in list(flows.items()):
                    while v and v[0][0]<now-WINDOW: v.popleft()
                    if not v: del flows[k]
                cooldown={k:v for k,v in cooldown.items() if v>now}
                for ik,ok,match in pairs(flows):
                    key=(ik,ok)
                    if key in cooldown: continue
                    duplicates=peer_duplicates(args.nodes,ik[0])
                    if not duplicates:
                        counts["unconfirmed"]+=1; cooldown[key]=now+30
                        event("unconfirmed",operator=ik[1],**match); continue
                    try:
                        apply_block(ik,ok)
                        counts["blocks"]+=1; cooldown[key]=now+TIMEOUT
                        event("blocked",operator=ik[1],gateway=duplicates[0][0],
                              module=duplicates[0][1],remote=ik[0],input_port=ik[3],
                              output_port=ok[3],input_sid=ik[4],output_sid=ok[4],
                              timeout_seconds=TIMEOUT,**match)
                        status("running")
                    except (OSError,subprocess.SubprocessError) as err:
                        counts["errors"]+=1; cooldown[key]=now+10
                        event("block_failed",error=str(err))
            if now>=next_status:
                next_status=now+60; status("running")
                if proc.poll() is not None: raise RuntimeError("tcpdump exited")
        if time.time()>=args.deadline: final="completed"
    except Exception as err:
        final="failed"; counts["errors"]+=1; event("error",error=str(err)); raise
    finally:
        if proc is not None:
            proc.terminate()
            try: proc.wait(timeout=3)
            except subprocess.TimeoutExpired: proc.kill(); proc.wait()
        if owned:
            result=nft("delete","table","inet",TABLE,check=False)
            if result.returncode:
                counts["errors"]+=1; event("cleanup_failed",error=result.stderr.strip())
        event("stopped",state=final,**counts); status(final)

if __name__=="__main__":
    main()
