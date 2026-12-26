# Decisões técnicas canônicas

## DEC-2026-09-21-001 — Produção saudável é baseline, não laboratório
O estado de produção relatado como perfeito em 2026-09-21 deve ser preservado. Pesquisa de fórum, versão nova ou refatoração não justificam alteração direta.

## DEC-2026-09-21-002 — Documentação antes de mudança funcional
A governança atual será aplicada em branch/PR separada, sem tocar no servidor ou no runtime de produção.

## DEC-2026-09-21-003 — CHANGELOG existente é o histórico canônico
Não criar `PROJECT_CHANGELOG.md` duplicado. O histórico oficial permanece em `CHANGELOG.md`.

## DEC-2026-09-21-004 — Evidência separada
Relato do operador, código, CI, staging e produção são níveis distintos. Nenhum é promovido por inferência.

## DEC-2026-09-21-005 — Atualização do XLXD exige validação
Não atualizar XLXD apenas por número de versão. Compatibilidade de D-Star/DMR/YSF, áudio/transcoding, interlinks e dashboard deve ser testada antes.

## DEC-2026-09-21-006 — Backlog de fórum não é ordem de execução
Itens de comunidade ficam em `docs/RESEARCH_BACKLOG.md` até existir evidência local, critério de aceitação, teste e rollback.

## DEC-2026-09-23-007 — Timeout administrativo deve ser específico da rota
Quando uma manutenção administrativa validada (ex.: reconstrução atômica do RadioID) exceder o orçamento FastCGI público, a correção preferida é uma janela adicional limitada à rota privada. Não aumentar o timeout global do dashboard/APIs apenas para acomodar a operação administrativa.

## DEC-2026-09-28-008 — Documentos canônicos ficam na branch principal
Os documentos de governança obrigatórios devem existir no `main` mantido, não apenas em branch lateral. Drift documental que descreva Apache/dry-run como estado atual deve falhar em teste automatizado enquanto o fluxo autoritativo permanecer Nginx + PHP-FPM.

## DEC-2026-09-30-009 — Orçamento total Helix IPC V1
A instrução explícita desta continuação limita XLX_HELIX_TIMEOUT_MS a 1..5 ms.
Ela substitui o aumento anterior para 10 ms descrito na branch.
O cliente usa uma única deadline monotônica desde a conexão até a resposta completa,
com socket não bloqueante e fallback sem alterar PCM. Não renovar o timeout a
cada leitura parcial. Linux pode produzir overshoot de wall-clock por scheduling;
nenhuma resposta recebida após a deadline pode substituir o PCM legado.
Não mudar DSP, codec, XLXD ou transcoder de produção para testar esse requisito.

## DEC-2026-10-01-010 — Conectados usa sessão pública canônica sem perder endpoints brutos
O XML do XLXD pode expor múltiplos `NODE` para a mesma identidade durante reconexões. Para a página e os contadores públicos, duplicatas com o mesmo indicativo, sufixo, protocolo e módulo são consolidadas em uma única sessão: vence a linha com `last_activity` mais recente e, em empate, `connected_at` mais recente.

A lista bruta permanece separada para `active_and_history()` e correlação de TX/endpoint. A correção não altera XLXD, protocolos, áudio, transcoder ou sockets; é uma normalização de apresentação/contagem do dashboard.

## DEC-2026-10-01-011 — Alias de indicativo entra antes da contagem pública
A validação PROD da correção de Conectados encontrou um caso adicional: um `NODE`
com indicativo histórico e outro com o indicativo atual eram convertidos para a
mesma identidade pública somente depois da primeira canonicalização. Resultado:
a primeira implantação reduziu fortemente os duplicados, mas ainda deixou 1 grupo.

Regra: quando houver identidade já resolvida pelo diretório/alias, a chave canônica
deve usar essa identidade resolvida antes da contagem pública. Em produção XLX026,
onde existe normalizador RadioID local anterior ao JSON final, o alias é aplicado à
cópia pública antes de `canonical_connections()`. A lista bruta permanece intacta
para correlação TX/endpoint.

## DEC-2026-10-01-012 — Nó DExtra interno do XLXD não conta como estação
A captura PROD mostrou cinco entradas `DExtra` do indicativo do operador, uma por
módulo A–E, todas originadas do mesmo endereço usado no `ExecStart` do próprio
XLXD, com `Via` e `Peer` vazios e sem atividade posterior ao instante de criação.
Essas entradas são nós internos do refletor, não cinco estações conectadas.

A lista pública deve remover somente o caso comprovado: protocolo DExtra +
endpoint igual a um endereço local do XLXD + `Via` vazio + `Peer` vazio.
O endereço do XLXD é obtido localmente da unit systemd; não usar DNS ou API
externa no hot path. A lista bruta continua intacta para correlação de TX.

## DEC-2026-10-02-013 — Stereo Tool começa como fundação LAB isolada
Stereo Tool é código proprietário, stateful e potencialmente pesado. A primeira implantação aprovada contém apenas validação estática de artifact, mock, documentação, testes e referência de hardening; ela não instala o produto, não modifica `xlxd`/`xuvd` e não altera o áudio de produção.

A integração runtime futura deve usar processo separado e IPC local. O worker não pode expor rede Internet/web UI do fornecedor; falha deve resultar em bypass para o PCM original, e `PROCESS` só pode existir depois de delay-matched fail-open, contexto por stream, benchmark, chaos/rollback e autorização comercial/jurídica escrita para o uso multiusuário. `READY_FOR_SANDBOX` não autoriza `SHADOW` nem `PROCESS`.

Helix e Stereo Tool mantêm gates independentes. Não usar o Stereo Tool para mascarar a confiabilidade ainda parcial do `process` Helix nem empilhar ambos automaticamente no hot path.

## DEC-2026-10-04-014 — Anti-ping-pong usa regra local determinística e IA apenas consultiva
O objetivo é criar espaço real de câmbio sem impor um lockout global. A V1 identifica, por módulo lógico, alternância rápida `A -> B -> A`; após a detecção, o EOT de um membro inicia uma janela de 7 s na qual somente a dupla A/B fica inelegível para novo stream DV de voz. Terceiros permanecem livres e quebram o estado da dupla. Tentativas negadas não prolongam o cronômetro e o TOT de 180 s permanece separado.

A decisão de admitir ou negar stream deve ocorrer localmente no XLXD, usando relógio monotônico e a identidade `MY`/origem, nunca API externa. Keepalive, conexão, Wires-X/controle fora de stream e demais pacotes que não abrem DV não entram no bloqueio. Se algum protocolo usar stream DV comum para comando legítimo, a exceção depende de evidência ENV e teste específico.

A IA é observadora: recebe somente contadores técnicos agregados e pode sugerir revisão de limiares/falsos positivos. Não recebe áudio, conteúdo de voz, indicativos, RadioID, IP ou payload e nunca participa da decisão em tempo real. O recurso fica `off` por padrão até gates de DMR, YSF/C4FM, D-Star, backup e restore.

### Continuação 2026-10-04 — economia do observador
Silêncio ou resumo idêntico não geram consulta. Mudança de avaliação não pode furar o limite de 15 minutos entre tentativas. A regra local permanece independente da API. Teste C++ deve exercitar a sequência completa admit/EOT, além dos casos de estado preparado.

## DEC-2026-10-23-015 — VW nativo e chave local
Adicionar VW somente como transporte YSF nativo, preservando quadros completos e a admissão central. Não interpretar Voice FR como AMBE+2 nem prometer conversão multiprotocolo. Chave root-owned aplicada apenas a novos PTTs, sem polling/restart; padrão OFF. Preparação e testes em laboratório antes de produção.

## DEC-2026-10-27-016 — Supervisão técnica e recuperação auxiliar limitada

A solicitação do operador autoriza supervisão contínua. Conectividade OpenAI não equivale a análise. Timeout de 8s foi reproduzido entre respostas HTTP200 com a mesma chave. Implementar diagnóstico sanitizado, repetição transitória limitada, recuperação rápida sem consultas saudáveis extras e supervisão agregada fora do áudio. IA produz recomendações; somente política local fixa pode iniciar três auxiliares em failed por duas amostras, com cooldown/limites. Proibido executar texto remoto. Rádio, codecs, TOT e segurança permanecem fora dessa política. Recurso opt-in, nomes específicos XLX026; documentação em observability/ai-supervisor/README.md.

## DEC-2026-10-27-017 — Figura de leitura IA leve e decorativa

Substituir a barra segmentada por SVG inline (IA lendo documento) e varredura CSS. A causa da barra imóvel era transform:... !important vencendo transform dos keyframes. O novo desenho anima apenas estados monitoring/analyzing, pausa nos demais e respeita reduced-motion. A figura é decorativa: não comprova chamada remota; rótulos e telemetria seguem independentes. Sem GIF externo, requests adicionais, polling, timers JS ou mudanças no servidor de rádio.

## DEC-2026-11-03-018 — SoftAMBE PP5PK começa como avaliação LAB isolada
O patch SoftAMBE adiciona vocoder por software para D-STAR AMBE ↔ DMR/YSF AMBE+2, **não** processamento específico para DMR↔YSF DN. O XLX026 já usa xuvd com software transcoding e Helix shadow. Ambed e xuvd compartilham UDP 10100; o installer externo usa Apache e modifica core, dashboard e serviços, contrariando os invariantes do nosso instalador Nginx/PHP-FPM. É proibido executá-lo diretamente na VPS de produção.
Apenas o checkout de fontes pinadas, hash Git da patch e compilação temporária não privilegiada são permitidos nesta primeira etapa; sem instalar, iniciar serviços ou redistribuir vocoder. Avaliar licenças de terceiros/patentes separadamente. Implantação posterior exige ENV/HW A/B, backup/restore comprovado, contrato exclusivo/fallback e regressões do XLXD, VW, DMR, YSF e Live. Ver issue #92, SOFT-001..005, TEST-046..048 e experimental/softambe/README.md.

## DEC-2026-11-03-019 — Autorização expressa de migração in-place para SoftAMBE (exceção de ENV)
Após DEC-018, o operador solicitou explicitamente abandonar Helix/xuvd no runtime, usar as configurações PP5PK de SoftAMBE em produção sem WartyWallaby, aceitar interrupção e exigir retorno ao ponto anterior. A opção foi executada apenas no backend do transcoder, não no instalador completo, core customizado, webstack, dashboard ou dados reais. A exceção ao laboratório deve ser registrada sem classificar SW no host PROD como ENV ou inferir áudio RF aprovado.
Backup privado completo dos componentes afetados, integridade verificada, rollback executado em PROD na falha inicial, serviço SoftAMBE isolado/conflict com xuvd e proteção OnFailure, configurações PP5PK originais, Helix parado/desabilitado mas preservado para retorno. Evidência e limites em experimental/softambe/PRODUCTION-20261103.md; TEST-049..052; PR #93; issue #92. Não declarar problema original DMR↔YSF DN resolvido por isso.

## DEC-2026-11-03-020 — Rejeição do áudio SoftAMBE e rollback para xuvd/Helix
O operador avaliou no rádio real o SoftAMBE e declarou insatisfatória a qualidade do áudio D-STAR⇄DMR (“horrível”). O acordo anterior incluía restauração caso o resultado não agradasse. Sem insistir em equalização especulativa, executou-se no XLX026 PROD o rollback do backup privado pre-switch, preservando \`xlxd\` PID e hash. xuvd restaurado e ativo, Helix restaurado apenas em \`shadow\`, SoftAMBE parado e desabilitado. Foi acrescentado \`systemctl enable xlx-unified-voice.service\` porque o script original o iniciava porém deixava desabilitado para reboot; a mudança de enablement, e não do processamento, é documentada. Hash xuvd e core idênticos; fluxo xuvd 201 frames/0 failures e HTTP200. Preservar SoftAMBE instalado porém parado para proveniência; não reativar sem nova aprovação e testes. Evidências Issue #92 e TEST-054; não inferir equivalência entre logs de frames e avaliação auditiva.

## DEC-2026-11-03-021 — mbelib é base já presente no xuvd; não duplicar biblioteca em PROD
O operador solicitou incorporar https://github.com/szechyjs/mbelib ao XLX026. A revisão do upstream \`master@9a04ed5c78176a9965f3d43f7aa1b1f5330e771f\` (mbelib 1.3.0, último commit 2019-05-29), do nosso xuvd.cpp e dos símbolos do binário ativo confirma funções compatíveis com mbelib/OP25 já embutidas, sem dependência dinâmica de libmbe.so. A biblioteca pública fornece decodificação/síntese, mas não é substituto direto do encoder e das extensões OP25 em uso. Licença ISC e aviso upstream de patentes exigem atribuição/avaliação separada. **Decisão: não instalar nem implantar uma duplicata, não alterar a produção; registrar análise e exigir evidência de lacuna real para qualquer futuro DSP/codec.** Ver issue #95, TEST-055 e experimental/mbelib/README.md. SoftAMBE permanece rejeitado/desativado após rollback.



## DEC-2026-11-16-023 — Grid responsivo para múltiplas transmissões simultâneas
O layout anterior usa `grid-auto-flow: column`, o que mantém todos os cards em uma única linha e reduz progressivamente sua largura; o JavaScript também limita os cards e o MTR a três. A inspeção pública com duas TX não reproduziu sobreposição geométrica, mas o código confirma que o arranjo não escala para cinco. Decisão: preservar o card atual e trocar apenas a distribuição externa por grid responsivo com largura mínima de 560px, quebrando em linhas (até três colunas apenas quando a largura real comportar). Exibir todas as TX ativas; manter MTR em até cinco cards com no máximo três atualizações concorrentes e rotação justa, sem alterar o limite global de três processos MTR no backend. Manter o polling/identidade do Live Core, XLXD, protocolos, áudio e serviços inalterados. O código ativo de produção possui drift local em relação ao main; qualquer promoção deve ser patch cirúrgico após backup SHA-256, nunca substituição integral de app.js/mtr.js/index.php. Testar fixture 1–5 em ambiente isolado antes de PROD; rollback por restauração hash-exata dos arquivos anteriores.

## DEC-2026-11-26-024 — Xombe direto experimental
Autorizar canary reversível conforme Issue #115, sem substituir o instalador padrão. Ganho v3: +3 dB nominal destino D-STAR; destino AMBE+2 upstream. Preservar XLXD, painel e caminhos DN/VW. Aceite RF v3, licenças/patentes e instalação limpa ainda pendentes.

## DEC-2026-11-26-025 — Xombe V4 aprovado pelo operador, validação HW pendente
O operador autorizou adoção do Xombe V4. V3 foi rejeitado tecnicamente por ganho no sentido errado e 8/88 testes de referência falharam; V2 foi usado como retorno temporário. V4 configura ganho -0.5 log2 apenas no caminho D-STAR→AMBE+2 por stream, com default upstream zero; DMR/YSF→D-STAR permanece sem ganho. SW 88/88 PASS; ENV 100 frames UDP PASS; PROD V4 ativo e XLXD preservado; HW auditivo pós-V4 pendente. Não marcar release integral do instalador nem HW PASS.

## DEC-2026-11-27-026 — Fixar as fontes da instalação e preservar o estado de referência

A instalação genérica fixa a revisão PP5PK que já era a ponta upstream observada em 2026-11-27. A recuperação reproduz a linhagem distinta do XLXD do XLX026 com TOT180, TX Turn Guard e YSF VW. Identidade do refletor, configurações de rádio, chaves, dados e caminhos privados são administrados na instância. Xombe V9 fica disponível para recompilação explícita e sem ativação automática. O histórico usa a fonte STATION já correlacionada, com sufixo entre indicativo e nome. Um único renderizador atende a tabela e as linhas expandidas. O painel público inclui o layout clássico do certificado e o código de consulta a uma base Anatel fornecida pelo operador. Ver CORE-006, UI-021, DATA-002 e XOMBE-003.

## DEC-2026-12-03-027 — Compatibilidade do Ranking com formatos do journal XLXD

O coletor Ranking V2 reconhecia apenas o formato legado `Opening stream ... for client CALLSIGN ... with sid`. O XLXD passou a emitir `Opening stream ... for CALLSIGN / PROTOCOL on ... with sid`; o serviço continuou executando normalmente, mas deixou de persistir as novas transmissões.

**Decisão:** manter os dois formatos no parser, preservar o SQLite e os IDs idempotentes, testar sufixos opcionais e ignorar formatos desconhecidos. Não alterar XLXD, protocolos, áudio, API ou layout para corrigir uma falha do coletor.

O evento de fechamento disponível informa apenas o módulo, sem SID. Como há sobreposição de aberturas no mesmo módulo em parte do histórico, não inventar a associação por callsign/duração. Backfill de períodos sobrepostos só pode ser promovido quando a correlação for demonstrada; o período atual, sem sobreposição observada por módulo, pode ser recuperado separadamente após backup.

## 2026-12-06 — Pausa de TX DMR após dois episódios de reconexão

Somente um login novo de hotspot DMR com três streams próprios, distintos, abertos nos primeiros 15 segundos e encerrados em até dois segundos cada, caracteriza um episódio. Dois episódios da mesma estação em até 300 segundos suspendem o TX DMR por 300 segundos. Retransmissões de cabeçalho e tentativas durante a pausa não renovam o prazo. Escuta, outros operadores e protocolos continuam disponíveis.

## DEC-2026-12-08-028 — Aplicar TOT180 no core G3/NAT + XOMBE V13

**Status:** aprovado para implementação; publicação condicionada a SW/ENV, backup e rollback.

**Contexto:** a tela ao vivo já exibe “LIMIT 180s”, mas a árvore-fonte correspondente ao XLXD G3/NAT + XOMBE V13 em produção não contém temporizador absoluto no stream. O indicador visual, isoladamente, não encerra uma transmissão.

**Decisão:**
- Implementar o limite no caminho compartilhado de CProtocol/CPacketStream, aplicável a D-STAR, DMR e YSF.
- Contar 180 segundos a partir da abertura do stream, sem renovar o relógio a cada frame.
- Encerrar o stream de voz, sem derrubar a sessão do cliente.
- Bloquear temporariamente o endpoint UDP exato enquanto ainda houver frames, impedindo reabertura imediata com outro stream ID ou por late-entry.
- Liberar a trava por EOT ou após 1,6 segundo sem frames.
- Preservar DMR TX Pause, YSF loop-pause keep-link, XOMBE V13/AMBED 17 bytes, módulos, portas e demais protocolos existentes.
- Não incorporar nesta alteração a regra de espaço de câmbio/Turn Guard; são mecanismos independentes.

**Validação obrigatória:** compilar o perfil combinado reproduzível, executar o teste sintético nos três protocolos, executar a regressão DMR TX Pause, verificar os recursos preservados e só então considerar a troca do binário de produção. Antes do restart: registrar PID/hash, confirmar zero TX ativo, criar backup do executável/configuração e preparar rollback.

**Rollback:** restaurar o binário XLXD anterior e reiniciar somente o serviço XLXD. Não alterar xuvd/AMBED, Helix, dashboard, banco ou configuração de protocolos.

## DEC-2026-12-08-029 — Classificação do VU e alerta de nível crítico

O VU do box TX já fornece 18 segmentos alimentados por RMS. A classificação deve usar exatamente a contagem de segmentos acesos, não a categoria textual legada do backend: 0–4 azul = MUITO BAIXO; 5–6 azul = BOM NÍVEL; 7–13 verde = ÓTIMO; 14–16 amarelo = RUIM; 17–18 vermelho = PÉSSIMO. A faixa de 5–6 azul é classificada como BOM porque não alcançou a zona verde e não deve ser chamada de MUITO BAIXO.

O alerta central dispara somente quando o RMS acende um dos dois segmentos vermelhos (17–18), não apenas por um pico transitório marcado pelo peak-hold. Identifica a estação, módulo e protocolo; é exibido uma vez por stream, some após 7 segundos ou imediatamente no encerramento do TX. Streams simultâneos são agregados no mesmo aviso.

A mudança é exclusivamente de apresentação. Os textos são localizados pelos seis catálogos i18n. Não processa nem modifica áudio, não aplica bloqueio/penalidade, não cria polling e não altera XLXD, VU Tap, normalizador, transcoder, Helix ou serviços. Os rótulos descrevem nível recebido, não qualidade acústica completa.

## DEC-2026-12-09-030 — Legibilidade e retenção do aviso amarelo do VU

O rótulo inline de nível de áudio deve ficar mais legível sem alterar as dimensões da cápsula ou do medidor: fonte de 9 px no desktop e 8 px no celular. Quando o RMS entra em amarelo (14–16 segmentos), o rótulo mostra RUIM enquanto a faixa permanece ativa. Na transição de amarelo para azul/verde, RUIM permanece por 3.000 ms e então volta à classificação atual. Reentrada no amarelo reinicia o ciclo; vermelho crítico prevalece e não herda o prazo amarelo. Fim do TX, troca de stream ou telemetria obsoleta limpam o estado. Os LEDs continuam refletindo o RMS real em tempo real. Mudança apenas de apresentação, sem polling, áudio, protocolos, serviços ou caminho de rádio.

## DEC-2026-12-09-031 — Popup crítico permanece até o fim do TX

O popup central de áudio PÉSSIMO (RMS em 17–18 segmentos vermelhos) não deve expirar por tempo. Depois de aparecer para um stream, permanece visível até o ciclo de vida do dashboard confirmar o encerramento daquele TX. Em transmissões simultâneas, a entrada da estação que encerrou é removida individualmente; o popup continua enquanto houver outra estação listada transmitindo. Um novo stream no mesmo módulo encerra a entrada do stream anterior. Preservar uma notificação por stream, identificação, acessibilidade e a regra de disparo; remover apenas o timer de 7 segundos. Nenhuma mudança no áudio, VU, protocolos, XLXD, polling ou serviços.

## DEC-2026-12-09-032 — Preservar o overlay customizado do app.js de produção

O arquivo ativo `/var/www/html/xlxd/assets/app.js` do XLX026 contém personalizações de produção que não são byte a byte iguais ao asset genérico `dashboard/assets/app.js` do instalador nem ao `assets/app.js` do repositório standalone `PU2PNY/XLX-Modern-Dashboard`. A substituição integral por qualquer um desses arquivos genéricos pode remover recursos específicos do XLX026 (incluindo monitor IA, espera de câmbio, suporte e integrações visuais do painel). Mudanças futuras nesse arquivo devem partir do arquivo ativo, com hash, backup/restore test, diff e alteração cirúrgica. Preservar proprietário `root:root` e modo `0644`; validar `node --check`, HTTP 200 do HTML e do asset JS e o conteúdo público. Não reiniciar serviços para uma alteração JavaScript estática.

## DEC-2026-12-10-033 — Popup crítico com janela deslizante de 7 segundos

O operador confirmou que o popup sem timeout funcionou até o fim do TX, mas solicitou retornar ao prazo de 7 segundos com reinício a cada novo pico vermelho.

**Decisão:**
- Cada nova amostra `audio_vu` fresca cujo RMS acenda 17–18 segmentos vermelhos abre ou mantém uma única entrada de alerta para aquele stream e reinicia seu prazo de 7.000 ms.
- Releituras/polling do mesmo `audio_vu.ts_ms` não reiniciam o prazo; somente uma amostra nova e distinta.
- Sem nova amostra RMS vermelha por 7 segundos, remover somente a entrada daquele stream. Se surgir novo pico vermelho após o aviso expirar, reabrir o aviso para o mesmo stream.
- Encerramento do TX ou troca de stream remove imediatamente a entrada e cancela o timer correspondente.
- Cada stream mantém timer independente; a expiração de uma estação não pode remover o aviso de outra transmissão simultânea.
- O disparo continua baseado no RMS (17–18 segmentos), não apenas no marcador peak-hold de `peak_dbfs`.
- Manter um único card/linha por stream e não reconstruir o overlay a cada amostra, evitando animação repetida/flicker.

UI-025 supersede o comportamento sem timeout de UI-024. Preservar UI-022 (limiares, acessibilidade, i18n) e UI-023 (retenção amarela de 3.000 ms e tipografia). Mudança exclusivamente visual: sem áudio, ganho, codec, polling adicional, VU Tap, XLXD, transcoder, Helix, protocolos ou serviços.


## DEC-2026-12-16-034 — Ícones vetoriais no menu do XLX026

Adicionar ícones SVG inline, pequenos e monocromáticos, aos dez links já existentes do menu do XLX026. Os ícones são decorativos para acessibilidade e usam `currentColor`, sem assets externos. A navegação fixa copia a estrutura original; o menu mobile reutiliza os mesmos links. Preservar exatamente rótulos, ordem, rotas, estado ativo, dimensões gerais do cabeçalho e todos os comportamentos existentes. Não alterar TX/RX, fotos, VU, transmissões simultâneas, histórico, áudio, polling, APIs, XLXD, protocolos ou serviços.

O arquivo ativo de produção tem customizações que não correspondem ao template genérico do instalador. A promoção deve ser cirúrgica no `render_nav()`, com backup root-only, hash e rollback testados. A produção de 2026-12-16 passou PHP lint, validação do HTML 10/10 e HTTP 200 nas dez rotas; QA visual independente permanece pendente por indisponibilidade do navegador automatizado. Patch e evidência ficam em `production/xlx026/`.

## DEC-2026-12-18-036 — Identidade de gateway e distância baseada em posição pública

A identidade do operador e a do gateway são entidades distintas. Para DMR/YSF, associar o operador do evento de abertura a um registro STATION único por indicativo, módulo, protocolo e horário; obter o gateway somente do Via node desse registro. Se a associação for ambígua, não inferir gateway. Um gateway diferente e comprovado deve ser exibido como LINK amarelo enquanto a estação estiver online; se estiver offline, preservar Offline. Somente uma resposta exata do RadioID autoriza classificá-lo como repetidora e mostrar configuração.

A distância entre operador e visitante não pode ser inferida pelo IP do transmissor, pois o IP representa o hotspot/gateway/peer de rede. Usar somente posição GPS/APRS/D-PRS pública recente e não ambígua do próprio operador, combinada com a localização do visitante fornecida pela API de clima existente (aproximada por IP ou precisa mediante permissão do navegador). Se qualquer lado não tiver coordenadas válidas, ocultar a distância e informar a indisponibilidade. Nenhuma coordenada exata deve ser armazenada ou publicada pelo painel.


## DEC-2026-12-18-037 — Clima local compacto no RX com geocodificação explícita

A UI-031 moveu o widget completo para o cartão standby, mas o resultado visual manteve três painéis (clima local, HF e tropo), contrariando a intenção de mostrar apenas o clima local no RX. A interface deve ser compacta e conter somente o clima local; os painéis de propagação HF e VHF/UHF não serão renderizados nessa posição.

A localização continua automática por IP aproximado ou navegador autorizado. Acrescenta-se busca manual de cidade ou CEP pela Geocoding API do Open-Meteo, mostrando candidatos para seleção explícita. Resultados de cidade/CEP são coordenadas aproximadas e não alimentam a distância visitante↔operador, que continua exigindo localização real do visitante e posição APRS/D-PRS recente. O backend mantém allowlist HTTPS, validação de coordenadas, timeout e cache de 24 h para geocodificação; o clima permanece no cache já existente. O endpoint do widget deixa de chamar NOAA/SWPC porque os dados de propagação não são exibidos nem consumidos nesta UI.

Atribuição Open-Meteo e GeoNames fica visível. O endpoint gratuito é restrito a uso não comercial e sujeito aos limites publicados (600 chamadas/min, 5.000/h, 10.000/dia), sem garantia de disponibilidade. A licença dos dados meteorológicos é CC BY 4.0; a licença dos dados de geocodificação descrita no repositório geocoding-api é CC BY-NC 4.0. Não tratar a API como serviço comercial gratuito ou ilimitado. Mudança restrita à UI/API de clima, sem alterações no caminho de rádio.

## DEC-2026-12-22-038 — Métricas de conexão no Ranking sem confundir sessões e estações

O Ranking terá dois cartões novos: sessões aceitas ontem e estações únicas conectadas/desconectadas com filtros Hoje, Ontem, 7 dias, mês civil e ano civil. Sessões são eventos XLXD; estações únicas são indicativo+sufixo e não se multiplicam por reconexões, módulos ou protocolos. O contador de conexões usa somente 'New client ... added with protocol' e o de desconexões usa somente 'Client ... removed with protocol'. Handshake, login, monitor socket e pacotes de keepalive não contam como conexão. Remoção pode decorrer de timeout/keepalive e deve ser descrita como desconexão da sessão, não como ação manual do operador.

Os eventos ficam em tabela SQLite separada e idempotente; não alterar nem reconstruir a tabela TX. Backfill usa journalctl --grep para limitar a leitura aos eventos de conexão e ocorre uma única vez quando a primeira data do journal está disponível. O JSON expõe cobertura por período e a UI sinaliza histórico parcial, sem converter ausência de dados em zero. O banco não armazena IP/endpoint. Nó DExtra interno é excluído quando o endpoint corresponde exatamente ao endereço do XLXD no ExecStart; DExtra remoto permanece válido.

A página reutiliza o JSON e o ciclo de 60 segundos existentes. Nenhuma mudança em XLXD, protocolos, áudio, serviços de rádio ou outras páginas. Promoção exige CI, teste do parser, validação visual desktop/mobile, backup consistente do SQLite incluindo WAL, backup dos dois arquivos ativos e rollback cirúrgico.

### Limite operacional do bootstrap

O coletor não fará replay integral do journal histórico dentro do timer de dois minutos. O primeiro bootstrap consulta somente os últimos sete dias com journalctl --grep; assim, ontem e 7 dias podem ter cobertura completa desde que o journal cubra a janela. Mês e ano anteriores à data inicial persistida permanecem parciais e a UI mostra essa data. Backfill mais antigo será uma operação separada, com medição de duração/CPU e autorização, nunca uma surpresa no timer.


## DEC-2026-12-25-035 — Não substituir XOMBE V13 pelo Helix AGC sem integração e gates resolvidos

A inspeção PROD de 2026-12-25 encontrou XOMBE V13 ativo no loopback UDP 10100, xuvd/Helix PCM bridge inativo e units Helix shadow/process ausentes. O unit XOMBE declara conflito com xuvd; não é possível ativar ambos no mesmo endpoint. O Helix bridge de código existente está acoplado ao xuvd, não ao XOMBE Direct atualmente ativo.

O candidato AGC de fala fraca em Helix-Voice PR #5 passou SW/CI e HXP1 ENV, mas AdaptiveGain segue FTO UNCERTAIN e a governança IP-007/PATENT_GUARDRAILS bloqueia produção. Áudio real/HW e integração no backend corrente também não foram validados.

Decisão: preservar XOMBE V13; não executar troca para xuvd, não habilitar `process`, não alterar ganho/gate nem remover Helix. Criar backup preventivo com verificação de extração. Retomar somente após design-around/revisão FTO, integração tecnicamente compatível com o backend atual e regressões/rollback proporcionais.


## DEC-2026-12-25-036 — CAGC legado não é o DSP do XOMBE Direct

O código AMBED possui CAGC via CSignalProcessor (USE_AGC=1, clamp ±3 dB) no caminho CVocodecChannel/PCM. O adapter XOMBE Direct opt-in seleciona `AMBED_XOMBE_DIRECT=1`, executa `xombe_xc_frame` e retorna antes do caminho de processamento PCM. O serviço de produção está com essa variável habilitada. Assim, a existência do CAGC no binário não significa que ele esteja processando o áudio XOMBE Direct.

Não desabilitar XOMBE Direct apenas para “ligar o AGC”: além de trocar o caminho de codec, o CAGC usa estado no objeto de canal do pool e seu reset/isolamento por estação não está provado. Primeiro testar lifecycle, nível, ruído e qualidade em ambiente isolado. A integração Helix PCM exigiria uma fronteira de decode/PCM/encode compatível com o backend, e permanece bloqueada pelo FTO UNCERTAIN do AdaptiveGain.


## DEC-2026-12-25-037 — Bloqueio de rajadas curtas de TX por identidade

A análise do journal do PY1MBY no módulo C/DMR mostrou ciclos repetidos de PTTs de 3–8 s com gaps EOT→abertura de 0–1 s. O detector legado só classificava streams de aproximadamente 1 s ou menos e exigia strikes sucessivos; por isso não reconhecia a rajada que ocupava o módulo. O replay histórico encontrou 13 janelas deslizantes de quatro streams elegíveis, com sobreposição entre janelas.

Decisão: aplicar LOOP-001..LOOP-012. A regra conta quatro streams concluídos de até 10 s, gaps de até 2 s, sequência total de até 45 s; bloqueia novos TX por 300 s por callsign+módulo+protocolo, sem desconexão, sem renovação por retries e com módulo E isento. O instante EOT deve ser capturado antes do drain do transcoder. O desbloqueio administrativo usa solicitação local root-only consumida no próximo header da identidade exata, sem restart.

A implementação foi construída e testada somente em LAB. A árvore local de XLXD está no commit upstream a79a3bf8d883bd35911a34648d71e6980726b4e8 com alterações locais; o ELF PROD a4058ea0... não foi reproduzido pelo build LAB. Decisão de promoção: **bloqueada** até recuperar/pinar a fonte e receita exatas do ELF ativo ou aprovar formalmente uma reconstrução controlada, seguida de regressões ENV, restore test e canário. Nenhum binário ou serviço PROD foi alterado.


## DEC-2026-12-25-038 — Integrar detector rápido como camada independente no perfil combinado

A receita versionada G3/NAT + XOMBE V13 + DMR TX Pause + YSF keep-link + TOT180 foi reconstruída e reproduziu o baseline histórico SHA-256 6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f. O detector rapid-loop foi então integrado como camada independente, sem substituir ReportStreamClose legado nem alterar a máquina de estados de DMR TX Pause/TOT180/Turn Guard. Os hooks de abertura/fechamento capturam identidade/protocolo e instante EOT monotônico antes do drain do transcoder.

O build combinado com a nova camada passou SW/LAB e as regressões sintéticas TOT180 e DMR TX Pause. Candidato resultante SHA-256 cc823bee390ed7a1cf12b3108ce582b6a349b6093a8c77317a83649acfbb73b (1.812.320 bytes).

A receita histórica reproduz 6dd580, mas o ELF PROD atual é a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8. A diferença indica alterações posteriores não recuperadas. Decisão: não promover nem substituir o runtime até recuperar/pinar a fonte e flags do ELF ativo ou aprovar explicitamente uma reconstrução controlada; exigir regressões de áudio/protocolos, backup/restore e canário.


## DEC-2026-12-25-039 — Source PROD exato recuperado; separar namespace do estado rapid-loop

A receita combinada foi reconstruída e reproduziu o baseline histórico 6dd580... A comparação ELF identificou somente um float em .rodata: 1.0 no baseline e 0.0 no PROD, usado por CYsfProtocol::IsValidwirexPacket/AdjustAmbeGain. Aplicar GAIN_YSF_TO_DMR=0 reproduziu exatamente o ELF PROD a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8. O ganho atual YSF→DMR deve permanecer 0 dB.

O detector rapid-loop foi integrado ao source exato sem alterar main.h. Candidato LAB SHA-256 630e1ef30071c8612cef8b5b10aafe1d554e753fec4a6f1ca90f6ea107d99dae. Testes C++ (incluindo MayTransmit, não renovação, terceiros, módulo/protocolo e release), TOT180, DMR TX Pause e helper/admin passaram.

O estado do detector novo foi separado em rapid-loop-active e rapid-loop-active-detail para não sobrescrever loop-active do detector legado/DMR Pause. O staging WartyWallaby não é compatível com o perfil XOMBE V13 (usa AMBEd legado), portanto não foi modificado. Decisão: source/build recuperados; produção ainda não promover até backup/restore validado, UI/browser, staging compatível ou canário controlado, e áudio/protocolos reais.


## DEC-2026-12-26-040 — Sudoers mínimo para desbloqueio administrativo

A interface /controle executa o wrapper xlx026-control-helper por sudo como www-data. O sudoers atual não autorizava os dois novos comandos. Foi preparado patch restrito com somente: 
- `xlx026-control-helper loop-block-status`
- `xlx026-control-helper loop-block-release *`

O wrapper mantém allowlist e valida quantidade de argumentos; o helper valida callsign, módulo e protocolo. A página exige sessão ADMIN, CSRF, senha e confirmação, e registra auditoria. O arquivo candidato passou `visudo -c`. Não conceder shell root nem wildcard para outras ações.


## DEC-2026-12-26-041 — Excluir explicitamente peers XLX interlink do detector de rajadas

O requisito é bloquear a estação que produz PTTs curtos consecutivos, sem bloquear interlinks/refletores peers. Embora os call sites atuais do gate não passem PROTOCOL_XLX, o detector agora rejeita explicitamente PROTOCOL_XLX em ReportRapidStreamOpen, ReportRapidStreamClose e IsRapidLoopSuppressed. O helper ADMIN também rejeita protocolo 4; a interface não oferece desbloqueio para esse protocolo.

Teste SW/LAB: quatro TX sintéticas PROTOCOL_XLX não criam bloqueio; o helper ignora estado de protocolo 4 e rejeita release para ele. Preservar links e tráfego de peers como requisito permanente.


## DEC-2026-12-26-042 — Deduplicar SID e ignorar sobreposição no detector rapid-loop

A detecção deve contar somente streams novos realmente admitidos e concluídos. CReflector agora passa o SID real do stream ao GateKeeper em Open/Close. O histórico por módulo guarda os quatro SIDs recentes da sequência.

- Cabeçalho duplicado com o mesmo SID enquanto o stream está aberto é ignorado e contado uma única vez.
- SID repetido na sequência recente reseta a sequência e não conta como nova TX.
- Close sem open correspondente, SID divergente e late-entry órfão resetam a sequência.
- Abertura simultânea no mesmo módulo reseta e não é contabilizada como sequência; o encaminhamento de áudio/streams não é bloqueado nem alterado.

SW/LAB: C++ testa SID repetido após close, cabeçalho duplicado durante open, close órfão e streams sobrepostos; o bloqueio só ocorre após quatro novos SIDs sequenciais válidos. Build completo PASS.
