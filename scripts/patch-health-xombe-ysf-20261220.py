from pathlib import Path
import sys
p,q=map(Path,sys.argv[1:3])
s=p.read_text(); h=q.read_text()
def rep(t,a,b,n=1):
    assert t.count(a)==n,(a[:100],t.count(a),n)
    return t.replace(a,b)
s=rep(s,'def parse_unified_voice(minutes=15):','def parse_legacy_unified_voice(minutes=15):')
s=rep(s,'def protocol_activity(minutes=15):', '''def voice_backend():
    active=[unit for unit in ("xlx-softambe.service","xlx-unified-voice.service") if systemd_active(unit)]
    return active[0] if len(active)==1 else ("conflict" if active else "inactive")


def parse_xombe_packets(raw):
    result={"streams_open":0,"streams_close":0,"frames":0,"failures":0,"bad":0,"concealed":0,"muted":0,"severe_streams":0,"routes":{},"samples":0}
    for line in raw.splitlines():
        if re.search(r"^Stream Open from ",line):
            result["streams_open"]+=1
        if re.search(r"^Stream \\d+ closed\\s*$",line):
            result["streams_close"]+=1
        m=re.search(r"^\\s*(\\d+) of (\\d+) packets lost\\s*$",line)
        if m:
            lost,total=map(int,m.groups())
            if total>0 and 0<=lost<=total:
                result["samples"]+=1
                result["frames"]+=total
                result["failures"]+=lost
    for key in ("bad_ratio","concealed_ratio","muted_ratio"):
        result[key]=0.0
    result["failure_ratio"]=result["failures"]/result["frames"] if result["frames"] else 0.0
    result["metric_kind"]="packets"
    result["version"]="XOMBE_PACKET_HEALTH_V1"
    return result


def parse_unified_voice(minutes=15):
    unit=voice_backend()
    if unit=="xlx-unified-voice.service":
        result=parse_legacy_unified_voice(minutes)
        result["samples"]=result["streams_close"] if result["frames"] else 0
        result["metric_kind"]="codec_frames"
    else:
        result=parse_xombe_packets(recent_journal(unit,minutes) if unit=="xlx-softambe.service" else "")
    result["backend"]=unit
    result["service_active"]=unit in ("xlx-softambe.service","xlx-unified-voice.service")
    return result


def protocol_activity(minutes=15):''')
s=rep(s,'        "stream": r"stream|header",','        "stream": r"stream|header",\n        "streams_open": r"Opening stream on module",\n        "streams_close": r"Closing stream of module",')
s=rep(s,'service_active = systemd_active("xlx-unified-voice.service")','service_active = bool(transcoder.get("service_active",False))')
s=rep(s,'cross_state, cross_label = "ok", "OK"','cross_state, cross_label = "ok", ("OK" if frames else "ATIVO; SEM AMOSTRAS")')
s=rep(s,'            "service_active": service_active,\n            "frames": frames,','            "service_active": service_active,\n            "backend": transcoder.get("backend"),\n            "metric_kind": transcoder.get("metric_kind"),\n            "frames": frames,')
s=rep(s,'voice_active = systemd_active(\n        "xlx-unified-voice.service"\n    )','voice_active = bool(voice.get("service_active",False))',2)
s=rep(s,'''        (
            "Transcoder Unified Voice",
            "xlx-unified-voice.service",
        ),
''','')
s=rep(s,'''    checks["transcoder_runtime"] = {''','''    checks["transcoder_runtime"] = {''')
a=s.index('        "detail": (\n            "ativo; sem streams recentes"',s.index('checks["transcoder_runtime"]'))
b=s.index('\n    }\n',a)
s=s[:a]+'''        "detail": (
            f"{voice['backend']}; "
            + ("sem amostras recentes" if not voice["frames"] else
               f"pacotes={voice['frames']} perdidos={voice['failures']} taxa={voice['failure_ratio']:.2%}"
               if voice["metric_kind"]=="packets" else
               f"frames={voice['frames']} falhas={voice['failure_ratio']:.2%} bad={voice['bad_ratio']:.2%}")
        ),'''+s[b:]
s=rep(s,'        "YSF_WIRESX": {','''        "YSF_VW_FR": {
            "protocol":"YSF/C4FM","feature":"Voz VW / Voice FR (YSF nativo)",
            "supported":bool((ysf.get("voice",{}) or {}).get("vw_supported",False)),
            "configured":bool(ysf.get("listener",False) and (ysf.get("voice",{}) or {}).get("vw_voice_fr",False)),
            "observed":int(((yobs.get("3",{}) or {}).get("frames",0) or 0))>0,
            "validated":None,
        },
        "YSF_VD1": {
            "protocol":"YSF/C4FM","feature":"VD Mode 1 (observação)",
            "supported":False,"configured":False,
            "observed":int(((yobs.get("0",{}) or {}).get("frames",0) or 0))>0,
            "validated":None,
        },
        "YSF_DW_FR": {
            "protocol":"YSF/C4FM","feature":"DW / Data FR genérico",
            "supported":False,"configured":False,
            "observed":int(((yobs.get("1",{}) or {}).get("frames",0) or 0))>0,
            "validated":None,
        },
        "YSF_DGID": {
            "protocol":"YSF/C4FM","feature":"DG-ID (mapeamento)",
            "supported":bool((ysf.get("dg_id",{}) or {}).get("supported",False)),
            "configured":bool(ysf.get("listener",False)),
            "observed":None,"validated":None,
        },
        "YSF_WIRESX": {''')
s=rep(s,'''            "observed":int(((yobs.get("1",{}) or {}).get("frames",0) or 0))>0,
            "validated":bool((ysf.get("wires_x",{}) or {}).get("supported",False) and ysf.get("listener",False)),''','''            "observed":None,
            "validated":None,''')
s=rep(s,'''            "configured":bool(ysf.get("listener",False)),
            "observed":None,
            "validated":None,''','''            "configured":bool(ysf.get("listener",False) and (ysf.get("wires_x",{}) or {}).get("supported",False)),
            "observed":None,
            "validated":None,''')
h=rep(h,'CrossMode / Peer</span>','CrossMode / Interlink</span>')
h=rep(h,"CrossMode frames <?=h((string)($hcross['frames']??0))?>", "<?=h((string)($hcross['backend']??'—'))?> · <?=($hcross['metric_kind']??'')==='packets'?'pacotes':'frames'?> <?=h((string)($hcross['frames']??'—'))?>")
a=h.index('<div class="health-card"><span class="muted">Transcoder V2')
b=h.index('</div></div>',a)+len('</div></div>')
h=h[:a]+'''<div class="health-card"><span class="muted">Transcoder</span><strong class="<?=(!($ht['service_active']??false)||($ht['degraded']??false))?'health-status-warn':'health-status-ok'?>"><?=!($ht['service_active']??false)?'INATIVO / CONFLITO':(($ht['degraded']??false)?'ATENÇÃO':(!empty($ht['samples'])?'OK':'ATIVO; SEM AMOSTRAS'))?></strong><div class="health-meta"><?=h((string)($ht['backend']??'—'))?> · <?php if(($ht['metric_kind']??'')==='packets'):?>pacotes <?=h((string)($ht['frames']??0))?> · perda <?=!empty($ht['samples'])?h(number_format(100*(float)($ht['failure_ratio']??0),2,',','.')).'%':'não medida'?><?php else:?>frames <?=h((string)($ht['frames']??0))?> · bad <?=!empty($ht['samples'])?h(number_format(100*(float)($ht['bad_ratio']??0),2,',','.')).'%':'não medido'?><?php endif;?> · últimos 15 min</div></div>'''+h[b:]
h=rep(h,'· DN/VD2 ativo</div></div>',"· DN/VD2 ativo · VW <?=($hy['voice']['vw_voice_fr']??false)?'habilitado':'não habilitado'?></div></div>")
h=rep(h,'Atividade 15 min</span>','Eventos 15 min</span>')
h=rep(h,"($ht['streams_open']??0)","($ha['streams_open']??'—')")
h=rep(h,"($ht['streams_close']??0)","($ha['streams_close']??'—')")
h=rep(h,'abertos / fechados nos últimos 15 minutos','abertos / fechados no XLXD nos últimos 15 minutos')
h=rep(h,"<?=($cm[$ck]??false)?'SIM':'NÃO'?>","<?=!isset($cm[$ck])?'NÃO MEDIDO':($cm[$ck]?'SIM':'NÃO')?>")
h=rep(h,'Chave na página Início · somente YSF/VW, sem conversão entre protocolos · observado','Chave na página Início · somente YSF/VW, sem conversão entre protocolos · áudio RF pendente de confirmação · observado (acumulado)')
p.write_text(s); q.write_text(h)
