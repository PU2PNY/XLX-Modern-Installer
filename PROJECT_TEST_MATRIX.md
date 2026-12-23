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

| TEST-017 | HELIX-001/002/003/004/005 | Bridge PCM local preserva fallback legado, shadow sem alteração e processamento somente após resposta válida | SW: contrato C++ PASS. ENV/WartyWallaby: off=fallback=shadow bit-idênticos (SHA-256 `0927cfff...1074f`); shadow 40/40; process single-stream 40/40; Helix ausente fixa stream no legado e entrega 40/40; 2 streams entregam 60/60 com fallback seguro de um stream | PASS (SW/ENV) |

| TEST-021 | UI-010 | Ranking preserva histórico na virada de dia/mês, inclui período anual e mantém persistência no instalador | PR #67: cinco workflows PASS no head `468638a8...`; PROD 2026-10-01: API v3 com `year`, `/ranking` HTTP 200 e botão ANUAL, XLXD PID 1093634 preservado; próxima virada 23:59→00:00 ainda não foi reobservada em PROD | PASS (SW/CI) + PARCIAL (PROD) |

| TEST-028 | UI-011 | Conectados elimina sessões XML duplicadas sem perder protocolo/módulo/sufixo distintos e preserva endpoints brutos para correlação de TX | WartyWallaby: teste específico PASS e `tests/run-all.sh` final com `failures=0`; PR #72 e follow-up de alias PR #73: quatro workflows CI PASS em cada head. PROD XLX026: primeira validação deixou 1 alias duplicado; após alias-before-canonicalization, 106/106 linhas, 0 grupos duplicados, rotas HTTP 200, XLXD PID 1093634 e xuvd PID 3729899 preservados. | PASS (SW/CI/PROD) |
| TEST-029 | UI-012 | Conectados exclui nós DExtra internos do próprio XLXD sem esconder DExtra remoto nem outros protocolos locais | WartyWallaby: teste específico PASS, PHP lint/governança PASS; CallingHome isolado PASS, embora a suíte local completa tenha falhado no harness `mock CallingHome server did not start`. PR #75: quatro workflows CI PASS. PROD XLX026: dry-run 89→84, deploy 84/84, 0 self-DExtra público, D-STAR/DCS + C4FM/YSF legítimos preservados, rotas HTTP 200, PIDs XLXD/xuvd preservados. | PASS (SW específico/CI/PROD); suíte local completa não promovida |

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

| TEST-018 | HELIX-004 / PERF-003 | Latência HXP1 request/reply | WartyWallaby, 2.000 frames: p50 0,085 ms; p95 0,319 ms; p99 0,817 ms; p99,9 1,750 ms; máximo 3,653 ms; nenhum >5 ms | PASS (ENV) |
| TEST-019 | HELIX-004 / REC-001 | Habilitar `process` em produção com áudio real, soak e rollback | bloqueado; transcoder PROD não foi substituído e a proveniência histórica OP25/mbelib do build ativo precisa ser reconciliada | PENDENTE (PROD) |

| TEST-020 | HELIX-001/004 / CORE-004 | Candidato bridge preserva saída do xuvd PROD conhecido-bom | ENV/Warty: corpus sintético nos 4 caminhos (2→1 A/C e 1→2 A/C) bit-idêntico; `shadow` 560/560 observações; corpus PROD de 828 frames reais 2→1 reproduzido com saída bit-idêntica em PROD-binary/off/shadow, 0 falhas | PASS (ENV; entrada adicional derivada de PROD) |

| TEST-021 | HELIX-003/004/006 | Deadline total com peer lento/travado, conexão saturada e header inválido | ENV/Warty: 11 cenários preservam PCM; dribble 5,246 ms e stall 5,229 ms observados; backlog 0,030 ms. Orçamento lógico 5 ms, scheduling pode acrescentar overshoot | PASS (ENV) |
| TEST-022 | HELIX-001/003/004/006 | E2E real AMBED com falha no meio e multi-TX | ENV: off/absent/shadow/shadow-kill bit-idênticos; process 40/40; process-kill 20 Helix + fallback e 40 entregues; uma execução multi entregou 80/80 com Helix 40/40 por stream; PCM baixo/alto isolado vs intercalado idêntico; 600 IDs, RSS 1252→1252 KiB. Repetibilidade é avaliada separadamente em TEST-024 | PASS (ENV, continuidade/isolamento) |
| TEST-023 | BACKUP-002 / REC-001 | Restore binário xuvd em laboratório | Backup→candidato→restore do ELF exato; SHA 4b72dfc7...e58069 e quatro caminhos de codec idênticos após restore. Não valida restore de unit/config/serviço PROD | PASS (ENV, binário) / PENDENTE (PROD, completo) |

Evidência sanitizada reproduzível: [Helix PCM bridge ENV](docs/evidence/helix-pcm-bridge-20260930.json), [wrapper ENV](docs/evidence/helix-pcm-bridge-wrapper-20260930.json) e [repetibilidade multi-TX](docs/evidence/helix-pcm-bridge-repeatability-20260930.json). Apenas métricas/hashes; nenhum áudio, PCAP ou segredo de produção.

| TEST-024 | HELIX-003/006 / PERF-003 | Repetibilidade multi-TX no script E2E completo | Wrapper: ambos 40/40, Helix 4/5 antes de fallback. Três repetições controladas adicionais: 35/34, 2/28 e 18/14 respostas Helix; em todas, 40/40 frames por stream, zero falha de codec e 1 fallback sticky por stream. Continuidade/fail-open PASS; confiabilidade `process` sob contenção PARCIAL; causa raiz não provada | PASS (ENV, continuidade) / PARCIAL (process/performance) |

| TEST-025 | BACKUP-002 / REC-001 / HELIX-004 | Restore completo do caminho shadow em ENV | WartyWallaby 2026-10-01: baseline service PASS → candidate shadow PASS → restore de binário + unit + drop-in/config + serviço; hash final do xuvd legado `4b72dfc7...e58069`; variável Helix removida após restore | PASS (ENV) |
| TEST-026 | HELIX-001/004/007/009 | Shadow em produção preserva XLXD e observa PCM real | XLX026 2026-10-01: XLXD PID 1093634 preservado; xuvd candidate `559f580b...75a243`; Helix/socket ativos. Streams reais observados 18/18, 108/108 e 72/72 `helix_ok`, todos com `helix_fallback=0` e `failures=0` | PASS inicial (PROD, shadow); soak 24 h PENDENTE |
| TEST-027 | HELIX-007/008/009 / PERF-001 | Telemetria/IA e indicador público não entram no hot path | monitor local 30 s; OpenAI a cada 15 min ou mudança de anomalia; primeira análise real retornou estado OK usando somente telemetria técnica; API `/api/helix-status.php` e assets JS/CSS HTTP 200; PHP lint, Python compile, Node syntax e Nginx config PASS. Validação visual por navegador externo ficou PENDENTE porque o túnel do navegador retornou `ERR_TUNNEL_CONNECTION_FAILED` | PASS (SW/PROD endpoint) / PENDENTE (visual externo) |

| TEST-030 | ST-001/006/007/009 | Fundação de validação de artifact Stereo Tool rejeita pacote hostil e não executa biblioteca | WartyWallaby 2026-10-02, branch `feature/stereotool-lab-foundation-v1-20261002`: Python compile + bash syntax + `tests/test-stereotool-foundation.sh` PASS; mock `.so` válido aceito como `READY_FOR_SANDBOX`; símbolos ausentes, ZIP traversal e symlink rejeitados; unit de referência restrita a `AF_UNIX`; nenhum artifact proprietário usado | PASS (SW/ENV, mock) |
| TEST-031 | ST-002/003/004/005/008/010 | Stereo Tool real: SDK oficial, licença/autorização, isolamento, contexto por stream, latency/CPU/RAM, shadow, fail-open delay-matched, chaos, canário e rollback | Não existe artifact/SDK licenciado fornecido no laboratório nesta etapa; produção não foi modificada e `PROCESS` permanece bloqueado | PENDENTE (ENV/HW/PROD) |
| TEST-032 | TURN-001/002/003/004/005/007 | Máquina de estados anti-ping-pong: A→B→A, cooldown 7 s, retry não estende, terceiro livre, módulo independente, `off` bypass | Modelo executável Python versionado; teste unitário C++ direto do `CReflector` na WartyWallaby passou para detecção, cooldown, dois bloqueios, terceiro usuário e bypass. Compilação completa do candidato XLXD 2.5.3 passou em Debian 12; reaplicação limpa do patch versionado é gate separado abaixo. | PASS (SW/ENV lógica/build) |
| TEST-033 | TURN-008 / PERF-001 | IA permanece consultiva e recebe apenas agregados sem identidade/áudio | `xlx-tx-turn-ai-monitor.py --self-test`, `py_compile` e regressão estática impedem campos de callsign/station/RadioID/IP nos eventos `TXTURN` e impedem OpenAI/curl/urllib no patch C++; API remota não participa da admissão do stream. Chamada real da IA deste recurso ainda não foi promovida como evidência. | PASS (SW contrato) / PENDENTE (ENV integração remota) |
| TEST-034 | TURN-006/007 / CORE-004 | Regressão real de DMR MMDVM, YSF/C4FM, D-Star, comandos/keepalives, EOT/timeout, interlink e Live com guard habilitado | e13f4e1: ENV sintético das classes/encoders/decoders DCS, YSF e DMR: admissão/EOT/timeout/TOT PASS. PROD: reconexões nos três protocolos e streams reais sem loop/timeouts nas amostras. RF/comandos/interlink completos e soak não validados. | PASS (ENV sintético) / PARCIAL (PROD) / PENDENTE (HW/interlink/soak) |

| TEST-035 | TURN-008/009 / PERF-001 | Economia e isolamento do observador | Código e13f4e1: três workflows CI PASS; self-test SW/ENV PASS para silêncio, deduplicação e limite900s. PROD local/timer active e quiet sem chamadas; modelo configurado explicitamente, journal4096 máximo. API real deste recurso ainda não acionada. | PASS (SW/CI) / PENDENTE (ENV remoto) |

| TEST-036 | TURN-010/012 | Aviso de espera dentro do box TX sem falso active_count | ENV: WebSocket/snapshot/início/expiry/terceiro/inválido PASS; fixture desktop/box350px PASS. PROD: componente inicializado, transporte e endpoints HTTP200. Primeira dupla real ainda não ocorreu na janela observada | PASS (SW/ENV visual) / PARCIAL (PROD) |
| TEST-037 | TURN-011 / BACKUP-002 | TOT180 e reprodução/restore integral | Base recompilada hash c0283b7f idêntico ao ELF ativo; patch combinado e13f4e1. ENV: restore binary/unit/env/service PASS. PROD: dois rollbacks automáticos restauraram baseline; verificador corrigido, candidato9dce4347 ativo, 13 listeners, xuvd/Helix preservados | PASS (ENV/PROD operação); RF/soak PENDENTE |
| TEST-038 | TURN-008/009 | Observador em produção evita gasto em silêncio | Timer/local active, configuração de modelo explícita, telemetry quiet, zero eventos/zero análises remotas. Self-test de deduplicação e intervalo900s PASS. API real deste recurso não acionada | PASS (SW/ENV/PROD silêncio) / PENDENTE (API real) |

### Continuação final TX Turn Guard — 2026-10-04
Código e13f4e1: CI3/3 PASS; ENV build/lifecycle/protocol classes/TOT/restore/WebSocket/UI PASS. Produção ativada21:36:13 UTC com PID655997; primeira sequência A/B/A/cooldown real, RF/interlink/soak e API real ainda PENDENTES. Evidência: [resultado](docs/evidence/tx-turn-guard-production-20261004.json). Falhas anteriores de timeout/verificação foram registradas; não são classificadas como PASS.

| TEST-039 | VW-001/002/004 | Chave, FICH/tamanho, clonagem, roteador real, UDP bit-idêntico, isolamento origem/módulo/peer, DN EOT e sem transcoder | WartyWallaby: C++/UDP isolado PASS, inclusive hot-disable e VW TOT. PROD: helper como www-data OFF→ON com PID preservado; PHP/helper/visudo PASS; navegador autenticado pendente | PASS (ENV/transporte e PROD controle backend); HW/visual pendentes |
| TEST-040 | VW-003/005 | Baseline exato, guard/TOT e protocolos legados | Baseline 9dce4347 reproduzido; candidato 3991b040; C++ guard e DCS/YSF/DMR admit/EOT/timeout/TOT PASS. PROD: 13 listeners, HTTP200, reconexões e 2 ciclos de stream no canário; xuvd/Helix preservados | PASS (ENV sintético/PROD inicial); RF/soak pendentes |

| TEST-041 | VW-005 / BACKUP-002 | Restore do núcleo e arquivos administrativos | ENV: baseline→candidato→restore, ELF exato e 13 listeners em cada serviço isolado. PROD: backup root-only e fixture restaurando 5 arquivos originais com hash exato; sem executar rollback real na produção | PASS (ENV lifecycle e fixture de arquivos); restore real PROD não executado |

| TEST-042 | VW-002/004 | Diagnóstico distingue VW nativo habilitado de conversão multiprotocolo | PROD: função read-only e snapshot do monitor com VW nativo=true, suporte=true e crossmode VW=false; Python compile e serviço monitor active | PASS (PROD metadados); sem inferência RF |

| TEST-043 | AI-001/002/003/004/005 | Timeout/retry/auth/429/cache e recuperação com limites; texto remoto não executado | 2026-10-27: 7 testes SW locais e ENV isolado no host XLX026 PASS; cópia de PHP/JS lint PASS, Python compile/systemd verify PASS; análise remota de estados agregados completa em staging PASS. Deploy/soak/recuperação de incidente real pendentes até registro posterior. | PASS (SW/ENV isolado); PROD pendente |

| TEST-044 | AI-001/002/003/005 | Ativação de supervisão e indicador verdadeiro | PROD 2026-10-27: API conectada, análise remota completa, timers Result=success, ciclo seguinte sem chamadas extras; endpoint/JS HTTP200; Chrome mostrou IA supervisionando durante TX real; PIDs XLXD/xuvd preservados. Fixture restore de 3 arquivos por hash PASS; restore real de serviço e incidente de recuperação não executados. CI código78365759 validate/regression/debian12-runtime/supervision PASS. | PASS (PROD específico/SW/CI); soak/incidente real PENDENTE |

| TEST-045 | UI-AI-001 / PERF-002 | SVG de leitura e animação sem transform estático !important | 2026-10-27: Node syntax e Python compile PASS em cópia; patch limitado ao SVG do indicador e CSS V4→V5; backup/restore de 2 arquivos por hash PASS. Publicação preservou PIDs XLXD/xuvd. Validação visual em TX real e mobile em andamento; não inferir render de lint. | PASS (SW/arquivos PROD); visual PENDENTE |

| TEST-046 | SOFT-001/002/003/004 | Avaliação SoftAMBE sem instalação: pinneds de origem, modo \`--plan\` offline, recusa de modo inválido/usuário root, sem comandos de instalação ou systemd | SW local 2026-11-03: \`bash tests/test-softambe-lab-only.sh\` PASS no harness isolado; nenhum download/compilação real nessa execução. Evidência do patch/upstream é DOC. | PASS (SW contrato)/PENDENTE (build ENV) |
| TEST-047 | SOFT-002/003/004 | Build reprodutível SoftAMBE em laboratório: checkout de commits, Git blob hash, \`git apply --check\`, \`make NO_FTDI=1\`, sem processo/porta 10100 | WartyWallaby indisponível no SentinelX em 2026-11-03; ambiente isolado ainda não executou build. | PENDENTE (ENV) |
| TEST-048 | SOFT-001/005 / CORE-004 / BACKUP-002 | Comparação auditiva A/B + medição p95/p99, clipping, CPU, RAM, 1/2/4 streams, isolamento DMR↔YSF, licenças e restore de serviço | Sem candidato integrado nem validação com rádios reais/restore. Nenhuma alteração do XLXD ou xuvd foi efetuada. | PENDENTE (HW/ENV/PROD) |

| TEST-049 | SOFT-003/006/007 | Clone fixo, integridade do patch, build SoftAMBE em isolamento sem root e frame sintético bidirecional | 2026-11-03, host PROD apenas ambiente de compilação isolado: PP5PK commits eff7972/f10f91b, blob dca3f9, make -j2 NO_FTDI=1 PASS, ELF SHA 59cbb5, keepalive e frames sintéticos 1→2/2→1 PASS na interface 127.0.0.2. Sem ENV independente. | PASS (SW realizado no host PROD), ENV PENDENTE |
| TEST-050 | SOFT-007 / BACKUP-002 | Backup e restauração funcional do transcoder anterior | PROD: backup /opt/xlx026-backups/SOFTAMBE_PRE_SWITCH_20261103_191457Z; SHA256, tar e extração/compare PASS. Primeira tentativa systemd falhou por modo 0700 de diretório; rollback real restaurou xuvd + Helix active, preservou XLXD PID1298. Após correção de diretório, segunda promoção passou. | PASS (PROD restore do transcoder), teste total de disaster recovery PENDENTE |
| TEST-051 | SOFT-006/007 | Ativação isolada SoftAMBE sem regressão imediata de core/web | PROD: serviço xlx-softambe active/enabled PID7092, UDP127.0.0.1:10100, xuvd e Helix inactive/disabled, monitor Helix desabilitado, XLXD PID1298 inalterado. AMBEDPONG PASS; log de quatro streams com 0 timeouts por amostra (0/211,0/221,0/96,0/90); /, /ao-vivo, /modulos HTTP200. Sem verificação RF. | PASS (PROD técnico pontual), soak PENDENTE |
| TEST-052 | SOFT-008 | Qualidade e inteligibilidade de voz AMBE↔AMBE+2 em rádios reais e DMR↔YSF DN inalterado | Sem teste auditivo/RF; operador ainda não avaliou ganho/timbre, clipping/EOT e vários rádios. Config upstream EQ=0 nos dois caminhos. | PENDENTE (HW/OPERATOR) |

| TEST-053 | SOFT-006/007/008 | Observação passiva de streams e falhas após ativação, exclusivamente na produção conforme autorização OPERATOR | PROD 2026-11-03: 23 aberturas e 23 encerramentos de canais SoftAMBE; 22 estatísticas consistentes com 4 eventos contados de timeout em 10.389 pacotes, uma indica 2/1 e foi excluída de qualquer razão. Não classificar os eventos como drops: fonte disponível no host registra transcodificação lenta, mas não há equivalência comprovada fonte→ELF; maior máximo de latência por stream 103ms; zero erros registrados no SoftAMBE e zero keepalive timeout XLXD na janela. HTTP200 em 4 páginas, XLXD/SoftAMBE PIDs preservados, backup SHA PASS. Teste auditivo HW e soak não executados. | PASS (PROD observabilidade pontual) / PARCIAL (estatística anômala) / PENDENTE (HW) |

| TEST-054 | SOFT-007/009/010 / BACKUP-002 | Rollback PROD após rejeição auditiva explícita do operador | 2026-11-03 OPERATOR: SoftAMBE D-STAR⇄DMR considerado “horrível”. PROD: backup SHA e tar PASS; \`ROLLBACK.sh --apply\` PASS, xuvd PID31974 active/enabled, Helix shadow PID31954 active/enabled, SoftAMBE inactive/disabled; XLXD PID1298 inalterado (SHA3991b040...), xuvd SHA d3ea28ef..., socket UDP 127.0.0.1:10100 xuvd. Fluxo real xuvd AMBE+2→D-STAR 201 frames / failures=0; 3 HTTP200. A melhora subjetiva pós-retorno requer OPERATOR. | PASS (PROD restauração técnica) / PENDENTE (OPERATOR escuta pós-rollback) |

| TEST-055 | MBELIB-001/002/003 | Confirmar uso de funções mbelib no xuvd e necessidade real de biblioteca externa | DOC: upstream szechyjs/mbelib@9a04ed5, versão 1.3.0, README/mbelib.h/COPYRIGHT auditados; código xuvd inclui mbelib.h e usa extensões OP25. PROD somente leitura: ELF xuvd SHA d3ea28ef..., nm mostra símbolos mbe_initMbeParms / mbe_dequantizeAmbe2400Parms / mbe_synthesizeSpeech; ldd/readelf sem NEEDED libmbe.so; xuvd ativo, SoftAMBE inativo. **Não identifica upstream byte-identical, nem valida melhora audível.** Nenhuma mutação de produção. | PASS (DOC e inspeção PROD), PENDENTE (SW comparativo, HW áudio) |

| TEST-056 | UI-013 / UI-008 | Build en/es/fr/de/it das páginas centrais sem frases portuguesas catalogadas, sem fragmentos mistos, com `data-label` traduzido e sintaxe JS/PHP válida em todos os arquivos gerados; widget de clima com texto es/fr/de/it para todos os rótulos | SW local 2026-11-09: `bash tests/test-dashboard-core-i18n.sh` PASS; `tests/test-native-i18n.php` PASS (rsync simulado localmente); demais testes de i18n/rotas PASS. Sem validação visual em navegador real. | PASS (SW) / PENDENTE (visual ENV/PROD) |
| TEST-057 | UI-014 / UI-015 / PERF-004 | Gateway desconhecido em todos os idiomas, `mb_strtoupper` em live.php, locução genérica por nome do refletor, guarda anti-laço do selo Helix e pausa em aba oculta | SW local 2026-11-09: verificação Node das funções extraídas de builds pt-BR/en/es/de (rótulo traduzido reconhecido; “XLX026” → “XLX 0 26”); PHP confirma igualdade `GATEWAY NÃO IDENTIFICADO`; `test-helix-shadow-monitor.sh` PASS. Sem medição de CPU em navegador real. | PASS (SW) / PENDENTE (ENV/PROD) |


| TEST-059 | UI-017 / PERF-001 / UI-002 | Layout responsivo de 1–5+ TX, isolamento dos cards e MTR escalonado | SW/CI 2026-11-16: `tests/test-live-multi-tx-layout.sh` incluído em `run-all.sh`; XLX Modern Installer CI #830 PASS, Debian 12 runtime gate #433 PASS, Production parity #216 PASS e Stream identity #469 PASS. ENV WartyWallaby: fixture sintética count=1..5 PASS; desktop 1920×824 com 5 cards em 2 colunas (589 px), 3 linhas, overlapPairs=0 e sem overflow; mobile 390×844 em 1 coluna, overlapPairs=0 e sem overflow. Nenhuma transmissão sintética em PROD. | PASS (SW/CI/ENV visual) / PENDENTE (PROD) |
| TEST-060 | UI-018 / UI-019 / UI-020 | CSS genérico v5 carregado por último; rótulos de módulo/protocolo só de exibição com lógica em letra/chave canônica; ausência de vazamentos XLX026 | SW 2026-11-24: `tests/test-generic-replica-labels.sh` incluído em `run-all.sh` + `tests/regression-stream-identity.php`; `php -l`/`node --check` nos arquivos alterados. ENV/PROD/HW não validados (revisão humana pendente). |

| TEST-061 | XOMBE-001/002 | Build, UDP, ganho, rollback | SW/ENV: 88 testes upstream sem patch; 800 frames adapter; v3 100 frames isolados, sem clipping sintético; restore original 40 frames isolados. PROD ping PASS; OPERATOR D-STAR bom antes de v3; HW v3 e instalação integral pendentes. | PARCIAL |

| TEST-061 | XOMBE-001/002 | Build reproduzível, CTest, UDP, runtime | SW 2026-11-26: AMBED V4 build PASS; xombe CTest 88/88 PASS (ganho opt-in desligado por padrão). ENV WartyWallaby: 100 frames UDP isolados PASS. PROD: V4 ativo, ping PASS, XLXD PID 1298 preservado; HW auditivo V4 pendente. | PASS SW/ENV/PROD runtime; PARCIAL HW |

| TEST-062 | CORE-006 / XOMBE-003 | Validar pin e checksum do instalador, compilar o core de referência a partir dos patches e reproduzir o Xombe V9 com SHA-256 comparado ao executável ativo | `test-vendored-installer.sh`, `scripts/build-xlxd-recovery.sh`, `experimental/xombe/build.sh` | PASS (ENV builds, hashes, 88 CTest e TX guard C++) / PENDENTE (instalação e recuperação integrais) |
| TEST-063 | UI-021 / DATA-002 | XML incompleto e vazio, posição da coluna, tradução nos seis idiomas, certificado e consulta com e sem base | `test-xml-snapshot.py`, `regression-stream-identity.php`, `test-dashboard-long-texts-i18n.sh` | PENDENTE (navegador e instalação integral) |
| TEST-064 | DATA-003 / UI-010 | Coletor Ranking V2 reconhece aberturas XLXD legadas e atuais, inclusive sufixo opcional, preservando a base persistente | SW WartyWallaby: 4/4 fixtures PASS; CI PR #123/head `cdb5c612`: Installer CI, Debian 12 runtime, Production parity e Stream identity PASS; PROD somente leitura: parser candidato reconstruiu 607 pares concluídos do journal de 03/12, sem gravar dados | PASS (SW/CI/PROD somente leitura) / PENDENTE (deploy e catch-up) |

| TEST-065 | DMR-PAUSE-001 | Dois episódios em até 300 s, três SIDs curtos por login, bloqueio de nova abertura/late-entry, keepalive, outro operador, YSF/DCS, publicação do prazo, expiração, painel e ativação | SW Chromium: limites, SIDs, expiração e 05:00→04:59 PASS; CI PR #127: 4/4 workflows PASS; ENV WartyWallaby: build reproduziu SHA candidato, teste unitário e reflector/UDP/status PASS; PROD 2026-12-06: binário candidato, env ativo, runtime dir 0755, 13/13 portas UDP, API HTTP 200, 108 conexões e módulos A–E sem TX; backup restore-to-temp PASS. Nenhum evento real de pausa foi observado em PROD | PASS (SW/CI/ENV/PROD ativação) / PENDENTE (HW e restore completo) |
| TEST-066 | TOT-001 | Build combinado G3/NAT + XOMBE V13 + DMR TX Pause + YSF keep-link; limite 179/181 s com frames recentes; D-STAR/YSF/DMR; novo stream ID bloqueado no mesmo endpoint; EOT/1,6 s ocioso liberam; endpoint distinto não afetado; cliente permanece conectado; timeout normal e regressão DMR preservados | SW/ENV WartyWallaby 2026-12-08: build limpo PASS, SHA-256 `6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f`; TOT180 sintético DCS/YSF/DMR PASS; regressão DMR pause PASS. PROD 2026-12-08: XLXD PID 779305/hash candidato ativo, API saudável, 13 portas fixas presentes, XOMBE PID 2356478 e normalizador DMR PID 634429 preservados; DMR TX Pause e Turn Guard mantidos; backup antigo/restore-to-temp/rollback --check PASS | PASS (SW/ENV e deploy/integridade PROD); PENDENTE (HW/RF: evento TOT180 real, cliente permanece conectado e soak) |

| TEST-065 | UI-022 | Limites 0–4, 5–6, 7–13, 14–16 e 17–18 segmentos; alerta inicia em 17; não alerta em 16; um alerta por stream; encerramento do TX limpa o aviso; timeout de 7.000 ms; rótulo inline após o último LED; responsividade e reduced-motion | `tests/test-tx-audio-quality.sh`, `tests/test-dashboard-i18n.sh`, `tests/test-dashboard-locale-key-parity.php` + validação visual/sintética no navegador | SW PASS (CI + 6 localidades); PROD UI PASS (sintético); HW áudio real pendente |
| TEST-067 | UI-023 | Fonte do rótulo 9 px desktop/8 px mobile sem mudança dimensional; amarelo contínuo; transição amarelo→azul/verde mantém RUIM por 3.000 ms; reentrada reinicia; vermelho prevalece; fim de TX/troca de stream/VU obsoleto limpa; segmentos permanecem em tempo real | `tests/test-tx-audio-quality.sh` + validação visual desktop/mobile e simulação de estados | SW/CI PASS (#934, #537, #283, #574); PROD/Browser PASS; HW real amarelo não observado |
| TEST-068 | UI-024 | Popup vermelho sem timeout; permanece após 7 s enquanto TX ativo; encerra quando TX termina; alertas simultâneos removem apenas a estação encerrada; troca de stream limpa a entrada anterior; um alerta por stream | `tests/test-tx-audio-quality.sh` + teste Node isolado do app.js de produção + validação HTTP/browser | SW/CI PASS (#943, #546, #291, #582); ENV/PROD PASS (Node lifecycle e sintaxe; HTML e JS públicos HTTP 200); HW: transmissão real não observada durante a verificação (histórico; supersedido por TEST-069) |
| TEST-069 | UI-025 | Amostra RMS vermelha nova abre/renova popup por 7.000 ms; timestamp repetido não renova; sem novo vermelho expira apenas o stream; novo vermelho após expiração reabre; fim de TX/troca de stream cancela imediatamente; streams simultâneos têm timers independentes; peak-hold isolado não dispara | `tests/test-tx-audio-quality.sh` + teste Node com relógio/timers falsos + teste isolado do app.js de produção + validação pública/browser | SW/ENV/PROD PASS; GitHub Actions CI #950, Debian runtime #553, Stream identity #589 e Production parity #296 PASS; navegador público HTML/JS HTTP 200; HW real vermelho não observado |

| TEST-070 | UI-026 | 10 ícones SVG inline nos links existentes do menu de produção; `currentColor` nos temas; rótulos, hrefs, ordem e estado ativo preservados; nenhum comportamento de rádio/runtime adicionado | `tests/test-xlx026-nav-icons-patch.sh`; PHP lint e verificação HTTP/DOM em produção; validação visual desktop/mobile nos dois temas | PASS (DOC/PROD HTML/rotas); PENDENTE (CI/visual browser) |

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

### TEST-075 — resultados SW/PROD (2026-12-22)

- SW/CI: 8/8 check-runs concluídos com sucesso: validate, regression, parity e Debian 12 runtime em duas execuções.
- Parser real: amostras do journal XLXD para YSF e DMRMmdvm reconhecidas; DExtra com endpoint local 82.152.175.30 excluído; DExtra remoto mantido.
- Idempotência: replay dos mesmos eventos em cópia de teste não aumentou a contagem; nenhum IP/endpoint foi gravado no schema.
- Integridade TX: na cópia de teste, todos os 160.512 IDs TX do backup permaneceram presentes após executar o candidato; uma sessão nova do journal foi adicionada.
- PROD: coletor oneshot exit 0; timer, XLXD, Nginx e PHP-FPM active. Página Ranking e API HTTP 200. HTML contém os dois cartões e os cinco filtros exatamente uma vez.
- Dados observados: 7 dias — 5.561 conexões / 5.022 desconexões; ontem — 772 conexões / 665 desconexões, 171 estações únicas conectadas / 159 desconectadas.
- Cobertura: desde 15/12/2026; Hoje/Ontem/7 dias completos; mês/ano parciais. A limitação é exposta no JSON e na interface.
- Rollback: backup SQLite consistente, restore-to-temp e ROLLBACK.py --check: PASS. Nenhum serviço foi reiniciado.
- Visual: captura de tela e confirmação em navegador desktop/mobile permanecem PENDENTES; HTTP/HTML não substituem inspeção visual.

## TEST-076 — CORE-007: correlação RTT AMBEd por PID

- Evidência PROD somente leitura (janela de 7 dias em 2026-12-23): 8.002 resumos de streams; 2.271 com ao menos um descarte de overrun; 24.354 quadros descartados. Um stream curto registrou 120 descartes em 167 quadros enviados, pico de buffer 135. Os dados comprovam descartes, não atribuem todos eles ao erro RTT.
- Inspeção DOC: Phase 3 sobrescrevia `m_StatsTimer` a cada envio; Phase 1 media cada resposta usando esse único timer, apesar de a resposta trazer PID. A medição não era necessariamente do mesmo pedido.
- SW: patch aplicado sem conflito sobre `ik4nzd/XLXD-2.6.0@a79a3bf8d883bd35911a34648d71e6980726b4e8`; build completo `make -j2` PASS em cópia isolada. Binário de laboratório SHA-256 `074e982f1c380a59aef77e573347614b0ee01c37f51aab7204d00ae53c135080`.
- SW: teste de correlação por PID com respostas fora de ordem, wrap de PID e limpeza de timestamp PASS; verificações estáticas de inserção antes do UDP send e limpeza nos caminhos de resposta, descarte, liberação e close PASS.
- PROD: nenhuma alteração. O binário ativo SHA-256 `87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea` coincide com o backup retido; o build da árvore-fonte disponível produziu `0d69b85f...` e o candidato da integração 2026-12-21 produziu `9caf0a96...`. A proveniência exata do executável ativo continua não reconciliada.
- HW/RF: não testado. A correção não está homologada para produção e não prova, isoladamente, a causa de todos os descartes.
- Gates pendentes: reconciliar fonte/build do binário ativo; repetir build pinado em staging independente; testar D-STAR, DMR e YSF com quadros simultâneos, respostas fora de ordem, atraso, perda, PID wrap, descarte e fechamento; soak e comparação de RTT/jitter/drops/áudio; backup e rollback comprovados antes de qualquer promoção.


### Complemento TEST-076 — validação adicional (2026-12-23)

- GitHub Actions no head do PR: 3/3 workflows PASS — Debian 12 runtime gate, Installer CI e Stream identity regression. Branch 13 commits à frente e 0 atrás de main.
- Testes focados executados no host: per-PID/out-of-order/PID wrap/cleanup PASS; softAMBE lab-only contract PASS (ENV_AUDIO não executado); TX turn guard PASS; Helix shadow monitor PASS; Helix PCM fallback PASS; Helix PCM total deadline PASS.
- Execução manual da suíte integral `tests/run-all.sh`: TIMEOUT após 180 s; resultado incompleto, não classificado como falha. O workflow CI de regressão terminou com sucesso.
- Binário ativo identificado por SHA-256 `87b46acb...` e Build ID `8756ae36...`; cópia de backup idêntica. Build 2026-12-07 `0d69b85f...` e candidato DMR_AUTH 2026-12-21 `9caf0a96...` são diferentes. Não há snapshot de fonte/manifesto que reproduza o binário ativo.
- Inspeção de `CCodecStream::Task()`: executável ativo contém duas chamadas a `CTimePoint::DurationSinceNow()`; build de laboratório corrigido contém uma. Compatível com a presença da medição RTT antiga e do cronômetro de timeout, mas sem resolver a revisão exata do fonte ativo.
- PROD permaneceu inalterada. XLXD e softAMBE ativos, sem reinício; hash do executável em produção preservado.


### Component provenance reconciliation (2026-12-23)

- Compared the complete demangled disassembly of the active `/xlxd/xlxd` against a clean unpatched build of `ik4nzd/XLXD-2.6.0@a79a3bf8d883bd35911a34648d71e6980726b4e8`.
- All 30 `CCodecStream::*` methods match exactly after normalizing relocation addresses (30/30 identical). In particular, `CCodecStream::Task()` has 997 identical normalized instructions and retains the shared-timer RTT path.
- This reconciles the source basis for the class touched by the patch. It does **not** reconcile the entire XLXD executable: the whole binaries differ in many other protocol, DMR and stream functions, and the active build's complete source/flags remain unavailable.
- Do not replace the complete production executable with the lab build from upstream a79; doing so would risk reverting unrelated DMR/YSF, stream and protocol changes. A production-safe promotion still requires recovering/reconstructing the exact full source/build for the active executable, or a separately reviewed method to integrate the class change without replacing unrelated code.


### Final reproducibility gate (2026-12-23)

- Corrected the patch file's missing final newline; GitHub now stores it with the newline and `git apply --check` accepts it.
- Executed the documented `build-lab.sh` from a fresh clone of the PR branch as an unprivileged user. The script cloned pinned upstream source, checked out the exact commit, applied the patch, ran the focused test, completed the full XLXD build and exited 0.
- Final laboratory binary SHA-256: `074e982f1c380a59aef77e573347614b0ee01c37f51aab7204d00ae53c135080` (1,883,432 bytes).
- Final patch head CI: 3/3 PASS — Debian 12 runtime gate, XLX Modern Installer CI, Stream identity regression.
- The earlier manual `tests/run-all.sh` timeout remains INCOMPLETE; it is not converted into PASS or FAIL.
- This remains a laboratory artifact only. No service, production executable, configuration or live protocol was changed.


### TEST-076 — complemento de proveniência e suíte (2026-12-23)

- SW/disassembly: ELF ativo `87b46acb...` versus baseline preservado `786269c7...`: 5 funções mudaram, todas da implementação DMR MMDVM Talker Alias; 5.688 corpos de função coincidem.
- DOC/SW: checkout de fonte disponível está em upstream a79 com alterações locais em `cgatekeeper.cpp` e `main.h`. Build isolado com RTT patch produziu `eed091c3...`, não reproduz o ELF ativo. O baseline `786269...` difere materialmente de build limpo a79; fonte completa e flags de produção não foram recuperadas.
- Suíte completa manual: INCOMPLETA. Execução interrompida após 224,33 s para evitar contenção de CPU no VPS de produção; os testes mostrados antes da interrupção passaram. Não classificar como PASS nem FAIL.
- CI: 3/3 workflows PASS no head anterior do PR #171 (Debian 12 runtime, Installer CI, Stream identity regression).
- PROD: nenhuma alteração; XLXD PID 667317 e softAMBE PID 2356478 ativos, `NRestarts=0`, hash do XLXD preservado.
- Gate de promoção continua PENDENTE: recuperar fonte/receita exata do baseline, staging independente, testes D-STAR/DMR/YSF concorrentes e fora de ordem, soak, métricas antes/depois e rollback comprovado.


### TEST-076 — atualização de testes de reconstrução (2026-12-23)

- SW PASS: `port-g3-tot180-vw.py` aplicou e compilou no pinned XLXD 2.6.0/G3/TOT180.
- SW PASS: DMR pause, repetitive burst e TOT180 em DCS, YSF e DMR-MMDVM.
- SW PASS: VW sintético com opt-in, chave inválida, tamanho inválido, wire cloning, roteamento UDP idêntico de header/voice/EOT, isolamento por owner/module, rejeição de DN EOT e sem transcoder.
- SW PASS: Wires-X DX/ALL/SEARCH/CONNECT/DISCONNECT.
- SW NÃO PASS de proveniência: baseline SHA `113cc5e9...` versus esperado `786269c7...`; manifesto 198/202 iguais e quatro métodos YSF diferentes.
- Talker Alias patch não foi aplicado na execução que reportou hunk inválido; hunk corrigido e aguarda nova CI. Não inferir teste ativo/RTT como PASS.
- Nenhuma validação HW/PROD de VW ou áudio foi realizada.


### TEST-076 — resultado final da reconstrução e candidato RTT (2026-12-23)

- SW: compilação integral do candidato RTT PASS; teste focado de correlação por PID, respostas fora de ordem, wrap de PID e limpeza PASS. Candidato SHA-256 425ec0a3d6b9bfd0e2c92f0217be8a680e68ce0f69977480457ab2ebcb4098c1.
- SW: testes DMR pause, rajada repetitiva, TOT180 DCS/YSF/DMR-MMDVM, DG-ID/keepalive, Wires-X e transporte VW sintético PASS. Isso não comprova áudio RF.
- Proveniência baseline: build candidato SHA 113cc5e91a513ce044eb8570b265c0479c531e9c8f4f4789c14fe174593261cf, esperado 786269c7...; hash NÃO coincide. Manifesto: 198/202 funções específicas coincidem; divergências em quatro métodos YSF VW (IsValidConnectPacket, IsValidDvPacket, OnVwPacketIn, RxTask).
- Proveniência ativo/DMR TA: build candidato SHA 8f68959a5c78421d92803f264f5efda1f187511c2c64e8d5abb07878e1435601, esperado 87b46acb...; hash NÃO coincide. Manifesto: 198/203 funções coincidem; quatro métodos YSF VW e CDmrmmdvmStreamCacheItem::CDmrmmdvmStreamCacheItem() divergem.
- A patch VW nativa de PP5PK não se aplica ao perfil G3/TOT baseado em a79. O port G3/TOT é somente candidato de laboratório e não representa o código VW de produção.
- CI: Debian 12 runtime gate, Installer CI e Stream identity regression PASS. O workflow de reconstrução termina em FAIL/INCOMPLETE pelos hashes divergentes, embora compile e execute os testes focados.
- Suíte completa manual tests/run-all.sh: INCOMPLETA após interrupção em 224,33 s para evitar contenção de CPU no VPS ativo.
- PROD: não alterada. Nenhum serviço reiniciado; nenhum teste RF/áudio ou soak foi executado. Não classificar o candidato como homologado.
- Bloqueios: recuperar fonte exata das quatro funções YSF VW e da função DMR TA; staging independente; testes concorrentes e de áudio; soak; medições antes/depois; backup/restore e rollback comprovados.


### TEST-077 — CORE-007 linhagem, suíte geral e gates ENV/HW (2026-12-23)

- SW PASS: GitHub Actions Debian 12 runtime gate 51388628159; inclui tests/run-all.sh, paridade de produção, certificados/APRS e snapshot Health.
- SW PASS: Installer CI 51388628078 e Stream identity regression 51388628122.
- SW PASS: candidato RTT SHA 425ec0a3d6b9bfd0e2c92f0217be8a680e68ce0f69977480457ab2ebcb4098c1; teste focado PID, respostas fora de ordem, wrap e cleanup.
- SW PASS: testes sintéticos DMR pause/burst, TOT180, DG-ID/keepalive, Wires-X e VW transport.
- SW FAIL fechado: reconstrução baseline 113cc5e9... não coincide com 786269...; reconstrução ativa 8f68959a... não coincide com 87b46... . Quatro funções YSF e um construtor DMR TA continuam divergentes.
- DOC/ENV: patch nativo VW tem origem confirmada em PP5PK/xlxd@e69f2dc, mas essa revisão 2.5.3 e seu binário histórico não são equivalentes ao baseline atual.
- ENV PENDENTE: sem VPS staging independente; WartyWallaby é público/ativo e não foi usado.
- HW PENDENTE: sem teste de áudio RF real ou soak.
- PROD: nenhuma alteração; XLXD/softAMBE ativos, NRestarts=0, hash XLXD 87b46acb...
