# PROJECT_TEST_MATRIX — XLX Modern Installer

Status permitidos: PASS / FAIL / PARCIAL / PENDENTE.
Níveis de evidência: DOC / SW / ENV / HW / PROD / OPERATOR.

> Regra: existência de teste no repositório não significa que o teste passou no commit atual.

| ID | Requisito | Verificação | Evidência atual | Status |
|---|---|---|---|---|
| TEST-001 | INSTALL-001 | Instalação Debian 12 / runtime gate | workflow `Debian 12 runtime gate` concluiu com sucesso em `4cb8dc37c35e29f107a77090dc9bec287e863bea`; não substitui VPS descartável completa | PARCIAL (SW/CI) |
| TEST-002 | UI-002 | Live mantém início/fim e multi-TX sem travar | `Production parity regression` concluiu com sucesso em `4cb8dc37c35e29f107a77090dc9bec287e863bea`; sem nova medição PROD | PARCIAL (SW/CI) |
| TEST-003 | UI-005/006 | Identidade de stream/callsign/TA sem colisão | `Stream identity regression` concluiu com sucesso em `4cb8dc37c35e29f107a77090dc9bec287e863bea` | PASS (SW/CI) |
| TEST-004 | ADMIN-001/002 | Admin funcional sem terminal arbitrário | suíte geral CI concluiu com sucesso em `4cb8dc37c35e29f107a77090dc9bec287e863bea`; ação administrativa mutável real não foi repetida nesta auditoria | PARCIAL (SW/CI) |
| TEST-005 | SEC-001/002 | Auditoria de segredos e artefatos privados | CI geral inclui `scripts/public-release-audit.sh` e concluiu com sucesso em `4cb8dc37c35e29f107a77090dc9bec287e863bea` | PASS (SW/CI) |
| TEST-006 | APRS-001/002 | Conta/reset preserva hash e revogação | contratos automatizados existem; sem nova validação ENV nesta auditoria | PARCIAL (SW/CI) |
| TEST-007 | CERT-001/002 | HMAC válido aceita e adulteração rejeita | testes automatizados existem; CI geral atual passou | PARCIAL (SW/CI) |
| TEST-008 | INSTALL-004 | Falha ACME recuperável não destrói instalação | teste contratual existe; CI geral atual passou | PARCIAL (SW/CI) |
| TEST-009 | BACKUP-001 | Backup criado antes de mudança crítica | comportamento documentado; sem nova execução ENV | PENDENTE |
| TEST-010 | BACKUP-002 | Restauração real de backup | sem evidência atual de restore test completo da revisão corrente | PENDENTE |
| TEST-011 | UI-008 | 6 idiomas sem traduzir contratos técnicos | CI geral atual passou e executa builds/testes multilíngues | PASS (SW/CI) |
| TEST-012 | PERF-003 | Performance comparada contra baseline | não houve benchmark novo nesta auditoria documental | PENDENTE |
| TEST-013 | PROD baseline | Servidor e tela ativos sem regressão | relato do operador em 2026-09-21 | PARCIAL (OPERATOR) |
| TEST-014 | ADMIN-003 / PERF-001 | Timeout privado não amplia orçamento público | PR #55 + evidência SW/ENV/PROD registrada em 2026-09-23; novo POST mutável autenticado ainda pendente | PARCIAL (SW/ENV/PROD) |
| TEST-015 | GOV-001/002 | Documentos canônicos presentes e arquitetura web coerente | `tests/test-project-governance.sh` executado no head final `9fb4d690...` da PR #65 dentro da suíte CI concluída com sucesso | PASS (SW/CI) |

| TEST-016 | OBS-003 / PERF-001 | Analisador passivo YSF detecta continuidade/jitter/sessões sem tocar no caminho de áudio | 7/7 testes específicos + `tests/run-all.sh` com `failures=0`; ENV: CAP_NET_RAW capturou YSF externo e detectou 2 frames ausentes no caso 11→14/~300 ms; PROD 2026-09-30: serviço ativo ~10 MB, >1.500 YSFP reais, sem listener UDP adicional, PID XLXD inalterado e detecção real `PS7JAP concurrent_endpoints=2`; nenhum YSFD real ocorreu na janela PROD | PASS (SW/ENV) + PARCIAL (PROD) |




## Como registrar PASS
Atualize a linha com:
- ambiente;
- versão;
- commit;
- comando/procedimento;
- resultado observado;
- link/log/artefato;
- nível de evidência.

Nunca transformar `OPERATOR` em `PROD`, ou `SW` em `ENV`, sem novo teste.



| TEST-023 | BACKUP-002 / REC-001 | Restore binário xuvd em laboratório | Backup→candidato→restore do ELF exato; SHA 4b72dfc7...e58069 e quatro caminhos de codec idênticos após restore. Não valida restore de unit/config/serviço PROD | PASS (ENV, binário) / PENDENTE (PROD, completo) |




| TEST-034 | TURN-006/007 / CORE-004 | Regressão real de DMR MMDVM, YSF/C4FM, D-Star, comandos/keepalives, EOT/timeout, interlink e Live com guard habilitado | e13f4e1: ENV sintético das classes/encoders/decoders DCS, YSF e DMR: admissão/EOT/timeout/TOT PASS. PROD: reconexões nos três protocolos e streams reais sem loop/timeouts nas amostras. RF/comandos/interlink completos e soak não validados. | PASS (ENV sintético) / PARCIAL (PROD) / PENDENTE (HW/interlink/soak) |

| TEST-035 | TURN-008/009 / PERF-001 | Economia e isolamento do observador | Código e13f4e1: três workflows CI PASS; self-test SW/ENV PASS para silêncio, deduplicação e limite900s. PROD local/timer active e quiet sem chamadas; modelo configurado explicitamente, journal4096 máximo. API real deste recurso ainda não acionada. | PASS (SW/CI) / PENDENTE (ENV remoto) |

| TEST-036 | TURN-010/012 | Aviso de espera dentro do box TX sem falso active_count | ENV: WebSocket/snapshot/início/expiry/terceiro/inválido PASS; fixture desktop/box350px PASS. PROD: componente inicializado, transporte e endpoints HTTP200. Primeira dupla real ainda não ocorreu na janela observada | PASS (SW/ENV visual) / PARCIAL (PROD) |
| TEST-038 | TURN-008/009 | Observador em produção evita gasto em silêncio | Timer/local active, configuração de modelo explícita, telemetry quiet, zero eventos/zero análises remotas. Self-test de deduplicação e intervalo900s PASS. API real deste recurso não acionada | PASS (SW/ENV/PROD silêncio) / PENDENTE (API real) |

## TEST-072 — LIVE-028: identidade de operador, link e repetidora
- Fixture com operador PY1RCM via gateway PY4RWC B; validar operador e gateway separados, protocolo, módulo, sufixo e janela de 2 s.
- Rejeitar indicativo/módulo/protocolo incorreto, registro fora da janela e associações igualmente válidas com gateways diferentes.
- Validar status LINK amarelo para operador online via gateway externo; operador offline permanece Offline. RadioID só pode acrescentar REPETIDORA, cidade/UF, frequência, offset, rede e color code quando o gateway exato for confirmado.
- SW/PROD PASS 2026-12-18: PHP fixture + histórico real PY1RCM→PY4RWC B; lint PASS. GitHub Actions PR #145: 4/4 PASS (CI principal, Debian 12 runtime, Stream identity e Production parity); PR merge commit `e897761231350716bc025ac2f45038c4f28c04f8`.

## TEST-073 — UI-031: clima local e distância segura
- Validar Haversine, coordenadas fora de faixa, timestamp futuro, beacon com mais de 15 minutos, SSID único, SSID ambíguo e correspondência exata.
- Validar localização aproximada por IP versus localização precisa autorizada pelo navegador; nenhuma geolocalização do IP do transmissor.
- Validar widget movido para o standby e estacionado quando houver TX; sem IDs duplicados, sem chamadas repetidas e com grid responsivo desktop/mobile.
- SW/PROD PASS 2026-12-18: Node Haversine, coordenadas inválidas, SSID ambíguo e posição expirada; HTTP 200; backup restore-test PASS. Distância real em navegador e screenshot visual pendentes; GitHub Actions PR #145: 4/4 PASS (CI principal, Debian 12 runtime, Stream identity e Production parity); PR merge commit `e897761231350716bc025ac2f45038c4f28f8`.

- `tests/test-live-weather-distance.js`: verifies recent/unique APRS matching, distance calculation, Link/repeater eligibility, RadioID network/color-code exposure and six-language network/offset labels.
- `tests/test-live-gateway-weather-distance.sh`: PHP lint, production overlay Python AST syntax, PHP identity fixture, Node tests when available; Debian 12 runtime skips only Node execution because Node is absent, while Node-enabled CI runs it.


## TEST-074 — UI-032: clima compacto no RX e busca de cidade/CEP

- **SW PASS:** PHP lint e Node syntax; teste estático verifica widget somente local, formulário recolhido, seleção explícita, allowlist, cache e ausência de chamadas NOAA.
- **CI PASS:** 4/4 workflows aprovados no commit 9125f303dc9bb2e2b2946feaed3275e9378eb49b (validate, regression, parity e Debian 12 runtime).
- **ENV PASS:** cópia temporária no VPS; geocoding “Santa Isabel” retornou oito candidatos e a consulta de previsão retornou dados. Cache isolado; nenhum arquivo ativo alterado durante o teste.
- **PROD PASS:** endpoint de busca e endpoint de previsão testados via Nginx/PHP-FPM local; source=geocoding, approximate=true, payload sem campo de propagação. HTML e assets com cache-busting responderam corretamente.
- **PROD guardrails:** hash guard, backup dos cinco arquivos, restore-copy integrity, substituição atômica e verificação de serviços ativos; sem reinício de XLXD/Nginx/PHP-FPM.
- **Visual pendente:** não foi obtida captura de tela do navegador. A validação de layout final deve ser confirmada visualmente pelo operador; não classificar como screenshot PASS.

## TEST-075 — UI-033 / DATA-004: atividade de conexões no Ranking

- Validar parser dos eventos reais 'New client ... added with protocol' e 'Client ... removed with protocol', incluindo sufixo opcional, módulo opcional, DMRMmdvm, DCS, YSF e DExtra.
- Ignorar handshake/connect packet, login, monitor socket e mensagens que não sejam 'New client' ou 'Client ... removed'.
- Excluir evento DExtra cujo endpoint seja exatamente o endereço local do XLXD; confirmar que DExtra remoto permanece contabilizado.
- Validar ID idempotente, replay de journal sem duplicar sessões, chamadas únicas por indicativo+sufixo apesar de múltiplas reconexões/protocolos, contagem de eventos e limite de período [início, fim).
- Validar Hoje, Ontem, últimos 7 dias, mês civil e ano civil no fuso local do servidor; cobertura parcial deve ser sinalizada, especialmente quando o journal disponível começa depois de 1º de janeiro.
- Confirmar que a primeira recuperação usa somente linhas filtradas do journal, que o banco TX e seus totais existentes permanecem inalterados e que nenhum IP/endpoint é gravado.
- Validar dois cartões, filtros próprios do cartão de atividade, desktop/mobile, estados sem histórico e aviso de desconexões por timeout/keepalive. Confirmar reutilização do refresh existente de 60 s, sem novo polling.
- Executar tests/test-ranking-connections.sh, tests/test-ranking-rollover.sh e tests/run-all.sh; PHP lint/Node syntax quando aplicável. ENV/PROD e validação visual devem ser registrados separadamente; CI PASS não equivale a produção.

### Complemento TEST-075 — limite de backfill

- Confirmar que o bootstrap automático consulta somente a janela móvel de 7 dias; não executa varredura integral do journal no timer de dois minutos.
- Confirmar que mês e ano anteriores à data inicial persistida ficam marcados como parciais, sem alegar cobertura integral.


## TEST-076 — CORE-006: redução e corte de áudio crítico
- Limites: RMS publicado -11,0 (17 segmentos) e -10,9 dBFS (18); peak 0 dBFS com RMS abaixo do limiar não aciona esta regra isoladamente.
- Estímulo sintético crescente e alternado: no 18º segmento, reduzir só o stream afetado à faixa verde, referência inicial -25 dBFS; comprovar ataque/recuperação, ausência de clipping adicional, fala normal preservada e ganho independente por stream. Confirmar que clipping na origem não é falsamente declarado corrigido.
- Amostra obsoleta, anterior ao início, repetida, inválida ou ambígua não altera/corta TX; dois streams simultâneos, mesma repetidora/NAT, mudança de geração e módulo preservam o TX alheio.
- Se caminho não admite normalização ou ela não contém a saturação/distorção confirmada, validar EOT, supressão de late-entry do mesmo TX, keepalive e próximo TX normal; preservar TOT/ping-pong/loop e exceção do módulo E.
- Exercitar DMR, YSF/VW, D-STAR, P25, NXDN e M17, caminhos nativos e crossmode; medição/processamento sem prova ficam PENDENTES. Comparar áudio, latência, CPU e reconexões contra baseline; restore test e rollback antes de produção.
- Status: PARCIAL (SW/ENV de laboratório isolado). Candidato experimental desligado por padrão. Em testes sintéticos, quadros normais preservados byte a byte; em tráfego YSF VD2 → DMR e DMR → DMR, RMS máximo após estabilização de -28,83 e -28,84 dBFS, respectivamente. Controle normal em -25,29 dBFS não acionou a proteção. Testes de rede repetidos após o endurecimento de identidade do stream passaram, assim como antiloop, desbloqueio manual, exceção E e ping-pong de 7 s. Injeção de falha em build exclusivamente de laboratório confirmou EOT, supressão do TX afetado e novo TX normal (30 versus 303 quadros). Não representa falha real induzida em produção.
- Restore ENV: checksums validados, executável anterior exato iniciado em namespace isolado com 15 sockets. Regressão adicional em rede isolada: entradas D-STAR, M17 e P25, saídas D-STAR/M17/P25 e quadros NXDN recebidos. Não é teste da normalização nesses codecs; não cobre entrada NXDN nem VW.
- PROD (piloto autorizado, 2027-01-01): novo executável ativo, flag confirmada, dependências ativas, 15 endpoints fixos de baseline preservados, primeiro ciclo de stream abriu/fechou; nenhum erro crítico observado na verificação inicial. Rollback disponível. Não é aceite funcional de áudio em RF/produção.
- PENDENTES: cobertura de normalização D-STAR, YSF VW, P25, NXDN e M17, validação nativa/crossmode completa, tráfego simultâneo de múltiplos módulos, comparação CPU/latência, rádio real e aceite PROD. Não promover automaticamente.
