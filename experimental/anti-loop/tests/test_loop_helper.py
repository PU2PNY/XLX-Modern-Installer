#!/usr/bin/env python3
import json, pathlib, subprocess, tempfile, time
src=pathlib.Path(__file__).resolve().parents[1]/"admin/xlx026-loop-block-helper.py"
with tempfile.TemporaryDirectory() as d:
    root=pathlib.Path(d)
    code=src.read_text().replace('BASE="/run/xlxd-tx-pause"',f'BASE="{root}"')
    helper=root/"helper.py";helper.write_text(code)
    expiry=int(time.time())+240
    (root/"rapid-loop-active-detail").write_text(f"PY1MBY C 6 {expiry}\nPY2ABC A 7 {expiry}\nPY3XYZ B 4 {expiry}\n")
    data=json.loads(subprocess.run(["python3",str(helper),"status"],capture_output=True,text=True,check=True).stdout)
    assert len(data["active"])==2
    assert data["active"][0]["protocol_name"]=="DMR MMDVM"
    assert data["active"][0]["reason"].startswith("4 TX consecutivos")
    assert data["active"][0]["started_at"]==expiry-300
    rel=subprocess.run(["python3",str(helper),"release","PY1MBY","C","6"],capture_output=True,text=True,check=True)
    assert json.loads(rel.stdout)["requested"] is True
    data=json.loads(subprocess.run(["python3",str(helper),"status"],capture_output=True,text=True,check=True).stdout)
    assert next(x for x in data["active"] if x["callsign"]=="PY1MBY")["release_requested"] is True
    assert subprocess.run(["python3",str(helper),"release","bad!","C","6"],capture_output=True).returncode==64
    assert subprocess.run(["python3",str(helper),"release","PY3XYZ","B","4"],capture_output=True).returncode==64
print("LOOP_HELPER_TESTS_PASS")
