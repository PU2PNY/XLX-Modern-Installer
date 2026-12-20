from pathlib import Path
import sys
p,q=map(Path,sys.argv[1:])
s=p.read_text(); h=q.read_text()
def rep(t,a,b):
    assert t.count(a)==1,(a[:100],t.count(a))
    return t.replace(a,b)
s=rep(s,'    wires_markers = (','''    vd1_supported = b"/etc/xlx-modern/ysf-vd1.conf" in blob
    try:
        vd1_enabled = vd1_supported and Path("/etc/xlx-modern/ysf-vd1.conf").read_bytes() in (b"1", b"1\\n")
    except OSError:
        vd1_enabled = False

    wires_markers = (''')
s=rep(s,'            "vw_supported": vw_supported,','            "vw_supported": vw_supported,\n            "vd1_supported": vd1_supported,\n            "vd1_native": vd1_enabled,')
s=rep(s,'"protocol":"YSF/C4FM","feature":"VD Mode 1 (observação)",\n            "supported":False,"configured":False,','"protocol":"YSF/C4FM","feature":"VD Mode 1 (YSF nativo)",\n            "supported":bool((ysf.get("voice",{}) or {}).get("vd1_supported",False)),\n            "configured":bool(ysf.get("listener",False) and (ysf.get("voice",{}) or {}).get("vd1_native",False)),')
s=rep(s,"· DW genérico não habilitado", "· VD1 {'habilitado' if ysf.get('voice',{}).get('vd1_native') else 'não habilitado'} · DW genérico não habilitado")
h=rep(h,'''<tr><td>VD Mode 1</td><td class="warn">OBSERVAÇÃO</td><td>Recepção passiva; encaminhamento de voz VD1 ainda não implementado · observado <?=h((string)($hvd1['frames']??0))?> frames</td></tr>''','''<tr><td>VD Mode 1</td><td class="<?=($hy['voice']['vd1_native']??false)?'ok':'warn'?>"><?=($hy['voice']['vd1_native']??false)?'ATIVO (YSF)':(($hy['voice']['vd1_supported']??false)?'DESATIVADO':'OBSERVAÇÃO')?></td><td><?=($hy['voice']['vd1_native']??false)?'VD1 nativo somente entre clientes YSF do mesmo módulo; validação de rádio pendente':'Recepção passiva; encaminhamento VD1 não habilitado'?> · observado (acumulado) <?=h((string)($hvd1['frames']??0))?> frames</td></tr>''')
p.write_text(s);q.write_text(h)
