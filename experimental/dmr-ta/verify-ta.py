from pathlib import Path
import importlib.util,sys
p=Path(sys.argv[1])
s=importlib.util.spec_from_file_location('monitor',sys.argv[2]); m=importlib.util.module_from_spec(s); s.loader.exec_module(m)
def frames(name):
 b=(p/name).read_bytes(); assert len(b)==332*55,(name,len(b));return [b[i:i+55] for i in range(0,len(b),55)]
def dec(fs):
 ret=[]
 for i in range(1,len(fs)-1,6):
  e=m.Embedded()
  for j,lcss in enumerate((1,3,3,2),1):
   r=e.add(fs[i+j][20:53],lcss)
  assert r is not None, i
  ret.append(r)
 return ret
for call,mod in [('PU2TST','C'),('PU2AAAA','C'),('PU2AAAA','B')]:
 name=call+mod
 a=frames(name+'.base');b=frames(name+'.off');c=frames(name+'.on')
 assert a==b, name+' disabled differs from baseline'
 assert a[0]==c[0] and a[-1]==c[-1]
 for i,(u,v) in enumerate(zip(a,c)):
  assert u[:33]==v[:33] and (u[33]&0xf0)==(v[33]&0xf0) and (u[39]&15)==(v[39]&15) and u[40:]==v[40:], (name,i,'voice/metadata altered')
 if mod!='C':
  assert a==c; continue
 lc=dec(c)
 ta=m.TalkerAlias(); alltext=[]; seq=[]
 for i,v in enumerate(lc):
  expected=0 if i%2==0 else (4 if len(call)<=6 or i%4==1 else 5)
  assert v['flco']==expected,(i,v,expected)
  seq.append(v['flco'])
  if expected:
   text=ta.add(expected-4,v['raw'][2:9])
   if text: alltext.append(text)
  else: assert v['raw'][:6]==bytes([0,0,0,0,0,9]) and int.from_bytes(v['raw'][6:9],'big')==7246001
 assert call in alltext and set(alltext)=={call},(call,alltext)
 print(name,'PASS: normal/alias LC, decoded callsign, 330 voice bursts, header/EOT and voice bits identical')
print('TA PASS: flag off and other module byte-identical')
