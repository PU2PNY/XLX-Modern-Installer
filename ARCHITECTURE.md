# Architecture

Atualizado em: 2026-10-02

## Fluxo autoritativo

1. `start.sh` — launcher recomendado para iniciantes.
2. `install.sh` — motor autoritativo de instalação.
3. preflight e validação de configuração.
4. bloqueio contra sobrescrita de XLXD ativo/restos não resolvidos.
5. revisão final.
6. backup preventivo.
7. preparação de dependências.
8. instalação/configuração do XLXD.
9. Echo opcional.
10. dashboard moderno.
11. **Nginx + PHP-FPM**.
12. APRS/D-PRS nativo.
13. observabilidade/Health/history/self-test.
14. Admin privado e helpers limitados.
15. validação pós-instalação e relatório final.

## Evidência no código

No `install.sh` atual:
- o módulo executado para o web stack é `modules/70-nginx.sh`;
- a validação espera `XLX_EXPECT_WEB_STACK=nginx`;
- serviços verificados incluem `nginx`, `php8.2-fpm` e `xlxd`;
- `nginx -t` faz parte da validação;
- Apache ativo é tratado como condição a verificar, não como stack principal.

O arquivo legado `modules/70-apache.sh` ainda existe no repositório, mas não é chamado pelo fluxo autoritativo atual observado em `install.sh`. Não o trate como arquitetura principal sem nova evidência.

## Componentes

- `vendor/pp5pk-installer/` — base técnica revisada/pinada para XLXD.
- `dashboard/` — painel público, APIs e componentes nativos.
- `control/` — Administração privada, builders e helpers.
- `modules/` — estágios controlados de instalação.
- `observability/` — Health, DMR data/meta, YSF data, analisador passivo de integridade de transmissão, histórico e self-test.
- `tests/` — regressões e contratos.
- `.github/workflows/` — CI e gates.
- `scripts/` — auditoria/manutenção/backup quando aplicável.

## Invariantes

- produção saudável não é ambiente de experimento;
- mudanças críticas exigem rollback;
- nenhuma credencial de produção entra no Git;
- CI não equivale a PROD;
- identidade e posição no painel dependem de evidência real, não inferência;
- atualização de XLXD/dependências críticas exige validação de compatibilidade.

Consulte `PROJECT_MASTER_SPEC.md` para requisitos e `docs/RECOVERY.md` para rollback.

## Helix Voice — fronteira experimental

A integração Helix inicial é uma fronteira de processo, não uma substituição direta do XLXD nem do codec dos rádios.

```text
rádio legado -> XLXD -> backend codec legado -> PCM -> Helix (IPC local)
                                             <- PCM <-
                    -> backend codec legado -> rádio legado
```

Regras:
- backend AMBE/AMBE+2 permanece externo ao núcleo Helix;
- `off` é o padrão;
- `shadow` envia PCM por datagrama Unix não bloqueante, sem esperar resposta;
- `process` só comita PCM após resposta completa e válida;
- falha/timeout do Helix preserva o PCM original;
- ausência de Helix não pode impedir operação de rádio legado;
- nenhum serviço remoto faz parte do hot path de áudio.

A implementação inicial está em `experimental/helix-bridge/` e não é instalada/ativada automaticamente.

## Stereo Tool — fronteira de processo e fundação LAB

Stereo Tool não é dependência do XLXD nem do transcoder legado. A arquitetura aprovada para uma futura integração é:

```text
XLXD / backend legado -> PCM -> xlx-audio-router -> encoder legado
                               |              ^
                               |              |
                               +-- IPC AF_UNIX --> xlx-stereotoold
                                                    |
                                                    v
                                               libStereoTool
```

A primeira implantação em `experimental/stereotool/` contém apenas validação estática de artifact, mock de teste, documentação e referência de hardening. Ela não instala a biblioteca do fornecedor, não altera `xlxd`/`xuvd` e não entra no áudio.

Invariantes:
- biblioteca proprietária somente em processo isolado futuro;
- nenhuma redistribuição de artifact/licença proprietários;
- worker sem `AF_INET`/`AF_INET6` e sem web UI do fornecedor;
- artifact fornecido pelo administrador passa por quarentena, SHA-256, ZIP seguro, ELF/arquitetura/GLIBC/símbolos antes de qualquer load test;
- contexto DSP independente por stream/PTT;
- falta de capacidade produz bypass, nunca fila de voz;
- fail-open sticky por PTT;
- `PROCESS` futuro exige bypass original delay-matched;
- artifact/preset ativo é imutável e troca é geracional;
- autorização comercial/jurídica escrita e licença válida são gates de produção;
- Helix e Stereo Tool não são empilhados automaticamente.

Detalhes e gates: `docs/STEREOTOOL_INTEGRATION.md`.

## TX Turn Guard / anti-ping-pong — candidato experimental

O candidato em `experimental/tx-turn-guard/` adiciona uma política de admissão de **novo stream DV**, não um DSP e não um proxy de áudio. O hook fica no caminho central de `CReflector::OpenStream()` para que DMR, YSF/C4FM e D-Star possam compartilhar a mesma regra depois de validação individual.

```text
header DV -> valida cliente/módulo/stream livre -> TX Turn Guard -> CPacketStream::Open()
                                                     |
                                                     +-- allow -> caminho XLXD existente
                                                     +-- deny  -> header recusado; nenhum stream novo
```

Estado é separado por módulo e protegido por mutex. O relógio usa `std::chrono::steady_clock`. A identidade é `MY`/origem do `CDvHeaderPacket`, não IP/gateway. A sequência rápida `A -> B -> A` arma a dupla; após EOT, somente A/B aguardam 7 s. Terceiro C continua livre e quebra a dupla. O TOT de 180 s não é alterado.

O patch é `off` por padrão e a configuração V1 só é habilitada por ambiente explícito. Keepalive/Wires-X/conexão que não abrem stream DV permanecem fora do hook; comandos que eventualmente usem DV comum precisam de teste específico antes de produção.

O observador `xlx-tx-turn-ai-monitor.py` é processo/timer separado. Ele lê somente eventos técnicos `TXTURN` sem identidade de estação, agrega contadores e pode solicitar análise consultiva à OpenAI. A resposta da IA nunca retorna ao caminho de admissão e não pode alterar timer, permitir ou negar transmissão. Falha de rede/API é operacionalmente irrelevante ao XLXD.

## YSF VW nativo
O candidato em `experimental/ysf-vw/` conserva o datagrama YSF Voice FR em um pacote interno explicitamente marcado. A admissão e o ciclo de vida continuam no XLXD; o roteador entrega esses pacotes somente ao protocolo YSF. O transmissor, peers e outros módulos são excluídos na saída. Não há transcodificação VW ou chamada externa. A chave persistente é lida somente na admissão do header e pode ser alterada pelo controle privado sem reiniciar ou cortar um PTT iniciado.

## Estado transitório autorizado — SoftAMBE (PROD 2026-11-03)
Além da fronteira experimental Helix descrita acima, o runtime XLX026 foi excepcionalmente migrado para o vocoder de PP5PK, **sem recompilar ou substituir XLXD**:
\`\`\`
  D-STAR AMBE ⇄ XLXD (binário original) ⇄ SoftAMBE AMBE ↔ AMBE+2 ⇄ DMR/YSF DN
                                             (127.0.0.1:10100)
\`\`\`
DMR ⇄ YSF DN passa por reempacotamento AMBE+2 próprio do XLXD; não é igualização PCM dentro do SoftAMBE. O backend anterior \`xuvd\` e Helix permanecem arquivados/serviços parados para rollback. O novo serviço \`xlx-softambe\` impede coexecução com xuvd; configuração upstream mantida em \`/opt/xlx-softambe/ambed.conf\`, não no instalador principal. Fonte/prova e rollback no documento \`experimental/softambe/PRODUCTION-20261103.md\`. A descrição antiga de Helix continua válida historicamente e para rollback, não como estado corrente ativo.

## Current runtime after SoftAMBE rollback (2026-11-03)
The preceding SoftAMBE production paragraph is historical, not the current runtime. The operator rejected D-STAR-to-DMR and DMR-to-D-STAR audio quality on SoftAMBE and invoked the pre-agreed rollback. Current audio route: original XLXD core -> xuvd software transcoder (UDP loopback 10100), with Helix shadow observing only. SoftAMBE is installed but inactive/disabled. xuvd is active/enabled across reboots, with the original binary hash unchanged; the XLXD PID and binary hash were preserved. Backup integrity and operational restore were verified. Evidence: experimental/softambe/PRODUCTION-20261103.md, Issue #92, and TEST-054.

## 2026-11-26 — Canary Xombe
A rota observada atualmente é XLXD → AMBED com xombe direto experimental; substitui a descrição histórica de xuvd ativo para este host durante o canary. A arquitetura padrão do instalador continua inalterada. Consulte `experimental/xombe/README.md`.

## Xombe V4 — runtime atual
`xlx-softambe.service` executa AMBED com adaptador xombe V4 via drop-in persistente; `xlx-unified-voice.service` disabled para evitar conflito. Não inferir qualidade RF de ping/frames UDP. XLXD, dashboard e web stack não foram modificados. V3 não usar.

## TOT180 — limite absoluto no ciclo de vida do stream

O limite de 180 segundos pertence ao ciclo de vida comum de DV no XLXD, não ao dashboard nem ao transcoder. O instante inicial é registrado quando CPacketStream abre o stream; CProtocol::CheckStreamsTimeout compara a duração absoluta e o timeout normal de inatividade.

Ao atingir 180 segundos, CProtocol fecha apenas o stream de voz. CReflector mantém a sessão do cliente online e registra temporariamente o endpoint UDP remoto exato (IP + porta). Enquanto houver frames desse endpoint, frames, novos headers, late-entry e promoção de entrada pendente são rejeitados, inclusive se o cliente tentar outro stream ID. EOT libera a trava; se EOT não chegar, 1,6 segundo sem frames DV também a libera.

O caminho compartilhado atende D-STAR/DCS, DMR e YSF. Keepalive e tráfego de controle não são bloqueados. A pausa DMR, o loop-pause YSF, XOMBE/SoftAMBE e o normalizador de áudio são componentes independentes e não devem ser alterados por TOT180. O selo visual LIMIT 180s é apenas informativo; somente a regra no XLXD efetua o corte.

A implementação G3/NAT + XOMBE V13 está em validação na branch `fix/tot180-g3-xombe-v13-20261208`; não considerar ativa em produção até SW/ENV e promoção PROD documentadas.

## SOAK15 — observabilidade passiva complementar

O coletor observability/soak15/xlx026-soak15.py é executado por timer systemd independente a cada cinco minutos durante uma janela finita de 15 dias. Ele complementa Health Monitor/self-test existentes, lê journal e métricas locais e grava JSONL root-only em /var/lib/xlx026-soak15. Não fica no hot path, não abre listeners, não faz chamadas externas e não altera o caminho de rádio. O timer encerra no prazo. Análise diária é uma automação fora do servidor; ações no core permanecem sujeitas aos gates de mudança e rollback.

## Controle privado — SOAK15

A view production/xlx026/controle-index.php consome observability/soak15/xlx026-soak15-control.py através do wrapper allowlisted xlx026-control-helper. O adapter apenas lê /var/lib/xlx026-soak15; não modifica nem aciona serviços. Os dados root-only são enviados somente após sessão administrativa, com downloads em streaming. A UI não faz polling e reutiliza o timer de coleta já existente.
