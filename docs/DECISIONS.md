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

## DEC-2026-10-04-014 — Anti-ping-pong usa regra local determinística e IA apenas consultiva
O objetivo é criar espaço real de câmbio sem impor um lockout global. A V1 identifica, por módulo lógico, alternância rápida `A -> B -> A`; após a detecção, o EOT de um membro inicia uma janela de 7 s na qual somente a dupla A/B fica inelegível para novo stream DV de voz. Terceiros permanecem livres e quebram o estado da dupla. Tentativas negadas não prolongam o cronômetro e o TOT de 180 s permanece separado.

A decisão de admitir ou negar stream deve ocorrer localmente no XLXD, usando relógio monotônico e a identidade `MY`/origem, nunca API externa. Keepalive, conexão, Wires-X/controle fora de stream e demais pacotes que não abrem DV não entram no bloqueio. Se algum protocolo usar stream DV comum para comando legítimo, a exceção depende de evidência ENV e teste específico.

A IA é observadora: recebe somente contadores técnicos agregados e pode sugerir revisão de limiares/falsos positivos. Não recebe áudio, conteúdo de voz, indicativos, RadioID, IP ou payload e nunca participa da decisão em tempo real. O recurso fica `off` por padrão até gates de DMR, YSF/C4FM, D-Star, backup e restore.

### Continuação 2026-10-04 — economia do observador
Silêncio ou resumo idêntico não geram consulta. Mudança de avaliação não pode furar o limite de 15 minutos entre tentativas. A regra local permanece independente da API. Teste C++ deve exercitar a sequência completa admit/EOT, além dos casos de estado preparado.

## DEC-2026-11-16-023 — Grid responsivo para múltiplas transmissões simultâneas
O layout anterior usa `grid-auto-flow: column`, o que mantém todos os cards em uma única linha e reduz progressivamente sua largura; o JavaScript também limita os cards e o MTR a três. A inspeção pública com duas TX não reproduziu sobreposição geométrica, mas o código confirma que o arranjo não escala para cinco. Decisão: preservar o card atual e trocar apenas a distribuição externa por grid responsivo com largura mínima de 560px, quebrando em linhas (até três colunas apenas quando a largura real comportar). Exibir todas as TX ativas; manter MTR em até cinco cards com no máximo três atualizações concorrentes e rotação justa, sem alterar o limite global de três processos MTR no backend. Manter o polling/identidade do Live Core, XLXD, protocolos, áudio e serviços inalterados. O código ativo de produção possui drift local em relação ao main; qualquer promoção deve ser patch cirúrgico após backup SHA-256, nunca substituição integral de app.js/mtr.js/index.php. Testar fixture 1–5 em ambiente isolado antes de PROD; rollback por restauração hash-exata dos arquivos anteriores.

## DEC-2026-11-27-026 — Fixar as fontes da instalação e preservar o estado de referência


## DEC-2026-12-03-027 — Compatibilidade do Ranking com formatos do journal XLXD

O coletor Ranking V2 reconhecia apenas o formato legado `Opening stream ... for client CALLSIGN ... with sid`. O XLXD passou a emitir `Opening stream ... for CALLSIGN / PROTOCOL on ... with sid`; o serviço continuou executando normalmente, mas deixou de persistir as novas transmissões.

**Decisão:** manter os dois formatos no parser, preservar o SQLite e os IDs idempotentes, testar sufixos opcionais e ignorar formatos desconhecidos. Não alterar XLXD, protocolos, áudio, API ou layout para corrigir uma falha do coletor.

O evento de fechamento disponível informa apenas o módulo, sem SID. Como há sobreposição de aberturas no mesmo módulo em parte do histórico, não inventar a associação por callsign/duração. Backfill de períodos sobrepostos só pode ser promovido quando a correlação for demonstrada; o período atual, sem sobreposição observada por módulo, pode ser recuperado separadamente após backup.

## DEC-2026-12-08-029 — Classificação do VU e alerta de nível crítico

O VU do box TX já fornece 18 segmentos alimentados por RMS. A classificação deve usar exatamente a contagem de segmentos acesos, não a categoria textual legada do backend: 0–4 azul = MUITO BAIXO; 5–6 azul = BOM NÍVEL; 7–13 verde = ÓTIMO; 14–16 amarelo = RUIM; 17–18 vermelho = PÉSSIMO. A faixa de 5–6 azul é classificada como BOM porque não alcançou a zona verde e não deve ser chamada de MUITO BAIXO.

O alerta central dispara somente quando o RMS acende um dos dois segmentos vermelhos (17–18), não apenas por um pico transitório marcado pelo peak-hold. Identifica a estação, módulo e protocolo; é exibido uma vez por stream, some após 7 segundos ou imediatamente no encerramento do TX. Streams simultâneos são agregados no mesmo aviso.


## DEC-2026-12-09-030 — Legibilidade e retenção do aviso amarelo do VU

O rótulo inline de nível de áudio deve ficar mais legível sem alterar as dimensões da cápsula ou do medidor: fonte de 9 px no desktop e 8 px no celular. Quando o RMS entra em amarelo (14–16 segmentos), o rótulo mostra RUIM enquanto a faixa permanece ativa. Na transição de amarelo para azul/verde, RUIM permanece por 3.000 ms e então volta à classificação atual. Reentrada no amarelo reinicia o ciclo; vermelho crítico prevalece e não herda o prazo amarelo. Fim do TX, troca de stream ou telemetria obsoleta limpam o estado. Os LEDs continuam refletindo o RMS real em tempo real. Mudança apenas de apresentação, sem polling, áudio, protocolos, serviços ou caminho de rádio.

## DEC-2026-12-09-031 — Popup crítico permanece até o fim do TX

O popup central de áudio PÉSSIMO (RMS em 17–18 segmentos vermelhos) não deve expirar por tempo. Depois de aparecer para um stream, permanece visível até o ciclo de vida do dashboard confirmar o encerramento daquele TX. Em transmissões simultâneas, a entrada da estação que encerrou é removida individualmente; o popup continua enquanto houver outra estação listada transmitindo. Um novo stream no mesmo módulo encerra a entrada do stream anterior. Preservar uma notificação por stream, identificação, acessibilidade e a regra de disparo; remover apenas o timer de 7 segundos. Nenhuma mudança no áudio, VU, protocolos, XLXD, polling ou serviços.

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


## DEC-2027-01-01-039 — Proteção adaptativa por último segmento vermelho do VU

Decisão do operador: ao atingir o 18º segmento RMS, priorizar redução automática do nível exclusivamente no stream afetado, mirando a zona verde (referência inicial -25 dBFS, com ataque rápido e recuperação suave, parametrizáveis e sujeitos a teste). Se a normalização não for possível no caminho de áudio, ou não conter a saturação/distorção confirmada, encerrar somente o TX identificado, preservando conexão e permitindo novo TX após fim real do anterior. Atenuação não restaura clipping já presente na origem. Não confundir peak-hold isolado com RMS. Preservar módulo E somente TOT até decisão explícita em contrário. Nenhuma punição temporal adicional.

Usar a escala atual do painel: 18 segmentos, -45 a -10 dBFS, arredondamento ao inteiro mais próximo; com RMS publicado em décimos, >= -10,9 dBFS. A medição passiva permanece separada do enforcement. Correlacionar amostra recente à geração do stream, módulo, indicativo, protocolo e endpoint completo; não basta IP ou última atividade. Não aplicar ganho global nem usar navegador como controle. Verificar nível pré/pós processamento por stream; limitar picos antes da recodificação. Caminhos nativos não passam necessariamente pelo transcoder: exigir suporte e validação próprios, sem alegar cobertura inexistente. Amostra inválida/ambígua não deve alterar um TX alheio. Corte deve usar EOT válido e impedir late-entry do mesmo TX sem afetar keepalive. Feature desativada por padrão até testes de regressão, baseline, backup/restore e laboratório completos. Implementação/implantação pendentes.


### 2027-01-01 — autorização de piloto restrito
O operador autorizou explicitamente a ativação após ser informado de que a cobertura integral e a comparação sob carga ainda estavam pendentes. Autoriza-se somente piloto no runtime XLX026, com rollback verificado e janela sem TX; não é aceite integral de CORE-006 nem mudança de padrão do instalador. Escopo implementado: DMR AMBE+2 e YSF VD2 diretos, sem módulo E, peers ou formatos não comprovados. RF real, desempenho sob carga, VW e cobertura integral permanecem pendentes. Registrar separadamente o resultado de início/saúde operacional e o aceite funcional.
