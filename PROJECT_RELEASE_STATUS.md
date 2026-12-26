# PROJECT_RELEASE_STATUS — fotografia atual

Atualizado em: 2026-12-25

## Repositório
- Repositório: `PU2PNY/XLX-Modern-Installer`
- Branch padrão: `main`
- Baseline funcional/runtime confirmado em `main` antes deste follow-up documental: `15a1612a720bbab4882bf1b56f4584301a2ec16b`
- Commit funcional: “Add optional Helix PCM bridge with bounded legacy fallback (#65)”
- O tip corrente de `main` deve ser confirmado diretamente no GitHub; este documento não tenta auto-referenciar o SHA do commit que o atualiza.
- `VERSION`: **1.4.6**
- README: **Current release v1.4.6**
- Última GitHub Release observada: **v1.2.14** (2026-09-10)
- Estado: permanece divergência confirmada entre a versão declarada no branch e a última GitHub Release publicada.

## Atualização corrente — idiomas do painel (2026-12-25)
- Branch `fix/i18n-idiomas-20261225`; base `9e1f1ca`; VERSION 1.4.6. Requisito UI-008, teste TEST-078.
- SW PASS. PROD: não promovido (somente instalador).

## Atualização corrente — multi-TX no Ao Vivo (2026-11-16)
- Branch `fix/live-multi-tx-layout-20261116`, PR #105; base `ee9f6670bc41d3d024793e758f72cccc29855c9c`, VERSION 1.4.6.
- Requisitos/decisão/teste: UI-017, DEC-2026-11-16-023 e TEST-059.
- SW/CI: XLX Modern Installer CI #830 PASS; Debian 12 runtime gate #433 PASS; Production parity regression #216 PASS; Stream identity regression #469 PASS.
- ENV WartyWallaby: fixture visual sintética 1–5 cards PASS; desktop 1920×824: cinco cards, duas colunas de 589 px, três linhas, zero interseções e sem overflow horizontal; mobile 390×844: uma coluna, zero interseções e sem overflow.
- PROD: ainda não promovido nesta atualização. Leitura somente confirmou drift local em `index.php`, `assets/app.js` e `assets/mtr.js`; a promoção requer patch cirúrgico e backup/rollback hash-exato, sem substituição integral desses arquivos.

## Estado funcional documentado
Evidência `DOC`:
- instalação Debian 12 x86_64;
- XLXD core e Echo opcional;
- **Nginx + PHP-FPM** como stack web principal;
- dashboard multiprotocolo;
- RadioID/callsign com overrides persistentes;
- CallingHome;
- APRS/D-PRS nativo;
- certificados nativos com HMAC;
- observabilidade;
- Admin privado;
- backups preventivos e rollback por componente quando aplicável;
- suíte de testes e múltiplos workflows de regressão.

## Baseline de produção
Evidência `OPERATOR` em 2026-09-21:
- operador declarou servidor XLX026 e tela ativa “perfeitos”.

Limite: este documento não converte o relato em evidência técnica `PROD`.

## CI do estado Helix mesclado
No head final da PR #65, `9fb4d6906bfe2f699b7c09d6ada47cdcf72d53fc`, concluíram com sucesso:
- XLX Modern Installer CI;
- Debian 12 runtime gate;
- Stream identity regression.

A PR foi então mesclada por squash em `main` como `15a1612a720bbab4882bf1b56f4584301a2ec16b`. No instante desta atualização ainda não havia execução separada de Actions registrada para o SHA do squash; portanto a evidência de CI pertence ao head final da PR, não deve ser reclassificada como CI do commit de merge.

Classificação: `SW/CI`. Isso **não** equivale a validação `ENV`, `HW` ou `PROD`.

## Correção Ranking — 2026-10-01
- Diagnóstico PROD somente leitura antes da mudança: o banco persistente permaneceu íntegro após 00:00; foram observadas 56.182 transmissões armazenadas e 7.822 TX na janela de 7 dias, enquanto Hoje/Mês reiniciaram por serem períodos civis.
- PR #67 mesclado em `main` como `5ce83b70d085bc1f3d0ecbac2f1e52c214fdafc1`.
- Gates do head final da PR: XLX Modern Installer CI, Debian 12 runtime gate, Production parity regression, Stream identity regression e Classic installer regression = PASS.
- PROD XLX026: backup criado em `/opt/xlx026-backups/RANKING_ROLLOVER_20261001_001741`; somente `ranking-v2-view.php` e `xlx026-ranking-v2.py` foram substituídos; nenhum restart do XLXD.
- API PROD passou a emitir `version: 3`, período `year` e metadado `year_complete`; a página pública `/ranking` respondeu HTTP 200 e expôs o botão ANUAL.
- O histórico anual disponível em PROD é parcial: `source_start=2026-07-29 11:05:41 -03`, portanto janeiro–julho não são inventados nem marcados como cobertura completa.
- O comportamento exato da próxima virada de 23:59→00:00 está coberto por SW/CI, mas ainda não foi reobservado em PROD após este deploy.

## Correção Conectados — em validação 2026-10-01
- Diagnóstico PROD somente leitura: o endpoint/status refletia diretamente os `NODE` do XML do XLXD. Em uma amostra dinâmica foram vistos 125 rows públicos, mas apenas 105 chaves canônicas distintas por indicativo+sufixo+protocolo+módulo; 20 linhas eram duplicações distribuídas em 10 grupos, concentradas no módulo C.
- Exemplo observado: um único indicativo C4FM/YSF acumulou 12 `NODE` simultâneos com mesma identidade/sufixo/protocolo/módulo durante reconexões.
- Branch: `feature/connected-real-dedupe-v1-20261001`, baseada em `c10b21870829d0da2d072b86b805ecdeb6ee4f9f`.
- Estratégia: contagem/lista pública usa sessão canônica mais recentemente ativa; a lista bruta continua sendo usada internamente para correlação de TX/endpoint.
- WartyWallaby: teste específico PASS; `tests/run-all.sh` concluiu `failures=0` no mesmo código funcional; no head documental seguinte, teste específico + governança + PHP lint também PASS. CI do head final e deploy PROD ainda estão pendentes neste registro.
- Nenhuma alteração de XLXD, DMR/YSF/D-Star, xuvd/Helix ou áudio faz parte desta correção.

## Conectados — validação PROD 2026-10-01
- PR #72 foi mesclada no `main` em `a7ab1ab45ee62639e9f1e80e363d126703fbdd27`; quatro workflows GitHub Actions passaram. O follow-up de alias PR #73 também passou os quatro workflows e foi mesclado em `c1045a22efbb9c6f6a476504efb0680b308f0436`. WartyWallaby executou `tests/run-all.sh` no head funcional do follow-up com `failures=0`.
- Antes do deploy, o XLX026 mostrou drift controlado entre os PHPs de produção e o dashboard genérico versionado. Por isso **não** houve substituição integral dos arquivos: a correção foi aplicada cirurgicamente sobre os PHPs ativos, preservando IA/RadioID locais.
- Backup local root-only criado em `/opt/xlx026-backups/CONNECTED_DEDUPE_20261001_184450`; cópia de restore testada antes da mudança.
- Primeira validação PROD encontrou 107 linhas e ainda 1 grupo duplicado: `PY1ARF` era normalizado pelo alias RadioID para `PY1SGA` somente após a primeira canonicalização. A falha foi registrada e corrigida, sem esconder o resultado.
- Segunda correção aplica o alias à cópia pública **antes** da canonicalização; a lista bruta continua em `active_and_history()`.
- PROD final: `connected_count=106`, 106 linhas, **0 grupos duplicados / 0 linhas extras** pela chave indicativo+sufixo+protocolo+módulo. Conexões distintas por protocolo/módulo permaneceram visíveis.
- `/conectados`, `/api/live.php` e `/api/helix-status.php`: HTTP 200. XLXD permaneceu PID 1093634 e xuvd PID 3729899; Helix permaneceu `shadow`. Nenhum restart de XLXD/xuvd, nenhuma alteração de protocolo/áudio.

## Conectados — nós DExtra internos corrigidos 2026-10-01
- Evidência PROD antes da mudança: o XML continha cinco `NODE` DExtra para o mesmo indicativo do operador, nos módulos A, B, C, D e E. Todos usavam o mesmo endereço configurado no `ExecStart` do próprio XLXD, tinham `Via`/`Peer` vazios e `LastHeardTime` igual ao instante de criação de 2026-09-23.
- Dry-run sobre o JSON real de produção: 89 linhas públicas → 84 após o filtro; para o indicativo afetado, 7 linhas → 2. As cinco removidas eram exatamente os nós DExtra internos; D-STAR/DCS e C4FM/YSF reais permaneceram.
- PR #75 passou `XLX Modern Installer CI`, `Debian 12 runtime gate`, `Production parity regression` e `Stream identity regression` no head `a272f12f85eb6f2ccb13c618cedc14bc0c93a993`, e foi mesclada em `main` como `1495c190bb4ed1647f86b4be8acca3576f690870`.
- WartyWallaby: teste específico de Conectados, PHP lint e governança PASS. A suíte completa local encontrou a falha preexistente/ambiental `mock CallingHome server did not start`; o teste CallingHome executado isoladamente PASS. Não classificar a suíte local completa como PASS.
- Backup PROD root-only: `/opt/xlx026-backups/CONNECTED_SELF_DEXTRA_20261001_225743`; cópia de restore validada antes do deploy.
- PROD após deploy: `connected_count=84`, 84 linhas, 0 grupos duplicados e 0 nós DExtra do endereço do próprio XLXD na lista pública. O indicativo afetado ficou com 2 conexões legítimas distintas: D-STAR/DCS módulo D e C4FM/YSF módulo C.
- `/conectados`, `/api/live.php` e `/api/helix-status.php`: HTTP 200. XLXD permaneceu PID 1093634 e xuvd PID 3729899; Helix permaneceu `shadow`. Nenhum restart de XLXD/xuvd e nenhuma alteração de áudio/protocolo.

## Correções recentes confirmadas no main
- PR #55: timeout FastCGI de 30 s limitado à rota privada do Admin; público permanece em 15 s.
- PR #57: botão de informações nas 24h somente para gateway diferente do indicativo e confirmado como repetidor.
- PR #65: Helix PCM Bridge V1 experimental mesclado com `off` padrão, deadline total 1..5 ms, fail-open e bloqueios de produção explícitos.

## Drift de governança corrigido em 2026-09-28
O `main` passou a conter os documentos canônicos e a regressão documental que protege Nginx + PHP-FPM como stack autoritativa. Não usar documentação histórica de Apache/dry-run como estado atual.

## Próxima sequência segura
1. manter `process` bloqueado até resolver a repetibilidade sob contenção e completar áudio real/soak/rollback;
2. não habilitar `shadow` em produção antes do soak de 24 h, gates de IP aplicáveis, restore completo e procedimento de mudança;
3. reconciliar `VERSION`/README 1.4.6 com GitHub Releases em fluxo separado;
4. executar nova instalação limpa em VPS Debian 12 descartável quando for validar release geral;
5. não alterar produção saudável sem necessidade comprovada.

## Trabalho isolado — Passive Transmission Analyzer V1
Branch: `feature/passive-transmission-analyzer-v1-20260930`.

Escopo:
- observação passiva do transporte YSF/UDP;
- continuidade conservadora do contador de rede;
- jitter/inter-arrival;
- sessões concorrentes e reconexões;
- estado local limitado e log apenas de anomalias;
- sem alteração do caminho de áudio, XLXD ou transcoding.

Estado: SW + ENV validados e deploy PROD do serviço passivo validado no XLX026 em 2026-09-30. `tests/test-transmission-analyzer.sh`: 7/7 PASS; `tests/run-all.sh`: failures=0. Em ENV, o serviço real com CAP_NET_RAW capturou YSF sintético enviado por segunda VPS e detectou corretamente uma lacuna 11→14/~300 ms. Em PROD, o serviço permaneceu ativo com ~10 MB, recebeu mais de 1.500 YSFP reais, não abriu listener UDP adicional e o PID do XLXD permaneceu 1093634 antes/depois do deploy. O analisador detectou automaticamente PS7JAP com `concurrent_endpoints` e `endpoint_count=2`, confirmando a detecção de sessões concorrentes em tráfego real. Não houve YSFD/voz real durante a janela curta de validação PROD; a análise de continuidade dos frames de voz permanece comprovada em ENV, não promovida por inferência.

## Helix PCM Bridge V1 — integrado como experimental
Branch de origem: `feature/helix-pcm-fallback-v1-20260930`.
PR #65 mesclada em `main` por squash em `15a1612a720bbab4882bf1b56f4584301a2ec16b`. O merge apenas versiona o código experimental; não habilita Helix no áudio de produção.

Objetivo:
- preservar compatibilidade de rádio legado DMR/YSF/D-Star;
- manter AMBE/AMBE+2 no backend legado externo ao núcleo Helix;
- fornecer PCM ao Helix por socket Unix local;
- modo `off` como padrão;
- modo `shadow` sem comitar áudio retornado;
- modo `process` somente após gate adicional;
- timeout/falha do Helix mantém PCM original e caminho legado.

Evidência atual: DOC/SW/ENV registrada abaixo. Não promove áudio de produção. O transcoder `xuvd` ativo do XLX026 foi identificado como backend local em `127.0.0.1:10100`; nenhuma substituição/restart de produção foi executada durante esta etapa.

### Evidência ENV — Helix PCM Bridge V1 (2026-09-30)

WartyWallaby:
- contrato C++/Unix socket: PASS;
- Helix daemon self-test: PASS;
- transcoder experimental compilado com OP25 `71abcd0ead32f86f51615ea6cc8a6a4dba4c949a`;
- `off`, Helix ausente e `shadow`: saída bit-idêntica, SHA-256 `0927cfff2bb8dfd6076ba6912ba9a96eef57284afd4df77e2436e9657521074f`;
- `shadow`: 40/40 observações, zero fallback, zero falha de codec;
- `process`: 40/40 respostas Helix em execução single-stream, zero fallback, saída diferente do baseline como esperado;
- Helix ausente em `process`: 1 tentativa falhou de forma limitada, o stream foi fixado em legado e 40/40 frames continuaram entregues;
- dois streams intercalados: 60/60 frames entregues; um stream permaneceu Helix 30/30, o outro teve um timeout e passou de forma segura ao legado;
- HXP1 direto, 2.000 frames: p50 0,085 ms; p95 0,319 ms; p99 0,817 ms; p99,9 1,750 ms; máximo 3,653 ms; 0 acima de 5 ms.

Classificação: `SW/ENV PASS` para contrato, shadow, fail-open e continuidade multi-stream. `process` continua **não autorizado em PROD** até áudio real/soak/rollback e reconciliação da proveniência do transcoder ativo.

Proveniência histórica recuperada em backup: o trabalho do transcoder de 2026-09-08 preserva `boatbod/op25@28f2c40645deca3f8c2d529d27d0df2555ed287a`, o source `xuvd.cpp` atual (SHA-256 `2327548067...bfea5c`) e uma cópia byte-idêntica do binário PROD atual (SHA-256 `4b72dfc7...e58069`). O log de instalação prova que esse binário foi obtido por um patch binário único de 1 byte no predecessor `50ac33df...cec15`, alterando o limite FEC 3→4. Porém o rebuild limpo preservado daquela mesma investigação gera SHA-256 `cc163930...a475d0`, não o ELF ativo. Portanto a cadeia histórica foi identificada, mas a reprodução byte a byte por compilação ainda não foi comprovada; o binário de produção não foi substituído nem reiniciado.

### Equivalência contra xuvd PROD — ENV com corpus PROD (2026-09-30)

Sem alterar produção, o binário PROD exato foi copiado para WartyWallaby e comparado ao bridge compilado com a árvore histórica `boatbod/op25@28f2c40645deca3f8c2d529d27d0df2555ed287a`.

Corpus sintético determinístico:
- AMBE+2→D-Star módulo A: bit-idêntico;
- AMBE+2→D-Star módulo C: bit-idêntico;
- D-Star→AMBE+2 módulo A: bit-idêntico;
- D-Star→AMBE+2 módulo C: bit-idêntico;
- `shadow` também foi bit-idêntico nos quatro caminhos e entregou 560/560 observações ao Helix.

Corpus derivado de produção:
- captura passiva de 90 s no loopback XLXD↔xuvd: 1.947 pacotes, 0 drops;
- três sessões reais AMBE+2→D-Star: 828 frames;
- xuvd PROD, candidate `off` e candidate `shadow` produziram o mesmo SHA-256 de saída `f64ebcfebfe59aeba9404a174f2c95eef000303f41e43a8c3b7562b8cf62a470`;
- Helix recebeu 828/828 frames em `shadow`, com 0 falhas do transcoder.

Classificação: PASS em ENV para equivalência comportamental do caminho legado no corpus testado. Os pacotes de origem vieram de PROD, mas o replay/comparação ocorreu em ENV; não promover para PROD por inferência.

### Continuação validada — deadline total e fail-open (2026-09-30)
- Helix main confirmado em e80969d58d0ecf0f4bd55bbc7fae85311c0176d2 (PR #1 já mesclada).
- XLX base desta continuação: `1c137e200fb7ea64d5e6e83a6d279b6f49c55cca`; PR #65 posteriormente mesclada em `main` como `15a1612a720bbab4882bf1b56f4584301a2ec16b`.
- Instrução do operador reconciliada: teto 5 ms; deadline única inclui connect/write/read. Não renovar prazo em fragmentos; socket não bloqueante.
- 11 cenários adversariais + backlog cheio preservam PCM; header incompleto/inválido ou flags desconhecidos não comitam saída.
- Helix: governança/patent gate, fmt, clippy -D warnings, workspace tests, release build e daemon self-test PASS em ENV.
- XLX: tests/run-all.sh terminou failures=0; contrato/deadline específicos PASS.
- Equivalência contra ELF PROD exato: quatro caminhos em off/shadow bit-idênticos.
- E2E de sete sessões: off/absent/shadow/shadow-kill bit-idênticos; process 40/40; queda no frame 20 preserva entrega 40/40; dois streams 40/40 Helix cada, sem falhas de codec.
- PCM baixo/alto isolado versus intercalado: idêntico por stream; 600 IDs novos aceitos sem crescimento RSS no teste curto (1252 KiB).
- Restore do binário em ENV PASS, incluindo quatro caminhos após restore; unit/config/serviço de produção não restaurados/testados.
- Produção somente inspecionada: XLXD 1093634 e xuvd 1107847, ELF xuvd 4b72dfc7...e58069 preservado.
- Falhas de execução desta continuação: timeout operacional de um comando curto durante compilação concorrente; uma resposta de despacho background expirou, mas o build iniciou e foi verificado; primeiro harness E2E rejeitou o banner de copyright OP25 em stderr. Harness corrigido para preservar o log e verificar erro/exit code/frames. Nenhuma dessas falhas foi tratada como falha DSP.
- Retorno 127 anterior: cargo ausente no PATH do agente/root e Rust instalado em /root/.cargo/bin, hipótese compatível confirmada no contexto atual. O comando exato da execução antiga não pode ser reconstruído pela saída resumida; não alegar causa definitiva sem trace.
- Shadow PROD não habilitado: ainda faltam soak 24h, gates de IP aplicáveis, restore completo e janela/procedimento de troca sem regressão. Process e PU2PNY-OS permanecem bloqueados.

Evidência sanitizada reproduzível: [Helix PCM bridge ENV](docs/evidence/helix-pcm-bridge-20260930.json). Apenas métricas/hashes de corpus sintético; nenhum áudio, PCAP ou segredo de produção.

### Execução adicional do wrapper — limitação de process registrada
O script completo test-e2e-lab.sh passou seus critérios de continuidade/fail-open. Porém, no multi-TX dessa execução adicional, stream 1 teve helix_ok=4 e helix_fallback=1, stream 2 helix_ok=5 e helix_fallback=1; cada um entregou 40/40 frames, sem falhas de codec. Isso difere das duas execuções anteriores com Helix 40/40 em ambos. Não escolher apenas o melhor run: a confiabilidade de processamento sob contenção permanece PARCIAL, e disputa de CPU/scheduling é hipótese a investigar. A latência do wrapper é round-trip incluindo codec/IPC/scheduling, não latência isolada Helix. Soak/áudio/PROD continuam bloqueados. O prazo 5 ms não será aumentado para mascarar a falha.
Evidência adicional: [wrapper ENV](docs/evidence/helix-pcm-bridge-wrapper-20260930.json).

### Repetibilidade multi-TX após o gate final da PR #65
Três repetições controladas adicionais na WartyWallaby mantiveram 40/40 frames por stream e zero falha de codec, mas cada stream acionou uma vez o fallback sticky em momentos variáveis: 35/34, 2/28 e 18/14 respostas Helix antes do fallback. Isso confirma que a continuidade/fail-open está PASS, porém a confiabilidade de `process` sob contenção permanece PARCIAL. O teto de 5 ms não foi aumentado. Scheduling/contenção continua hipótese, não causa raiz provada. Nenhuma alteração foi feita em produção.

Evidência sanitizada: [repetibilidade multi-TX](docs/evidence/helix-pcm-bridge-repeatability-20260930.json).

## Helix shadow PROD — 2026-10-01
Por autorização explícita do operador, o XLX026 recebeu a integração Helix em **`shadow` somente**; `process` continua bloqueado. Antes da troca, o xuvd ativo foi revalidado no hash conhecido-bom `4b72dfc7a26697a3e315fba8c8d22435996d8e67c3112e2f343a65b4c6e58069`. O rollback completo de binário + unit + configuração + serviço foi executado com sucesso em ENV/WartyWallaby.

PROD inicial: o XLXD permaneceu no PID 1093634 e não foi reiniciado. O xuvd candidate tem SHA-256 `559f580b5edf58883eb81293d8fbdc044e13eff9ca4dc6437e6b16014f75a243`; `helix-voice-shadow.service` usa socket Unix datagram local `0660` com identidade dedicada. Foram observados streams reais de 18, 108 e 72 frames com `helix_ok` igual ao total de frames, `helix_fallback=0` e `failures=0`. Isso é evidência PROD inicial de `shadow`, não valida `process` e não substitui o soak de 24 h ainda pendente.

Foi instalado monitor técnico separado do hot path. Ele coleta somente estado de serviços/socket/hash/RSS/counters; a OpenAI recebe somente telemetria agregada em intervalo limitado (15 min ou transição de anomalia), nunca áudio/voz/indicativo. O dashboard expõe estado sanitizado por endpoint dedicado e mostra `HELIX • MONITORANDO` no box Ao Vivo quando `shadow` está pronto. A primeira análise remota retornou estado OK. `process` permanece bloqueado.

## Stereo Tool — fundação LAB 2026-10-02
Branch: `feature/stereotool-lab-foundation-v1-20261002`, criada a partir de `main` em `377f5e4bea0d311657d5df1258724aecc2b4efbf`.

Escopo implantado na branch:
- `experimental/stereotool/artifact_validator.py` para inspeção estática, sem carregar/rodar a biblioteca;
- quarentena segura de ZIP com rejeição de traversal, symlink e special file;
- SHA-256, ELF64, arquitetura, GLIBC e símbolos de identidade;
- `xlx-stereotoold.service.example` como referência hardening `AF_UNIX`-only, não instalada;
- mock sintético e teste de regressão sem artifact proprietário;
- arquitetura/gates em `docs/STEREOTOOL_INTEGRATION.md`;
- invariantes ST-001…ST-010 e testes TEST-030/031.

Evidência ENV na WartyWallaby: `python3 -m py_compile`, `bash -n` e `tests/test-stereotool-foundation.sh` PASS. O teste aceitou mock `.so` válido como `READY_FOR_SANDBOX` e rejeitou biblioteca sem símbolos, ZIP traversal e ZIP symlink. Nenhuma biblioteca/CLI Stereo Tool real foi encontrada/fornecida no laboratório e nenhum artifact proprietário foi versionado.

Classificação: `SW/ENV PASS` somente para a fundação estática/mock. `TEST-031` permanece PENDENTE para artifact/SDK reais, licença/autorização escrita, sandbox load, PCM inventory, contextos por stream, latência/CPU/RAM, shadow, delay-matched fail-open, chaos, canário e rollback.

**Produção XLX026 não foi modificada nesta etapa.** Nenhum serviço Stereo Tool foi criado/habilitado, nenhum `xlxd`/`xuvd` foi reiniciado e `PROCESS` Stereo Tool permanece proibido.

## TX Turn Guard V1 — ativo no XLX026 (2026-10-04)
- PR #78, branch `feature/tx-reentry-cooldown-v1-20261004`. Código funcional e13f4e1a95ac8064688763017761601fea149e0f: três workflows CI PASS (37235697443, 37235697453, 37235697534).
- Base ativa recuperada: PP5PK/xlxd e69f2dc + TOT180 da PR54. Rebuild exato c0283b7f6c7644b84284140ecaa20e7643bd60a99b961a8f099f9fea19976441; fonte divergente em /usr/src não utilizada.
- ENV Warty: build completo -j1 PASS; C++ lifecycle guard/TOT PASS; encoders/decoders + admissão real de classes DCS/YSF/DMR com A/B/A, bloqueio, terceiro, EOT, timeout e TOT PASS. Dados sintéticos, sem alegar teste RF.
- ENV: restauração de ELF/unit/ambiente/restart em serviço systemd com rede privada PASS; baseline final hash exato e variável guard removida. WebSocket/snapshot de espera/expiry/terceiro/dado inválido PASS.
- UI: fixture explicitamente fictícia PASS em desktop e box350px; contagem7s e remoção no expiry/terceiro. Componente e versão nova de app.js conferidos no painel real. Captura [teste visual](docs/evidence/tx-turn-wait-ui-20261004.jpg).
- PROD promovido em 2026-10-04 21:36:13 UTC, após janela sem TX. XLXD PID655997/hash9dce43475fed2fa464e8b76f1363167827b5cb80e33981523d2e701ea3d0b9f0; 13 listeners confirmados, variáveis guard1/trigger2000/cooldown7000/reset60000 e estado local no tmpfs.
- Live Core V2 hash83977c221a327a6d39d7fd12a6aa1170274b3fa71de367934ce8fd87601099ed, WebSocket entrega espera local; fallback SSE e box TX instalados. Nginx/PHP mantidos.
- Transcoder PID3729899 e Helix shadow PID3716236 preservados. Serviços sem reinício automático (NRestarts0). Reconexões reais observadas em DCS, YSF e DMR; contagem pública recuperou96 estações na amostra dinâmica.
- Canário inicial: quatro streams abertos e três encerrados, zero loop; três estatísticas ambed com 0 de1224, 0 de986 e 0 de198 pacotes em timeout. Um stream ainda ativo na amostra. Rotas ao-vivo, live-v2/snapshot, live.php e helix-status.php HTTP200. Não equivale a escuta de áudio/RF/soak.
- Backup root-only `/opt/xlx026-backups/TX_TURN_WAIT_20261004_2120`, manifest SHA256, rollback.py e deploy-result.json. Duas tentativas foram revertidas automaticamente por falhas do verificador (checagem antes do carregamento das bases; comparação sem remover newline do status). Baseline exato e todas as portas foram reconfirmados antes da promoção final. Não ocultar essas reversões como deploys bem-sucedidos.
- Observador local/timer ativos e modelo explicitamente configurado reutilizando a configuração existente; silêncio confirmado com zero eventos e nenhuma análise remota. Não houve gasto por aviso/PTT. Limites: resumo novo/diferente, mínimo900s entre tentativas inclusive erro, máximo120 tokens, no máximo4096 eventos; nunca voz/identidade para IA.
- PENDENTE: primeira dupla/cooldown real observada em PROD, chamada real da API deste recurso, RF multiprotocolo/interlink e soak prolongado. Política padrão do instalador continua OFF; ativação explícita somente nesta instância autorizada.
- Evidência sanitizada [resultado](docs/evidence/tx-turn-guard-production-20261004.json) e [procedimento](experimental/tx-turn-guard/PRODUCTION-20261004.md).

O bloqueio de conectividade de Warty às20:43 UTC foi superado após reconexão; o build antigo divergente não foi promovido. O timeout anterior permanece histórico, não resultado final.

## YSF VW — ativo no XLX026 em 2026-10-23
- PR #88, branch `feature/ysf-vw-native-lab-20261023`, base `56a8591c9f3504805136be64bfcbf48e98fbeb46`; VERSION continua 1.4.6.
- Baseline ativo reproduzido bit-idêntico: `9dce43475fed2fa464e8b76f1363167827b5cb80e33981523d2e701ea3d0b9f0`. Candidato VW: `3991b040573ff7522af69148c97f768d0b468b716212bf7b8e047fca1c6cc410`.
- ENV PASS: roteador real e UDP header/voz/EOT bit-idênticos; chave/arquivo inválido, hot-disable, origem/módulo/peer, DN EOT, VW TOT e ausência de transcoder; regressão guard e DCS/YSF/DMR admit/EOT/timeout/TOT.
- ENV PASS: baseline → candidato → restauração em serviços com rede/arquivos temporários isolados, 13 listeners em cada estágio. A tentativa inicial do harness usou Type=simple; corrigida para Type=forking e repetida com sucesso.
- CI do primeiro head `0703f0d2490813417db4bd651a4d34eb6ce35f6c`: Installer CI, Debian 12 runtime gate e Stream identity regression PASS. Atualizações documentais posteriores têm seus próprios checks.
- PROD: instalação em janela sem TX, PID1197741, 13 listeners, rotas HTTP200, clientes reconectados e chave ON. Transcoder/Helix não reiniciados. Teste do helper como www-data OFF→ON preservou PID; três regras sudo exatas, sem terminal arbitrário. Duas aberturas/fechamentos observados e zero assinaturas fatais no canário inicial; NRestarts0.
- Backup root-only `/opt/xlx026-backups/VW_ENABLE_20261023`, manifesto e rollback.py; fixture de restauração dos cinco arquivos privados originais PASS. Uma espera inicial foi interrompida antes de qualquer mutação para corrigir a verificação de reconexões: o snapshot Live não fornece connected_count; o gate usa o XML atualizado. Sem rollback de produção nesta implantação.
- PENDENTE: escuta de áudio VW com rádios reais, validação visual autenticada do novo controle e soak prolongado. VW não é convertido para DN/DMR/D-Star; usar DN para conversas multiprotocolo.
- Evidência sanitizada: [resultado](docs/evidence/ysf-vw-20261023.json). Nenhum segredo, áudio, backup ou sessão foi versionado.

- Diagnóstico operacional atualizado para refletir o marcador do núcleo e a chave: `voice.vw_voice_fr=true`, `vw_supported=true`, `crossmode_safe.vw_voice_fr=false`. Função de leitura/sintaxe PASS; reiniciado somente o monitor de saúde para carregar essa correção, sem segundo restart do XLXD.

## 2026-10-27 — Supervisão IA limitada, candidato

Base canônica main 9a55d5701348312dcdd170ec911065b9d2e68941, VERSION1.4.6. Checkout legado /usr/src/XLX-Modern-Installer está detached em 454bd431 e não representa automaticamente o runtime. Não atualizar nem promover esse checkout.

Diagnóstico PROD: xlx-ai-monitor falhas intermitentes e timeout de leitura de 8s reproduzido, intercalado com HTTP200 usando a mesma chave; sem prova de chave inválida. Monitor existente testa /models, não analisa servidor. Monitores Helix/Turn Guard consultivos são separados.

Candidato: observability/ai-supervisor, instalação opt-in. 7 testes SW/ENV isolado PASS, PHP/Node em cópia PASS, Python compile/systemd verify PASS. Análise real em staging retornou texto completo sobre serviços/recursos agregados. Não houve mutação dos serviços monitorados durante esse teste. Ações sintéticas não são incidentes reais. Deploy/soak serão registrados separadamente.

### Ativação PROD — 2026-10-27 18:49 BRT

- Backup root-only: `/opt/xlx026-backups/AI_SUPERVISION_20261027_184844`; os 3 arquivos anteriores foram restaurados em fixture e hashes conferidos. Novos paths ausentes registrados; rollback.py privado restaura arquivos e remove novos componentes, sem restart do rádio. Restore real de serviço em PROD não executado.
- Monitor corrigido API HTTP200, error_code vazio; supervisor concluiu análise remota real e publicou ai_last_analysis_at=1793137747. Oito serviços active, eventos de recuperação vazios.
- Timers ativos, ambas execuções Result=success/ExecMainStatus=0. Ciclo seguinte atualizou telemetria sem repetir probe saudável ou análise externa; timestamps remotos preservados.
- Endpoint público /api/status.php HTTP200 expôs supervisor sanitizado; JS HTTP200 incluiu integração e removeu rótulo enganoso reconectando.
- Chrome: screenshot durante TX real PU2PNY em C4FM/YSF confirmou indicador IA supervisionando, 95 conectados, Helix monitorando e histórico preenchido. Isso comprova apresentação/atividade observada, não qualidade RF/áudio.
- XLXD PID1197741 e xuvd PID3946342 preservados antes/depois. Nenhuma ação de recuperação foi necessária; recuperação de incidente real e soak longo permanecem pendentes.
- CI no código 78365759: validate, regression, debian12-runtime e duas execuções supervision concluídas success. Níveis SW/CI, ENV isolado e PROD específicos permanecem separados.

## 2026-10-27 — Ícone de leitura do indicador IA

Base main 6b8ee70da82665db572f54c031abf5e6b299fc24, VERSION1.4.6. Troca cirúrgica de barra por SVG/CSS, sem mudança de status/IA/protocolo. Código em observability/ai-supervisor/integrate-reading-icon.py e ai-reading-icon.css. Backup root-only /opt/xlx026-backups/AI_READING_ICON_20261027_190122: originais/cópias restauradas e hashes conferidos; restaurar somente assets/app.js e assets/ai-monitor-v1.css, sem restart. Node syntax/Python compile PASS; PIDs XLXD1197741/xuvd3946342 preservados. Browser em /ao-vivo confirmou página/histórico e console sem erro, mas esteve em standby na primeira amostra, sem ícone TX visível. Visual/movimento real e mobile permanecem pendentes até observados.

## SoftAMBE PP5PK — compatibilidade LAB, 2026-11-03
**DOC:** analisado PP5PK/XLX-SoftAMBE_Installer@eff7972 e PP5PK/xlxd@f10f91b: patch de 65 arquivos/~14.892 linhas adicionadas para D-STAR↔DMR/YSF, não DSP direto de DMR↔YSF DN; controle ambed e xuvd compartilham UDP 10100; upstream usa Apache, enquanto este instalador usa Nginx/PHP-FPM. Issue #92 e branch research/softambe-compat-lab-20261103 documentam decisão.
**SW:** teste local offline de contrato test-softambe-lab-only.sh executado com PASS; CI da PR e build remoto ainda não confirmados.
**ENV:** não houve build/execução no laboratório; WartyWallaby SentinelX indisponível.
**HW:** rádio real não testado.
**PROD:** nenhum XLXD/xuvd/Helix/serviço alterado para este estudo. Consulta pontual do agente SentinelX do XLX026 retornou connection_lost, sem prova de parada de serviços; não realizar operação insegura.
Sem tag/release nova, sem inclusão no instalador principal e sem autorização de runtime.

## SoftAMBE PP5PK — PROD técnico ativado em 2026-11-03 (substitui o estado LAB anterior)
- Decisão OPERATOR: migração in-place em produção sem WartyWallaby, com aceitação de interrupção e rollback. Autorização não converte testes SW no host em ENV/HW.
- Fontes pinadas eff7972/f10f91b, patch blob dca3f9, build isolado SW PASS em host PROD, binário implantado SHA256 59cbb5, config PP5PK com 3 pares, EQ=0 (OFF).
- Backup \`/opt/xlx026-backups/SOFTAMBE_PRE_SWITCH_20261103_191457Z\`, SHA256 c694c402..., extração/compare PASS; rollback executado de fato após primeiro start falho por permissões, restaurou xuvd e Helix sem reiniciar XLXD; correção 0755 e segunda ativação PASS.
- PROD: SoftAMBE PID7092 active/enabled, xuvd inactive/disabled, Helix shadow e monitor timer inactive/disabled, XLXD PID1298 preservado, UDP 127.0.0.1:10100 e AMBEDPONG PASS, streams reais e 0 timeouts em amostras de 211/221/96/90 quadros, 3 endpoints web HTTP200. Registros técnicos, não certificado de áudio HW.
- **PENDENTE:** escuta RF, qualidade de áudio, regressão de chamadas de vários protocolos, soak prolongado e teste de desastre global. O efeito em DMR↔YSF DN **não é comprovado e não decorre diretamente do SoftAMBE**. Veja \`experimental/softambe/PRODUCTION-20261103.md\`.
- Sem atualização de \`main\`, tag/release ou habilitação do SoftAMBE no \`install.sh\` por esta observação; a evidência inicial foi feita em branch e PR de mudança controlada.

### Continuação — testes no XLX026 PROD sem laboratório (2026-11-03)
OPERATOR reiterou que os testes restantes são **exclusivamente na produção XLX026**. Observação passiva posterior: 23 aberturas e 23 fechamentos de vocoder; 22 registros de contador internamente consistentes com 4 eventos de timeout em 10.389 frames enviados; um registro reportou 2/1 e foi excluído do quociente. Esses contadores não são taxa comprovada de perda de áudio: o código-fonte disponível no host descreve sinais informativos de resposta lenta; paridade do fonte antigo com o ELF atual não comprovada; maior máximo de latência reportada 103ms. Sem erros no log do SoftAMBE nem timeout de keepalive do transcoder na janela amostrada. Quatro URLs públicas HTTP200; serviços XLXD/SoftAMBE e PIDs preservados, xuvd/Helix desativados, backup SHA íntegro. Classificar como PROD técnico limitado, não aprovação RF/acústica. A/B com rádios, investigação do contador anômalo e soak continuam pendentes; não projetar testes em WartyWallaby nesta rodada.

## Reversão da migração SoftAMBE — 2026-11-03
**Estado operacional mais recente nesta documentação:** o operador **rejeitou** o áudio SoftAMBE no fluxo D-STAR⇄DMR como “horrível” (OPERATOR). A troca de codec em produção registrada acima **foi revertida**. Não interpretar qualquer seção anterior afirmando SoftAMBE “active” como estado atual.

- PROD: backup privado \`/opt/xlx026-backups/SOFTAMBE_PRE_SWITCH_20261103_191457Z\` teve SHA256/TAR PASS; script \`ROLLBACK.sh --apply\` executado.
- PROD: SoftAMBE inactive/disabled; xuvd active/enabled PID31974 e Helix shadow active/enabled PID31954; XLXD continua active PID1298 sem restart; xuvd SHA256 \`d3ea28efb76ff61f615a5613bc5475b08b9a94a3085f638d470e70a8d21e1884\`; core SHA256 \`3991b040573ff7522af69148c97f768d0b468b716212bf7b8e047fca1c6cc410\`.
- **Diferença intencional versus pre-switch:** \`xlx-unified-voice.service\` foi habilitado para boot; o backup tinha o serviço disabled e a primeira reinicialização antes da migração o deixou inactive. Necessário para não perder transcoding no próximo reboot. Sem alteração no binário.
- PROD: UDP 127.0.0.1:10100 no xuvd. Log mostrou 1 stream real \`codec=2→1\`, 201 frames, zero \`failures\`; 3 páginas HTTP200. Sem prova de audiofilia pós-rollback, que depende de escuta OPERATOR.
- Não reinstalar SoftAMBE nem mesclar sua execução no instalador sem nova decisão, hipótese técnica comprovada e aceite de áudio. Preservar fontes, PR #93 histórico, Issue #92 e backup root-only para auditoria; SoftAMBE runtime desabilitado.

## mbelib upstream — auditoria sem alteração de runtime (2026-11-03)
**DOC:** upstream szechyjs/mbelib 1.3.0 @9a04ed5 (último commit 2019-05-29), licença ISC e aviso sobre patente; a interface pública inclui decodificação e síntese mas não equivale ao encoder/OP25 estendido usado no xuvd.
**PROD somente leitura:** XLXD e xuvd ativos; SoftAMBE desativado. Executável xuvd SHA d3ea28ef... contém símbolos \`mbe_initMbeParms\`, \`mbe_dequantizeAmbe2400Parms\`, \`mbe_synthesizeSpeech\` e relacionados; \`readelf\` não mostra libmbe.so como biblioteca dinâmica. Isso não comprova igualdade bit-a-bit com upstream.
**SW/HW:** sem build novo, comparação de amostras nem intervenção em áudio. Nenhum serviço ou arquivo da VPS alterado por esta auditoria. Decisão DEC-2026-11-03-021, requisito MBELIB-001..003, TEST-055 e issue #95. Preservado transcoder restaurado.

## Painel — idiomas, gateway desconhecido e selo Helix (2026-11-09)
- Escopo restrito a `dashboard/` (JS/PHP do painel, catálogos i18n e builder) e testes; nenhum componente de XLXD, áudio, rede ou systemd foi alterado.
- Evidência `SW`: TEST-056 e TEST-057 PASS localmente; `tests/run-all.sh` sem novas falhas (as duas falhas locais restantes — `rsync` e `sqlite3` ausentes no ambiente de análise — ocorrem igualmente no `main`).
- Pendente: CI no PR, validação visual ENV/PROD em navegador real (desktop e celular) em cada idioma, medição de CPU durante TX com o selo Helix.


## 2026-11-26 — Xombe v3 (canary)
O estado de 2026-11-03 é histórico. PROD: xombe via AMBED ativo com override volátil; XLXD preservado. SoftAMBE unit disabled/active, unified enabled/inactive: reboot não garante mesmo backend. Evidências, receita e limites em `experimental/xombe/README.md`, Issue #115, TEST-061. Sem promoção de release; instalação integral e aceite RF v3 pendentes.

## Xombe V4 — 2026-11-26
Operador autorizou adoção. V3 foi retirado após falha de direção do ganho e 8/88 testes; V2 foi temporariamente restaurado. V4 corrigido: ganho por stream apenas D-STAR→AMBE+2; 88/88 CTest PASS, 100 frames UDP isolados PASS. PROD: V4 ativo e habilitado no boot; XLXD não reiniciado; backup privado. Escuta RF V4 pendente. Receita e rollback em `experimental/xombe/README.md`.

## Sincronização do XLX026 — 2026-11-27

- OPERATOR: Dario confirmou funcionamento do XLX026 com aprovações de usuários. PROD por inspeção somente leitura: XLXD ativo, hash `3991b040573ff7522af69148c97f768d0b468b716212bf7b8e047fca1c6cc410`. Xombe V9 ativo e habilitado no boot, hash `f59ddbbc4d9e9851d01fd6ea79c2d082780702fd2f0f7a70e1065da3614f5f24`; serviço de voz alternativo inativo e desabilitado.
- ENV: recompilação limpa de XLXD (perfil XLX026) e Xombe V9 no WartyWallaby reproduziu os dois hashes do runtime PROD. Teste C++ do TX Turn Guard e 88 testes CTest do Xombe passaram. A árvore de trabalho `/usr/src/xlxd` em PROD é divergente. A proveniência do core ativo segue a receita TOT180/Turn Guard/VW já registrada.
- DOC: instalador permanece na versão declarada 1.4.6; última tag publicada observada `v1.2.14`. Candidato à atualização do GitHub. Nenhuma implantação em produção faz parte desta rodada.
- Recuperação do Ao Vivo: código e dependências fixadas do Live Core V2 e código do Live Hub preservados em `runtime/`. Os dois componentes exigem rotas e arquivos auxiliares da instância para o teste integral.

## Ranking V2 — compatibilidade com journal XLXD (2026-12-03)

- A inspeção PROD confirmou que o timer `xlx026-ranking-v2.timer` está ativo e executa o serviço `oneshot` a cada 2 minutos. O estado `inactive/dead` do serviço após uma execução concluída é normal; o timer permanece em `active/waiting`.
- Causa DOC/PROD: o coletor reconhecia somente `Opening stream ... for client CALLSIGN ... with sid`. O XLXD passou a registrar `Opening stream ... for CALLSIGN / PROTOCOL on ... with sid`; o coletor continuou saindo com código 0, mas deixou de inserir as transmissões novas.
- O banco SQLite e o JSON persistente continuam presentes. A API pública respondeu com versão 3 e estatísticas históricas, porém Hoje e Este mês estavam zerados apesar de aberturas reais no journal.
- A correção em branch mantém compatibilidade com os dois formatos, ignora somente o token de sufixo separado por espaço e preserva o esquema, IDs idempotentes, banco, API e visual.
- O journal de fechamento atual informa somente o módulo, sem SID. A inspeção encontrou sobreposição de aberturas no módulo C em parte do histórico de 30/11–02/12; não atribuir durações históricas por suposição. A recuperação deve priorizar períodos em que a correlação por módulo é inequívoca.
- SW: quatro fixtures do parser passaram em WartyWallaby. CI no head `cdb5c612` da PR #123: Installer CI, Debian 12 runtime gate, Production parity e Stream identity = PASS (4/4). PROD somente leitura: a fonte candidata reconheceu e correlacionou 607 pares concluídos no journal de 03/12; nenhum arquivo, banco ou serviço foi alterado. Backup, catch-up e deploy continuam pendentes.

### 2026-12-06 — DMR-PAUSE-001

SW: replay de limites de tempo, SIDs duplicados, expiração, tentativas sem renovação, outro indicativo e contagem 05:00 → 04:59 → status anterior em Chromium. ENV WartyWallaby: a compilação do perfil anterior reproduziu o SHA de produção `e613d000…`; candidato `b8a06ee58b7aaa53a7f274f38daadad8187b21656216e2b30a9c2544c4012e19`. Em rede isolada, o XLXD recusou nova abertura e entrada tardia para a estação em pausa, manteve a conexão e entregou um pacote DMR ao ouvinte por UDP. Outro operador na mesma conexão, DCS e YSF abriram streams.

**PROD — ativação 2026-12-06:**
- PR #127 incorporada à `main` no commit `af03037a3063531108d6177ef907982d8dafb520`.
- Backup root-only criado antes da mudança; cópia dos arquivos restaurada em diretório temporário e comparada por SHA-256: PASS. Isso não equivale a restore completo do serviço.
- Binário candidato instalado: SHA-256 `b8a06ee58b7aaa53a7f274f38daadad8187b21656216e2b30a9c2544c4012e19`; PID XLXD `39323 → 150133`.
- Processo em execução confirmou `XLX_DMR_TX_PAUSE=1`; `/run/xlxd-tx-pause` criado com modo `0755`.
- Dashboard de produção atualizado cirurgicamente em `api/status.php` e `assets/app.js`. PHP lint e `node --check` passaram; a API pública respondeu HTTP 200 com `dmr_tx_pauses={}`. O HTML publica a URL versionada de `app.js` via `asset_version()`.
- Inventário estabilizado confirmou 13/13 portas UDP esperadas, API saudável, 108 conexões e `transmission=null` nos módulos A–E na última consulta. O processo `ambed-xombe-v13` foi observado escutando em `127.0.0.1:10100`; este deploy não alterou nem reiniciou o transcoder.
- A primeira leitura de sockets logo após o restart ocorreu cedo demais e indicou portas ausentes; a leitura após estabilização confirmou 13/13. A tentativa inicial de rollback com `cp -a` diretamente sobre o ELF em execução retornou `ETXTBSY` e não restaurou arquivos. Nenhum rollback foi aplicado; o `ROLLBACK.sh` privado foi corrigido para cópia temporária + substituição atômica e passou em `bash -n`.

**Limites:** `dmr_tx_pauses` permaneceu vazio durante a verificação; nenhum bloqueio real foi observado em rádio no PROD. HW: teste com rádio DMR real, estação efetivamente pausada e escuta durante os cinco minutos permanece PENDENTE. Restore completo do serviço também permanece PENDENTE.

## Investigação TOT180 — 2026-12-08

### Produção observada (PROD, somente leitura)
- Serviço: `xlxd.service`, ativo; MainPID **455636**; início **2026-12-07 12:06:43 -03**.
- Executável efetivo: `/xlxd/xlxd`.
- SHA-256 do executável em execução: `35a80151e14bf1d38dfdf1b783a4ff352c7c7340ac4ebe5b560d191cc9637cc6`.
- A árvore-fonte de referência em `/var/tmp/xlx026-xombe-v13-ysf-merge-ehlphqk7/src/xlxd` tem o mesmo SHA-256.
- Essa árvore não contém `STREAM_MAX_DURATION`, `IsMaxDurationReached`, `BlockTotEndpoint` ou o evento `TX time limit reached`. Portanto, o rótulo visual “LIMIT 180s” não comprova nem implementa o corte no core ativo.
- Live Core V2 respondeu saudável; snapshot observado com `active_count=0` no instante da consulta.
- Transcoder preservado: `xlx-softambe.service` ativo, MainPID **2356478**, executando `/opt/xlx-softambe/bin/ambed-xombe-v13-noise-gate-20261130 127.0.0.1`, com `AMBED_XOMBE_DIRECT=1`.
- Normalizador DMR: `xlx-dmr-normalizer.service` ativo, MainPID **634429**.
- O drop-in existente `/etc/systemd/system/xlxd.service.d/dmr-tx-pause.conf` define `XLX_DMR_TX_PAUSE=1`; o drop-in `tx-turn-wait.conf` mantém `XLX_TX_TURN_GUARD=1`. Ambos já estavam presentes na unit salva antes da promoção e foram preservados. A correção TOT não alterou esses parâmetros.

### Diagnóstico
O perfil G3/NAT + XOMBE V13 em execução não recebeu a implementação de TOT180. A inspeção não identificou evidência de que o XLXD encerre streams por duração absoluta de 180 segundos. O painel mostrar “LIMIT 180s” é somente evidência visual.

### Mudança candidata
- Branch: `fix/tot180-g3-xombe-v13-20261208`.
- Implementação candidata em `experimental/xombe/apply-tot180-g3.py`.
- Receita combinada reproduzível em `experimental/xombe/build-xlxd-g3-nat-v13-combined.sh`.
- Teste sintético multiprotocolo em `experimental/xombe/test-tot180-protocol-env.sh`.
- A receita preserva XOMBE V13, SoftAMBE externo, DMR TX Pause (código presente, sem ativar variável), YSF keep-link e os protocolos atuais. Ela não instala nem reinicia serviços.

**SW/ENV PASS e promoção PROD realizada em 2026-12-08.** Em WartyWallaby, build combinado limpo com upstream `a79a3bf8d883bd35911a34648d71e6980726b4e8`; binário SHA-256 `6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f`. `test-tot180-protocol-env.sh`: DCS/D-STAR, YSF e DMR PASS, incluindo 179/181 s, bloqueio por endpoint, EOT/1,6 s idle, cliente conectado e timeout normal. Regressão DMR TX Pause PASS.

### Promoção PROD — 2026-12-08
- PR #130 mesclada em `main`, commit `ef9a3b629a95f6c113c288532f9e917a8a68097e`.
- `xlxd.service` ativo; MainPID **779305**; executável `/xlxd/xlxd`; SHA-256 **`6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f`**. O binário contém o marcador `TX time limit reached for stream`.
- API Live respondeu `ok=true`; 13 portas UDP fixas do perfil permanecem presentes. Um socket UDP adicional observado durante stream foi classificado como dinâmico, não como porta fixa perdida.
- XOMBE V13 permaneceu no PID **2356478**, SHA-256 `5675b6c11264b9c1edc5c58097f88acce2c8935f0e956ae4a302a060e2975f48`; normalizador DMR permaneceu no PID **634429**, SHA-256 `c44bd7114e2b65552fa5c4e4688335bad19d9a2453c8bb97643aa7dd449ece66`.
- `XLX_DMR_TX_PAUSE=1` e `XLX_TX_TURN_GUARD=1` foram preservados; nenhum serviço de áudio foi reiniciado.
- Backup root-only do executável anterior, SHA-256 `35a80151e14bf1d38dfdf1b783a4ff352c7c7340ac4ebe5b560d191cc9637cc6`; restore-to-temp PASS; script de rollback `--check` PASS em `/opt/xlx026-backups/TOT180_PRE_20261208T141608Z/ROLLBACK.sh`.

**Limite da evidência:** deploy e integridade PROD PASS; ainda não foi observado um corte TOT180 de 180 s em transmissão RF real. HW/RF e soak permanecem PENDENTES. Não classificar a implementação como validação RF completa até o evento real de timeout e a permanência do cliente conectado serem observados.

### UI-022 — Feedback de nível do VU e alerta de TX crítico (2026-12-08)

- **DOC:** requisito UI-022, decisão DEC-2026-12-08-029 e PR #132 registrados.
- **SW:** `tests/test-tx-audio-quality.sh` aprovado; 10/10 limites de classificação e 3/3 limites de alerta. `tests/test-dashboard-i18n.sh`, paridade de chaves e builds nas seis localidades: PASS. XLX Modern Installer CI, Debian 12 runtime gate, Production parity regression e Stream identity regression: PASS.
- **PROD — UI:** dashboard `/ao-vivo` abriu normalmente. O VU manteve 18 segmentos; o rótulo ficou imediatamente após o último LED, com distância medida de 10 px, sem corte. Teste sintético no navegador confirmou o alerta central com indicativo/módulo/protocolo, expiração após 7,2 s e remoção imediata quando `active` ficou vazio.
- **PROD — runtime:** somente `/var/www/html/xlxd/assets/app.js` foi alterado; a adaptação preservou o bloco `tx-vu-tag` existente na variante ativa do painel. SHA-256 anterior: `dcab5e9467765fac3d11ddf76dd244a73b4a437f360d221719ae716896e5a44f`; novo: `a932c383f9a0b84e302f842260a0d6b17eb9a1816713935be45a4966b6cd6b44`. Backup root-only e teste de restauração para arquivo temporário: PASS. XLXD permaneceu PID 779305, ativo; SoftAMBE, normalizador DMR e VU Tap permaneceram ativos. Nenhum serviço foi reiniciado.
- **Limite da evidência:** o alerta foi validado com dados sintéticos no navegador, não com uma estação real transmitindo áudio excessivo. A validação de áudio por rádio (HW) permanece pendente. O VU classifica nível RMS recebido, não BER, clipping ou qualidade acústica completa.

## UI-023 — Aviso amarelo persistente e legibilidade do VU (2026-12-09)

- Base: `main` em `3893cb3281956edb811f0f2b9e51ac7a31c6f79c`, versão declarada `1.4.6`.
- Branch: `fix/vu-yellow-warning-hold-3s-ordered-20261209`; PR #134.
- Escopo: somente `dashboard/assets/app.js` e teste de contrato; a cápsula mantém suas dimensões. O rótulo passa a 9 px desktop / 8 px mobile. O estado RUIM permanece por 3.000 ms após a transição de amarelo para azul/verde; vermelho crítico de 7 s permanece independente.
- SW/CI: **PASS** — `tests/test-tx-audio-quality.sh` confirmou limites e transições; GitHub Actions: XLX Modern Installer CI #934 PASS, Debian 12 runtime gate #537 PASS, Production parity #283 PASS e Stream identity #574 PASS. A primeira execução encontrou colisão do identificador local `hold`; foi corrigida para `poorHold` antes da execução aprovada.
- PROD/ENV: **PASS** — somente `/var/www/html/xlxd/assets/app.js` foi alterado. SHA-256 anterior: `a932c383f9a0b84e302f842260a0d6b17eb9a1816713935be45a4966b6cd6b44`; novo: `7394237e061ba00af7b8df8e5ed0170c392c642b95d4f53b9fa4a57f8d9464ab`.
- Backup/rollback: `/opt/xlx026-backups/TX_AUDIO_VU_HOLD_20261209_20261209_110009`; backup verificado por SHA-256, restore-to-temp PASS e `ROLLBACK.py` preparado.
- JavaScript de produção: `node --check` PASS antes e depois da substituição; `asset_version()` gerou cache-buster novo e o `app.js` público respondeu HTTP 200.
- Navegador: **PASS** — desktop 9 px / altura 12 px / line-height 12 px; mobile 8 px / altura 11 px / line-height 11 px. A cápsula manteve as dimensões.
- Serviços: XLXD ativo PID `779305`, Nginx PID `1025` e PHP-FPM PID `992` antes/depois; nenhum serviço foi reiniciado.
- HW: não houve evento amarelo real durante a inspeção. A retenção de 3.000 ms e a prioridade vermelha foram confirmadas por teste automatizado e simulação isolada da função publicada.
- Sem mudanças em XLXD, VU Tap, transcoder XOMBE, normalizador DMR, Helix, Nginx/PHP-FPM, protocolos ou serviços.

## UI-024 — Popup de áudio PÉSSIMO permanece até o fim do TX (2026-12-09)

- Base: `main` em `5be72ab817b61a950fb7d2758c8ea26189925a9d`, versão declarada `1.4.6`.
- Branch: `fix/vu-critical-popup-until-tx-end-20261209`; PR #135.
- Escopo: somente `dashboard/assets/app.js`, `tests/test-tx-audio-quality.sh` e documentação. O popup deixa de usar timeout de 7 s e permanece enquanto houver uma estação alertada transmitindo; fim do TX remove apenas a entrada daquele stream.
- SW/ENV: **PASS** — `bash tests/test-tx-audio-quality.sh` executado em workspace temporário isolado no host XLX026; `node --check`, limites VU, retenção amarela, persistência sem timeout, encerramento individual, streams simultâneos e troca de stream aprovados. Diretório temporário removido; nenhum arquivo/runtime de produção foi alterado durante o teste.
- GitHub Actions: **PASS** — XLX Modern Installer CI #941, Debian 12 runtime gate #544, Production parity regression #289 e Stream identity regression #580; todos concluídos com sucesso para o HEAD `5bd0a33d8f0aecf0cd6ca5492d65897add9c64db`.
- PROD/ENV: **PASS** — alteração cirúrgica somente em `/var/www/html/xlxd/assets/app.js`; o arquivo de produção foi preservado como overlay customizado, sem substituição integral pelo asset genérico do instalador.
- SHA-256 anterior: `7394237e061ba00af7b8df8e5ed0170c392c642b95d4f53b9fa4a57f8d9464ab`; SHA-256 publicado: `5b587ffc0c6f4800cf318d2a19d4b4f9ebce9ced2383115427ef5a33e1b95b72`.
- Backup root-only: `/opt/xlx026-backups/TX_AUDIO_POPUP_UNTIL_TX_END_20261209_PR135/app.js`; SHA-256 conferido e restore-to-temp **PASS**. Rollback: `sudo python3 /opt/xlx026-backups/TX_AUDIO_POPUP_UNTIL_TX_END_20261209_PR135/ROLLBACK.py`.
- Validação de produção: `node --check` PASS; teste Node isolado da versão customizada PASS (sem timeout, múltiplas estações e remoção individual no fim do TX). Página pública e asset versionado responderam HTTP 200; o JavaScript servido contém o novo aviso e não contém `XLX_VU_ALERT_DURATION_MS` nem `xlxVuAlertTimers`.
- Permissões: `root:root`, modo `0644`. O editor seguro inicialmente deixou modo `0600`, causando HTTP 403; corrigido para `0644` e confirmado HTTP 200.
- Integridade: XLXD PID `779305`, Nginx PID `1025` e PHP-FPM PID `992` permaneceram iguais; nenhum serviço foi reiniciado.
- Nota de reconciliação: o asset genérico do instalador não contém todos os recursos exclusivos do XLX026. A substituição integral foi interrompida e o arquivo baseline foi restaurado antes da alteração cirúrgica final.
- HW: não houve transmissão real com áudio PÉSSIMO durante a janela de verificação; o ciclo de vida foi validado por teste isolado.
- Sem alterações em XLXD, VU Tap, transcoder XOMBE, normalizador DMR, Helix, Nginx/PHP-FPM, serviços, protocolos ou caminho de áudio.

## UI-025 — Popup crítico por 7 segundos após o último pico vermelho (2026-12-10)

- Base: `main` em `9c46b5cc1c7ba004ba21fe0dc383c57bcbf6a0c0`, versão declarada `1.4.6`.
- Branch: `fix/vu-critical-popup-sliding-7s-20261210`; PR #137.
- Escopo: `dashboard/assets/app.js`, `tests/test-tx-audio-quality.sh` e documentação. Cada amostra RMS fresca e distinta em 17–18 segmentos reinicia o prazo de 7.000 ms do stream. Timestamp repetido não renova; novo pico após expiração reabre; fim de TX/troca de stream cancela imediatamente. Timers são independentes por stream.
- SW/ENV: **PASS** — `bash tests/test-tx-audio-quality.sh` em workspace temporário isolado: limites VU 10/10, disparo crítico 3/3, retenção amarela 3.000 ms, tipografia e ciclo de vida sliding 7 s aprovados (deduplicação, reset, expiração individual, reabertura no mesmo TX, TX-end e simultaneidade).
- GitHub Actions: **PASS** — XLX Modern Installer CI #950, Debian 12 runtime gate #553, Stream identity regression #589 e Production parity regression #296.
- PROD: **PASS** — patch cirúrgico aplicado somente em `/var/www/html/xlxd/assets/app.js`, preservando o overlay customizado. SHA-256 anterior `5b587ffc0c6f4800cf318d2a19d4b4f9ebce9ced2383115427ef5a33e1b95b72`; novo `081b45598cb0d1fbb02710d0c130e97e4e186fd1a2ec7706346374f69b74dbe1`.
- Backup root-only: `/opt/xlx026-backups/TX_AUDIO_POPUP_SLIDING_7S_20261210_PR137/app.js`; SHA-256 conferido e restore-to-temp **PASS**. Rollback: `sudo python3 /opt/xlx026-backups/TX_AUDIO_POPUP_SLIDING_7S_20261210_PR137/ROLLBACK.py`.
- Validação PROD: `node --check` e teste Node do arquivo ativo PASS; 7 s deslizantes, timestamp repetido, reabertura do mesmo stream, timers independentes, fim de TX e troca de stream aprovados. Página Ao Vivo e JS versionado públicos HTTP 200; texto novo e chamada com `ts_ms` confirmados.
- Permissões: `root:root`, modo `0644`. XLXD PID `779305`, Nginx PID `1025` e PHP-FPM PID `992` permaneceram iguais; nenhum serviço foi reiniciado.
- HW: não foi observada uma transmissão real com RMS em 17–18 segmentos durante a janela de validação; a confirmação de campo permanece pendente.
- Sem mudanças em XLXD, VU Tap, áudio, ganho, codec, transcoder XOMBE, normalizador DMR, Helix, protocolos ou serviços.


## UI-026 — Ícones SVG no menu principal do XLX026 (2026-12-16)

- **Base de produção:** `/var/www/html/xlxd/index.php`, hash anterior `b314dc9b2fb2bbcd2dc65456b9ebf1a31d3d667b738241addb6bc3eacf8343e1`.
- **Produção:** patch cirúrgico somente no renderizador `render_nav()` e no CSS inline dos ícones. Hash publicado `552b79956cc4550621699412a05865776ee90f649860425765f0db8ebefbd982`; proprietário `root:www-data`, modo `0640`.
- **Comportamento:** 10 ícones SVG inline, 11 px, traço `currentColor`; rótulos, hrefs, ordem, estado ativo e menus mobile/fixo preservados. Nenhum asset externo ou JavaScript novo.
- **Backup/rollback:** `/opt/xlx026-backups/NAV_MENU_ICONS_20261216T144718-0300/`; backup root-only SHA-256 verificado; restore-to-temp e `ROLLBACK.sh --check` PASS. Restauração: `sudo /opt/xlx026-backups/NAV_MENU_ICONS_20261216T144718-0300/ROLLBACK.sh`.
- **PROD/ENV:** PHP 8.2 lint PASS; HTML público HTTP 200; contrato de menu 10/10 (rótulos e hrefs idênticos, um link ativo, 10 SVG); as dez rotas do menu HTTP 200. Nginx e PHP-FPM ativos (MainPID 1025 e 992 na verificação); nenhum serviço reiniciado.
- **Visual navegador:** PENDENTE de captura independente. Browser Use retornou falta de créditos e o host não tinha Playwright instalado. O HTML publicado foi verificado, mas não declarar screenshot/QA visual PASS; operador deve atualizar a página e confirmar aparência nos dois temas.
- **GitHub:** overlay exato e evidência versionados em `production/xlx026/nav-icons-v1.patch` e `production/xlx026/README.md`, branch `feat/xlx026-nav-icons-20261216`. PR e CI ainda pendentes.
- **Limite:** não houve alteração em foto, VU, box TX/RX, histórico, áudio, polling, APIs, XLXD, protocolos ou serviços. Nenhum teste de rádio foi necessário para esta mudança exclusivamente visual.

## LIVE-028 / UI-031 — Gateway, clima local e distância (2026-12-18)

- **DOC:** requisitos LIVE-028/UI-031, decisões e matriz TEST-072/073 versionados nesta branch.
- **DOC baseline:** GitHub main consultado no commit 7ea62d28c23a9da0480efcb62760dd405170d697; VERSION declarada 1.4.6. Divergência histórica entre VERSION/README e Release v1.2.14 permanece sem resolução nesta mudança.
- **PROD diagnóstico:** o registro XLXD/XML observado para PY1RCM mostrou YSF, módulo C, Via node PY4RWC B. A associação atual procura o registro STATION usando o indicativo do operador, não o operador dentro do registro STATION; por isso não recupera o gateway externo. A correção proposta exige associação única por operador/módulo/horário.
- **PROD diagnóstico:** o widget de clima/propagação já existe e usa a API atual de visitante; está posicionado no final da página. A proposta apenas o move para o cartão standby.
- **RadioID PROD read-only:** o endpoint confirmou PY4RWC como repetidora on-air em Janaúba/MG, 146.85000 MHz, offset -0.600 MHz, color code 1 e rede BM/IPSC2/C4FM/NXDN/P25/M17/XLX/TGIF. O cadastro lista TGIF entre as redes associadas à repetidora; isso não prova, sozinho, que a sessão específica percorreu TGIF. A rota observada vem do Via node do XLXD.
- **Distância:** não usar IP do transmissor. O IP observado no XLXD é do endpoint de rede/hotspot/peer. A distância só será exibida com posição APRS/D-PRS válida e recente do mesmo operador e localização do visitante; PY1RCM não tinha posição APRS/D-PRS correspondente no snapshot consultado.
- **Produção permanece intacta:** nenhuma escrita, reinicialização ou alteração de serviço foi feita. O webroot tem overlay próprio; não substituir os arquivos de produção pelos templates genéricos.
- **Baseline de arquivos ativos (SHA-256):** api/common.php b0ab768ecbb207c401814cc72ed0e596fa95e9aa41cc50b99c090ae4011e7d6e; assets/app.js 081b45598cb0d1fbb02710d0c130e97e4e186fd1a2ec7706346374f69b74dbe1; index.php d3d8bbcb89541ddde2ec174f13fa935bc12f908da276ed7b61092bbd50285c50; assets/ham-weather-widget.js 056ccb9e7da1cf78fc99d5bff7f26df8b0b04dcb7c0253c43769d629aa392da5; assets/ham-weather-widget.css 7c934676997fd158a31cd3e24e47b9c93c7ad1202f9346a60b352fa81e1c4103.
- **ENV dry-run PASS:** script hash-guarded executado sobre cópias temporárias da produção; hashes baseline conferidos, PHP lint (common/index), Node syntax (app/weather JS) e CSS balance passaram. Nenhum arquivo ativo foi escrito.
- **SW/CI:** testes adicionados; primeiro ciclo: CI principal, production parity e stream identity passaram; Debian 12 runtime falhou somente porque Node não está instalado nesse job. O wrapper foi ajustado para pular apenas a execução Node nesse ambiente e manter as verificações Node no CI principal; novo ciclo pendente.
- **PROD:** não implantado. **HW:** não aplicável nesta fase. Não declarar publicação concluída até CI atualizado, dry-run visual e validação HTTP/visual pós-deploy.


- **ENV final dry-run PASS 2026-12-18:** after adding localized RadioID network/offset labels and /api/live.php health validation, reran the production overlay script against the exact active baseline. PHP lint, Node syntax and CSS validation passed in temporary copies. Staged hashes: common `9505a5e8…`, app `c3e9d7cb…`, index `89bd8f01…`, weather JS `bdc17b10…`, CSS `f68438e7…`. No production file was written.

## LIVE-028 / UI-031 — promoção cirúrgica em produção (2026-12-18)

- **PROD:** SentinelX voltou a conectar ao host xlx026. Antes da escrita, todos os cinco arquivos originais foram comparados com os hashes registrados na baseline e copiados para backup root-only em `/root/xlx026-live-028-20261218/`. Manifesto SHA-256: `b69a60b76fc331b7d8c8629c731c5ad3dd133e6b6a39426f4547b59e3d55b5fa`. Restore test em diretório temporário verificou os cinco hashes e PHP/Node lint: PASS.
- **PROD implementação:** atualização atômica de `api/common.php`, `assets/app.js`, `index.php`, `assets/ham-weather-widget.js` e novo `assets/live-gateway-weather-distance-v1.css`. Nenhum serviço foi reiniciado. XLXD, Nginx e PHP-FPM permaneceram ativos.
- **PROD identidade real:** `GET /api/status.php?history_hours=24` respondeu `ok=true`, 1.304 registros. O evento real de PY1RCM retornou gateway PY4RWC, sufixo B, C4FM/YSF, módulo C, `identity_source=xlxd-station-stream` e `identity_confidence=station-strict`. Quatro registros externos foram corretamente associados no histórico observado; todos YSF/C4FM.
- **PROD HTTP:** `/ao-vivo`, `/api/status.php` e `/api/digital-lab.php` responderam HTTP 200 após publicação. HTML contém parking do widget e folha de estilo nova.
- **SW:** PHP sintético validou operador/gateway, módulo, protocolo, horário, sufixo e rejeição de ambiguidade. PHP também validou o evento real PY1RCM→PY4RWC B. Node validou Haversine, coordenadas inválidas, SSID ambíguo e posição expirada. PHP lint e Node syntax checks: PASS.
- **UI:** widget existente é reposicionado para o cartão standby; fica estacionado durante TX. O cartão TX recebe distância apenas quando há posição APRS/D-PRS única, válida e com até 15 minutos, além da localização do visitante. Snapshot reutilizado em memória por 30 s e atualização limitada a 15 s. IP do transmissor nunca é geolocalizado.
- **RadioID:** somente gateways elegíveis são consultados; detalhes de repetidora só são exibidos quando RadioID confirma o gateway exato. LINK é amarelo para operador online; uma estação offline continua Offline.
- **Hashes finais PROD:** `api/common.php f502f0f9b928d8b8709b130bce13d9f1f4fbd49c60b66e09b2f20aa2da63a1f7`; `assets/app.js e03eafd37e4c2b11ac6afc8229c80444d0a77a3830dbaea14c637dd35278f5ed`; `index.php 3f4fdc0176a364fcce1a8da3f13b9492cc658c226f468ba2d6c17a904f3b2ec4`; `assets/ham-weather-widget.js 8c129c71359ccf6c2b55a62fef328478e8850fae596c54a3a4f5fdd8caabe7d6`; `assets/live-gateway-weather-distance-v1.css 637f89b694fcd1923782ae27dc8fd053dc2ac77caeb2df2c08f20f422269411e`.
- **CI final:** GitHub Actions 4/4 PASS no commit `c3ca3785bea31983695d5e09d956d9a4b79c5b8c`: XLX Modern Installer CI, Debian 12 runtime gate, Stream identity regression e Production parity regression. PR #145 squash-merged em `e897761231350716bc025ac2f45038c4f28c04f8` na `main`.
- **Visual/HW:** navegador Playwright não está instalado no host e Browser plugin não está disponível nesta sessão; portanto screenshot/visual QA e teste RF real não foram executados. A validação é SW + PROD HTTP/API, não HW.


## UI-032 — clima local compacto no RX e busca por cidade/CEP (2026-12-18)

- **Branch de implementação:** feat/ui-032-rx-weather-geocoding-20261218. **PR #148:** merged em 9169eec40294e1e2b7b5fdaa00078ff8cb457647.
- **DOC:** requisito UI-032, decisão DEC-2026-12-18-037 e TEST-074 registrados.
- **Código:** o RX renderiza somente o clima local. A busca por cidade/CEP fica recolhida até o operador clicar em “Alterar local”; Open-Meteo Geocoding apresenta até oito candidatos e exige seleção. Coordenadas selecionadas são aproximadas e não alimentam a distância APRS. Atribuição Open-Meteo/GeoNames visível. O endpoint do widget não consulta NOAA/SWPC; geocodificação usa cache de 24 h e forecast mantém cache de 10 min.
- **SW:** PHP lint PASS; Node syntax PASS; teste dedicado UI-032 e regressões de fallback/i18n PASS.
- **CI:** 4/4 PASS no commit 9125f303dc9bb2e2b2946feaed3275e9378eb49b: validate, regression, parity e Debian 12 runtime.
- **ENV:** cópia temporária no VPS passou em PHP lint, Node check, busca por “Santa Isabel” (8 resultados) e consulta de previsão. O cache foi isolado durante o teste.
- **PROD:** implantado em 2026-12-18 com hash guard do baseline, backup dos cinco arquivos, teste de integridade/restauração por cópia e substituição atômica. Busca e forecast foram testados pelo Nginx/PHP-FPM local; HTML e assets versionados responderam HTTP 200. xlxd, nginx e php8.2-fpm permaneceram active; nenhum serviço reiniciado.
- **Backup:** /root/xlx026-ui032-backup-20261218T203615Z. Verificação de integridade e restauração de cópias PASS; restore completo do servidor não foi executado.
- **Validação visual:** não houve captura de screenshot automatizada. A estrutura e os assets foram validados por CI/HTTP; confirmação visual final no navegador do operador permanece pendente.
- **Limite de uso:** Open-Meteo free tier é apenas não comercial (600/min, 5.000/h, 10.000/dia; sem SLA). Dados meteorológicos CC BY 4.0; dados de geocodificação baseados em GeoNames CC BY-NC 4.0. Não usar comercialmente sem licença.

## UI-033 / DATA-004 — atividade de conexões no Ranking (2026-12-22)

- Base: main 9ae99bebfa490756af0b9ef99ba3d39f3ce168a2; versão declarada permanece 1.4.6.
- PR: #167 merged em 2026-12-22 20:44:40 UTC; merge commit 9ae99bebfa490756af0b9ef99ba3d39f3ce168a2.
- Requisitos: UI-033 e DATA-004; decisão DEC-2026-12-22-038; TEST-075. Changelog, Operations, Recovery e overlay específico foram versionados.
- Código: dois cartões publicados na página Ranking. O primeiro mostra sessões aceitas ontem. O segundo mostra estações únicas conectadas/desconectadas, com filtros Hoje, Ontem, 7 dias, Este mês e Anual. Estação única = indicativo+sufixo; reconexões/protocolos diferentes não multiplicam a estação.
- Fonte: eventos XLXD New client ... added with protocol e Client ... removed with protocol. Desconexões podem ser normais ou por timeout/keepalive. DExtra interno é excluído pelo endereço local; IP/endpoint não é armazenado.
- Custo/cobertura: bootstrap automático limitado aos últimos 7 dias com journalctl --grep; não há replay integral no timer. Cobertura inicial desde 15/12/2026; mês e ano aparecem como parciais. A coleta contínua amplia o histórico.
- SW/CI: 8/8 check-runs concluídos com sucesso (validate, regression, parity e Debian 12 runtime, em duas execuções). Fixtures reais de YSF/DMRMmdvm, exclusão DExtra local, DExtra remoto e idempotência PASS em cópia de teste. Teste da cópia preservou todos os 160.512 IDs TX originais; um evento adicional foi capturado no catch-up.
- PROD: view e coletor publicados cirurgicamente, preservando CSS e lógica locais da view. Coletor oneshot exit 0. /ranking e /api/ranking-v2.php responderam HTTP 200 e os cinco filtros/IDs estão presentes no HTML. Timer, XLXD, Nginx e PHP-FPM permaneceram active; nenhum serviço foi reiniciado.
- Snapshot PROD: 10.583 eventos no período de 7 dias (5.561 conectados; 5.022 desconectados). Ontem: 772 sessões conectadas, 665 encerradas, 171 estações únicas conectadas e 159 desconectadas. Banco final: 160.513 linhas TX e 10.583 eventos de conexão.
- Hashes PROD: view e012404ebf8c3c6f05a7780e9e4b69180ea1c88d5cfffa3c03bf0c9aef42ed6b; coletor 5048a3cd3456960dcb6223d1bb93d6539e80dd6b7ddea4d3afe0a49a1b4f722b.
- Backup/rollback: /opt/xlx026-backups/RANKING_CONNECTIONS_20261222T174553-0300/; cópia consistente SQLite, backup dos arquivos/JSON, hashes e restore-to-temp PASS. ROLLBACK.py --check PASS. Rollback não restaura o banco nem reinicia serviços.
- Visual: HTML/HTTP validado; screenshot automatizada e confirmação visual desktop/mobile pelo navegador ainda pendentes. Não classificar visual como screenshot PASS.


## Reconciliação do runtime de áudio XLX026 — 2026-12-25

Inspeção direta PROD via SentinelX; esta seção prevalece sobre snapshots históricos que descrevem xuvd/Helix shadow ativo:

- `xlxd.service`: active; PID observado 1591068; NRestarts=0.
- `xlx-softambe.service`: active; PID observado 1866326; NRestarts=0.
- ExecStart efetivo, após drop-ins 90 e 91: `/opt/xlx-softambe/bin/ambed-xombe-v13-noise-gate-20261130 127.0.0.1`.
- `AMBED_XOMBE_DIRECT=1`; log atual informa `XOMBE Direct expander: off`.
- XOMBE ocupa UDP loopback 127.0.0.1:10100. XLXD usa a porta pública 82.152.175.30:10100.
- `xlx-unified-voice.service` existe, mas está inactive; sua configuração contém `XLX_HELIX_MODE=shadow`. O processo xuvd não está em execução.
- `helix-voice-shadow.service` e `helix-voice.service` não existem no systemd atual.
- Binários presentes: xuvd SHA-256 `d3ea28efb76ff61f615a5613bc5475b08b9a94a3085f638d470e70a8d21e1884`; helix-daemon instalado SHA-256 `7c4292bfe5610bc22870308b6c5b934b492caf4d579626586ac30da4c2ff6745`; XOMBE V13 ativo SHA-256 `5675b6c11264b9c1edc5c58097f88acce2c8935f0e956ae4a302a060e2975f48`.
- XOMBE e xuvd são mutuamente exclusivos pelo unit `Conflicts=`; ambos usam o mesmo endpoint de controle. Não podem ser executados em paralelo no endereço atual.
- Config contém `AMBED_SOFT_GAIN_DSTAR_TO_DMR=-20` e `AMBED_SOFT_GAIN_DMR_TO_DSTAR=0`; como o runtime efetivo está em modo XOMBE Direct, não assumir sem prova que esses valores controlam o processamento atual.
- Logs recentes amostrados mostraram streams XOMBE com contadores de perda 0 em várias sessões; isso não prova qualidade acústica nem nível percebido.

### AGC Helix — gate

O candidato de fala fraca está em `PU2PNY/Helix-Voice` PR #5, draft, branch `feat/agc-weak-speech-20261225`. SW/CI e HXP1 ENV passaram, mas o próprio registro de patente classifica AdaptiveGain como FTO `UNCERTAIN`, o que bloqueia produção conforme IP-007 e PATENT_GUARDRAILS. Áudio real/HW, ruído, pumping, THD, latência e integração com o runtime XOMBE atual também permanecem pendentes. Não copiar o candidato para o binário instalado nem mudar `XLX_HELIX_MODE=process` enquanto esses gates estiverem bloqueados.

### Backup preventivo — PROD

- Diretório privado: `/opt/xlx026-backups/HELIX_AGC_PRECHECK_20261225T122934Z`.
- Arquivo: `runtime-before.tar.gz`; SHA-256 `f7a744136ea3c2d2096c0cb82c015310ec8542c9382a508dbac8a6bdd63641bf`.
- Manifesto validou 10 arquivos e extração isolada conferiu todos os hashes: PASS.
- `ROLLBACK.sh` SHA-256 `cf7b9f84b487cebbcd148f1c8ce95507359f7edc430b3903534c3f4ba674941e`; restaura os artefatos capturados, para xuvd/XOMBE antes da restauração e inicia XOMBE sem reiniciar XLXD. `xlx-softambe.service` estava enabled; `xlx-unified-voice.service`, disabled.
- O script de rollback não foi executado; nenhum arquivo de runtime foi alterado nesta inspeção.

**Estado:** PROD preservada; XOMBE ativo; Helix/xuvd inativo; AGC Helix não promovido. Próxima decisão depende de resolver FTO/design-around e definir um caminho de integração compatível com o XOMBE atual, sem substituir o backend às cegas.


### Descoberta do caminho AGC no AMBED/XOMBE — evidência DOC, 2026-12-25

- O código AMBED versionado contém `CAGC` e `CSignalProcessor`; `main.h` define `USE_AGC=1` e clamp de ±3 dB. `CVocodecChannel::ProcessSignal` chama `m_signalProcessor->Process`.
- Porém, o adapter XOMBE Direct opt-in (`AMBED_XOMBE_DIRECT=1`) cria o contexto XOMBE e processa cada quadro diretamente por `xombe_xc_frame`, retornando antes do caminho `CVocodecChannel`/PCM/`CSignalProcessor`. Portanto o AGC CAGC do caminho legado não está no caminho Direct descrito pelo adapter.
- O unit ativo define `AMBED_XOMBE_DIRECT=1`; o log atual informa `XOMBE Direct expander: off`. Isso confirma o modo Direct ativo, não confirma ganho acústico.
- O AGC CAGC legado tem clamp de ±3 dB e seu estado é mantido no objeto `CVocodecChannel`, que pode ser reutilizado pelo pool de canais; não presumir estado isolado por estação/stream sem testar lifecycle.
- Consequência: Helix não pode simplesmente ser “ligado” ao XOMBE Direct atual. Para processar PCM seria necessário mudar o caminho de codec/backend ou criar uma nova integração PCM específica; isso não é uma alteração de configuração simples.
- Esta é evidência DOC do código e da configuração observada, não medição HW de qualidade. Não foi alterado `AMBED_XOMBE_DIRECT`, ganho ou DSP.


## Antiloop de rajadas curtas — 2026-12-25

- Requisito/decisão/teste: LOOP-001..LOOP-012, DEC-2026-12-25-037, TEST-076.
- Evidência PROD somente leitura: journal do PY1MBY no módulo C/DMR mostrou 46 streams em amostra de 19:23–19:28; 13 janelas sobrepostas correspondem a quatro TX curtas consecutivas. A amostra 19:45 com quarta TX de 43 s não satisfaz o critério.
- Diagnóstico DOC/PROD: o detector anterior usava limite de 50 frames (~1 s), três streams curtos para strike e escalonamento de strikes; streams de 3–9 s não eram contados.
- A primeira validação em upstream limpo foi supersedida pela integração correta no perfil combinado; ver a atualização abaixo. Não usar o artefato upstream isolado.
- Estado PROD após inspeção: xlxd.service active, PID 1591068, ELF SHA-256 a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8, 1.725.632 bytes. Nenhum binário, arquivo de runtime, painel ou serviço PROD foi alterado.
- Bloqueio de promoção: a árvore /usr/src/xlxd está em a79a3bf8 com alterações locais não commitadas; o build LAB não reproduz o ELF PROD. Não instalar o binário LAB nem reiniciar XLXD até recuperar a fonte/receita exatas ou aprovar rebuild controlado, executar regressões ENV, testar restore e validar áudio/protocolos em canário.
- A branch de trabalho contém o patch XLXD, overlay administrativo e testes para revisão; nenhuma release foi criada e VERSION não foi alterada.


### Atualização de integração ao perfil combinado — 2026-12-25

- A receita versionada G3/NAT + XOMBE V13 + DMR TX Pause + YSF keep-link + TOT180 foi executada em isolamento e reproduziu o baseline histórico 6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f, 1.725.632 bytes.
- O detector rapid-loop foi refeito como camada independente no perfil combinado, preservando o detector legado e as máquinas DMR TX Pause/TOT180/Turn Guard.
- SW/LAB: build combinado PASS; C++ detector PASS; regressão TOT180 PASS; regressão DMR TX Pause PASS; helper/admin syntax/tests PASS; estado de teste isolado.
- Candidato combinado + rapid-loop: SHA-256 cc823bee390ed7a1cf12b3108ce582b6a349b6093a8c77317a83649acfbb73b, 1.812.320 bytes.
- O ELF PROD permanece a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8, 1.725.632 bytes, PID 1591068. A receita reproduz baseline histórico 6dd580, não o ELF ativo a4058.
- Promoção permanece BLOQUEADA até recuperar fonte/flags exatos do ELF ativo ou aprovar rebuild controlado; regressões de protocolos/áudio, ENV, restore test e canário ainda pendentes.
- Os testes de regressão foram ajustados para usar diretório temporário de estado e não escrever em /run/xlxd-tx-pause. Verificação final PROD confirmou PID/hash inalterados.


### Source PROD exato e candidato rapid-loop — 2026-12-25

- Source/build PROD recuperados: receita combinada + GAIN_YSF_TO_DMR=0 reproduz exatamente a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8 (1.725.632 bytes). O ganho YSF→DMR atual permanece 0 dB.
- Patch rapid-loop aplicado ao source exato; candidato LAB SHA-256 630e1ef30071c8612cef8b5b10aafe1d554e753fec4a6f1ca90f6ea107d99dae (1.812.320 bytes).
- SW/LAB PASS: build completo; C++ MayTransmit gate, no-renew, outras estações, módulos/protocolos, módulo E, manual release e namespace de estado separado; regressões TOT180 e DMR TX Pause; PHP/helper tests.
- O detector escreve rapid-loop-active/rapid-loop-active-detail e não sobrescreve loop-active legado.
- WartyWallaby não é staging compatível: XLX999/XLXD antigo e AMBEd legado, diferente do runtime XOMBE V13. Não foi alterado.
- PROD permanece intacta: PID 1591068, SHA a4058ea0... Nenhum binário, config, painel ou serviço foi substituído.
- Gates restantes antes de canário: backup + restore operacional verificado; teste visual da página privada; staging XOMBE compatível ou janela canário; validação de áudio real e DMR/YSF/D-STAR. Estado: DOC/SW/LAB PASS; ENV/HW/PROD PENDENTE.


## Anti-loop de rajadas curtas — PROD implantado 2026-12-25 BRT

- PR #179 integrado à main: merge commit `bc3ae09572acf519821f8501c2d899586a716b5f`.
- Binário ativo `/xlxd/xlxd`: SHA-256 `630e1ef30071c8612cef8b5b10aafe1d554e753fec4a6f1ca90f6ea107d99dae`, PID 2197852; `xlxd.service=active`, NRestarts=0.
- Inicialização PROD confirmada no journal: `Reflector XLX026 started` e `Transcoder connected at 127.0.0.1`.
- XOMBE V13 permaneceu ativo no PID 1866326, sem reinício durante a implantação final.
- Painel `/controle/?view=loops`: HTTP 200; PHP lint PASS; sudoers completo `visudo -c` PASS; status helper executado como www-data retorna `{"ok":true,"active":[]}`. O teste negativo de protocolo XLX=4 é rejeitado pelo helper (exit 64).
- Estado inicial: nenhum arquivo rapid-loop ativo; nenhum evento de bloqueio novo observado desde a implantação. A regra está instalada e ativa, mas o primeiro bloqueio provocado por uma transmissão real ainda aguarda validação HW/RF.
- Backup privado: `/opt/xlx026-backups/ANTI_LOOP_PRE_20261226T001614Z`; stage: `/opt/xlx026-stage/ANTI_LOOP_20261226T001614Z`. Integridade, restore-to-temp e `ROLLBACK.sh --check`: PASS. Duas tentativas anteriores foram revertidas automaticamente; a verificação de prontidão foi corrigida e a terceira implantação concluiu PASS. Os rollbacks restauraram o binário/painel/permissões anteriores.
- Classificação: DOC/SW/LAB PASS; PROD PASS para implantação, inicialização, handshake XOMBE e painel/helper; HW/RF PENDENTE para observar uma rajada real e o bloqueio efetivo.
