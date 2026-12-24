# XLX026 — AUDIO-001 / AUDIO-002 (2026-12-23)

## Escopo
- DMR ingress: global_natural_dmr=0 ativa o classificador adaptativo existente. Não é ganho fixo. Só outliers são processados.
- YSF→DMR: ganho AMBE+2 de +1,0 dB passa a 0 dB. DMR→YSF permanece -0,4 dB.
- Não alterar YSF nativo/VW, D-STAR, XOMBE/SoftAMBE, Helix, Nginx/PHP-FPM ou dashboard.

## Evidência PROD
- DMR: serviço ativo; VU real rms_dbfs=-19.5, peak_dbfs=-10.9, level=high, mode=processed; amostra de journal sem parse_errors.
- XLXD: SHA candidato 269161910ebc18d79aaf536f9df0b1bd0bfee97e0668e1e2b47fc77d40e3d0d3; API Live ok=true; listeners UDP principais presentes.
- Testes de rádio e aceitação do operador ainda pendentes.

## Recuperação
Consultar docs/RECOVERY.md, seções AUDIO-001 e AUDIO-002. Backups privados ficam exclusivamente em /opt/xlx026-backups/.
