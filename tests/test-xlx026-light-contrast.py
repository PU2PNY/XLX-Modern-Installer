#!/usr/bin/env python3
"""Static contract for production-specific V5 light theme overlay."""
from pathlib import Path
import hashlib,re
root=Path(__file__).resolve().parents[1]
css=(root/'production/xlx026/theme/xlx026-theme-contrast-v5.css').read_bytes()
assert hashlib.sha256(css).hexdigest()=='47d21492a17c89da77033e79e5b8c4851b8b1cd57fec2fccc364c6992ccfc6c8'
s=re.sub(r'/\*.*?\*/','',css.decode(),flags=re.S)
assert s.count('{')==s.count('}')
assert not re.search(r'@import|url\s*\(|expression\s*\(|javascript:',s,re.I)
for sel,decl in re.findall(r'([^{}]+)\{([^{}]*)\}',s):
    assert 'html[data-theme="light"]' in sel,sel
    for item in decl.split(';'):
        if not item.strip(): continue
        prop=item.split(':',1)[0].strip()
        assert prop in {'color','-webkit-text-fill-color','background','border-color','border-left-color','box-shadow','text-shadow','text-decoration','text-decoration-color','text-underline-offset','font-weight','opacity'},prop
for selector in ['.access-strip','.menu-toggle','.home-history','.connected-table','.module-access-table','.reflectors-table','.lookup-table','.rv2-display','.simulado-native','.tx-vu-readout','.mtr-metric']:
    assert selector in s,selector
def lum(h):
    rgb=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    rgb=[x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in rgb]
    return sum(x*y for x,y in zip(rgb,[.2126,.7152,.0722]))
for fg,bg in [('172d3c','f4f8fa'),('172d3c','eaf2f6'),('405b69','f4f8fa'),('075577','eaf2f6'),('0b6945','e2f5e9'),('a41c37','fff0f2'),('755000','fff3d5'),('ffffff','07536d'),('ffffff','116341'),('513b0e','fff4d9')]:
    lt,dk=sorted((lum(fg),lum(bg)),reverse=True)
    assert (lt+.05)/(dk+.05)>=4.5,(fg,bg)
print('PASS: V5 integrity, light-only selectors, presentation properties, key surfaces, reference contrast pairs >=4.5:1')
