# PROJECT_RELEASE_STATUS — fotografia atual

Atualizado em: 2026-12-25

## Repositório
- Branch padrão: `main`. Versão declarada: **1.5.0**.
- O histórico anterior (laboratórios, evidências e componentes exclusivos do XLX026) está no branch `archive/pre-1.5.0`.
- Detalhes operacionais e de segurança do servidor XLX026 não são publicados aqui.

## Evidência da versão 1.5.0
| Nível | Situação |
|---|---|
| SW | `tests/run-all.sh` |
| ENV | instalação limpa real em Debian 12 descartável, nos 6 idiomas (`.github/workflows/clean-install.yml`) |
| PROD | o painel XLX026 usa o mesmo módulo de certificados |
| HW/RF | pendente em refletores diferentes do XLX026 |

## Pendências conhecidas
- Validação em rádio do núcleo protegido fora do XLX026.
- Pull requests antigos devem ser revistos um a um; não mesclar em bloco.


## Referência XLX026 — hotfix CORE-006 (2026-12-30)

- DOC: investigação #183; patch candidato versionado separadamente, não integrado automaticamente ao instalador público 1.5.0.
- ENV: reproduzido no core anterior (collision=1/master=1/reopened=1); candidato rejeita collision/master, promove a entrada legítima uma vez e não a reabre. Variantes DExtra, D-Star G3, YSF, DMR e módulo E: PASS. Teste sintético de tráfego inicial foi inconclusivo.
- PROD: backup e ensaio de restauração por SHA-256 PASS. Primeira promoção reverteu porque o gate de portas incluía sockets UDP efêmeros; processo original e portas fixas foram revalidados. Segunda promoção com gate corrigido: PID/hash do binário candidato verificado, 14 portas fixas presentes e serviços XLXD, SoftAMBE, Nginx, PHP-FPM e Live Core ativos; HTTP painel 200; reconexões observadas. Primeira amostra pós-deploy não continha TX de voz; HW, áudio real e estabilidade prolongada permanecem pendentes. A versão pública 1.5.0 e sua release não são alteradas por esse hotfix.


## Referência XLX026 — CORE-007 (2026-12-30, segundo incidente)

- PROD: confirmado loop por duas sessões DCS do mesmo gateway (mesmo callsign completo/IP/módulo, portas diferentes); captura passiva de 4 s: 201 pacotes entrando, 200 saindo, 13/13 fingerprints AMBE iguais. Contenção temporária de voz nos endpoints exatos, depois removida; outras transmissões continuaram abrindo/fechando.
- ENV: DCS wire fixture isolada reproduziu 160 pacotes devolvidos ao alias e duplicação do egress anterior; candidato 0 retorno e uma única cópia, gateway distinto no mesmo IP recebeu voz. 3 ACK e ciclo normal em ambos.
- PROD: backup/ensaio por hash PASS; implantado SHA-256 `44baff677dfc8590d3cb117ac242e06ca14d2ae54d07d5f307cffdd8630e2bc6` (base anterior `f42169ae489ae71ebec6e2aad2a2024c6727d70c2622d2bd3be9544e4599702c`); PID/hash, 14 portas fixas, serviços, HTTP 200, reconexões YSF/DCS/DExtra/P25/NXDN e cleanup da tabela temporária PASS. Na primeira amostra após a troca, ainda não houve TX. HW, áudio real e soak seguem pendentes. Sem mudança em ganhos ou transcoder.


## Referência XLX026 — OPS-008 (2026-12-30)

- PROD: houve reincidência após CORE-007 com SID remapeado. Fluxos de portas distintas e mesma identidade tinham 122 fingerprints AMBE comuns; não equivale a prova de defeito específico do novo core.
- SW: autoteste de detecção e negativos, parsing e ordem dos bytes do SID PASS. PROD: contenção dedicada por IP/porta/SID; na inicialização, supervisor detectou nova reincidência com 74 fingerprints distintos comuns, 72,5% de sobreposição causal e aplicou bloqueio de cinco minutos sem reiniciar XLXD. Serviço iniciado às 20:43:29 (UTC−3), prazo até 20:43:29 de 31/12. Sem publicação de IPs, indicativos ou áudio real. Soak, encerramento, regressão RF e causa definitiva continuam pendentes. Serviço transitório não sobrevive reboot do host; entradas de firewall expiram em cinco minutos.
