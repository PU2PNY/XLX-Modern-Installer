## 1. Objetivo
Fornecer um instalador público, reproduzível e seguro para refletor XLXD em Debian 12 x86_64, baseado no ambiente validado do XLX026, com dashboard moderno multiprotocolo, operação observável, Administração privada e mecanismos de recuperação.

## 2. Requisitos e invariantes

### CORE
- **CORE-001** — Instalação deve usar um único motor autoritativo: `install.sh`.
- **CORE-002** — Não sobrescrever silenciosamente uma instalação XLXD ativa.
- **CORE-003** — Preservar atribuições/licenças do XLXD upstream e da base técnica usada.
- **CORE-004** — Atualização do XLXD core só pode ser promovida após teste em laboratório/VPS e regressão de protocolos/áudio.
- **CORE-005** — Não assumir que versão numericamente mais nova é mais estável.

### INSTALL
- **INSTALL-001** — Debian 12 x86_64 é o alvo público documentado.
- **INSTALL-002** — `start.sh` é o caminho recomendado para iniciantes; `install.sh --check` é preflight somente leitura.
- **INSTALL-003** — Não executar `full-upgrade` obrigatório como efeito colateral da instalação.
- **INSTALL-004** — Falha recuperável de HTTPS/ACME não deve destruir uma instalação válida.
- **INSTALL-005** — Falhas inesperadas devem informar arquivo, linha, código de retorno e comando, sem saída silenciosa.
- **INSTALL-006** — Toda alteração destrutiva relevante deve possuir backup/ponto de retorno antes da mudança.

### WEB/UI
- **UI-001** — Dashboard público deve permanecer responsivo, legível, multilíngue e independente de credenciais de produção.
- **UI-002** — Live TX/RX deve manter baixa latência, início/fim estáveis e suporte a múltiplas transmissões conforme implementação validada.
- **UI-003** — Histórico público visível deve manter a política documentada de 24 horas no instalador; extensões adicionais do dashboard standalone devem ser tratadas como recurso separado e testadas.
- **UI-004** — Connected e Modules permanecem páginas independentes.
- **UI-005** — Identidade no Live: callsign do log é a fonte transmissora; gateway/repeater diferente só com evidência exata.
- **UI-006** — Talker Alias é metadado suplementar e não substitui identidade RadioID.
- **UI-007** — GPS/APRS/D-PRS só pode ser exibido como posição quando houver dado observado, nunca por inferência de cadastro.
- **UI-008** — Rotas, IDs, nomes de arquivos, APIs e contratos técnicos não podem ser traduzidos.
- **UI-009** — Publicação não deve reintroduzir páginas deliberadamente excluídas do pacote público sem decisão registrada.
- **UI-010** — Ranking deve preservar estatísticas persistentes entre viradas de dia/mês, oferecer períodos Hoje, 7 dias, mês corrente e ano corrente, e evitar aparência de painel vazio na virada da meia-noite quando houver histórico recente.
- **UI-011** — A página e os contadores de Conectados não podem contar múltiplos `NODE` do XLXD como estações diferentes quando representam a mesma identidade, sufixo, protocolo e módulo. A sessão pública canônica é a de atividade mais recente; a lista bruta deve permanecer disponível internamente para correlação de TX/endpoint.
- **UI-012** — Nós DExtra internos do próprio XLXD não são estações de usuário e não podem aparecer nem inflar os contadores públicos de Conectados. A exclusão exige evidência local: protocolo DExtra, endpoint igual ao endereço do próprio XLXD e ausência de `Via`/`Peer`; conexões remotas ou de outros protocolos permanecem visíveis.
- **UI-013** — Em builds não-portugueses (en/es/fr/de/it), as páginas centrais (Ao vivo, Conectados, Módulos, Refletores, Ranking, acessibilidade, clima e MTR) não podem exibir frases em português nem fragmentos mistos gerados por substituição parcial; frases visíveis são catalogadas inteiras. `data-label` é texto visível (legenda móvel) e é traduzido; rotas/IDs/APIs seguem UI-008.
- **UI-014** — Sentinelas internas de identidade desconhecida (“Não identificado” e derivados) devem ser reconhecidas em todos os idiomas e sem depender de `strtoupper` ASCII; um gateway desconhecido nunca é exibido como indicativo nem recebe o marcador de gateway diferente.

### DATA / APRS / CERTIFICATES
- **DATA-001** — Correções locais de callsign devem sobreviver a refresh do diretório upstream.
- **DATA-003** — O coletor Ranking V2 deve reconhecer os formatos legado e atual de abertura de stream no journal do XLXD, incluindo sufixo opcional, sem descartar o histórico SQLite persistido.
- **APRS-001** — APRS/D-PRS nativo deve preservar hash-only de senha e rotação/revogação no reset.
- **APRS-002** — Dados sensíveis de recuperação não devem ser gravados em payloads de auditoria.
- **CERT-001** — Certificados devem usar emissão persistida, HMAC versionado e verificação em tempo constante.
- **CERT-002** — Segredo HMAC deve permanecer fora do webroot.

### ADMIN / SECURITY
- **ADMIN-001** — Administração privada não deve expor terminal SSH/Linux nem terminal XLXD arbitrário.
- **ADMIN-002** — Ações privilegiadas devem usar helpers limitados, não sudo arbitrário no navegador.
- **ADMIN-003** — Operações administrativas legítimas que excedam o orçamento HTTP público devem usar exceção de timeout limitada à rota privada; não ampliar o timeout global para mascarar operação lenta.
- **SEC-001** — Nenhum segredo de produção no Git.
- **SEC-002** — `.gitignore` deve continuar cobrindo chaves, certificados, bancos, env, backups e segredos.
- **SEC-003** — Admin deve preservar CSRF, sessão, rate limiting e auditoria.
- **SEC-004** — Portas e serviços devem seguir princípio de menor exposição.

### OBSERVABILITY / PERFORMANCE
- **OBS-001** — Serviços críticos devem ter estado verificável por health/status/logs.
- **OBS-002** — Erros operacionais devem ser diagnosticáveis sem expor segredos.
- **OBS-003** — O analisador de transmissão deve ser passivo: pode observar metadados e temporização de frames para diagnosticar integridade, mas não pode alterar, atrasar, retransmitir ou substituir o caminho de áudio/protocolo. O V1 cobre transporte YSF e não deve declarar análise acústica sem decodificação comprovada do áudio.
- **PERF-001** — Evitar polling, loops, gravações, consultas e chamadas externas desnecessárias.
- **PERF-002** — Não sacrificar estabilidade do Live por efeitos visuais ou coleta excessiva.
- **PERF-003** — Mudanças de performance exigem comparação contra baseline.
- **PERF-004** — Observadores de DOM não podem reescrever o próprio subtree observado sem guarda de mudança (risco de laço contínuo de CPU no navegador); polling de recursos opcionais pausa com a aba oculta e reduz frequência quando o recurso não está instalado.

### BACKUP / RECOVERY
- **BACKUP-001** — Backups preventivos devem existir antes de mudanças críticas.
- **BACKUP-002** — Backup só é considerado confiável após teste de restauração correspondente.
- **REC-001** — Cada mudança de alto risco deve definir rollback antes da execução.
- **REC-002** — Regressão grave contra baseline funcional deve bloquear promoção.

### GOVERNANÇA
- **GOV-001** — Os documentos canônicos `PROJECT_START_HERE.md`, `PROJECT_MASTER_SPEC.md`, `PROJECT_RELEASE_STATUS.md` e `PROJECT_TEST_MATRIX.md` devem existir na branch principal mantida.
- **GOV-002** — Documentação de arquitetura/operação deve refletir o fluxo autoritativo atual; o legado Apache não pode ser descrito como stack web principal enquanto `install.sh` usar `modules/70-nginx.sh`.

### TEST / RELEASE
- **TEST-001** — Build/CI PASS não equivale a PROD PASS.
- **TEST-002** — Todo requisito crítico deve possuir teste ou critério de aceitação verificável.
- **REL-001** — Versão, tag, release, README e `VERSION` devem ser coerentes.
- **REL-002** — Uma release só é “operacionalmente pronta” após os gates definidos para seu nível de evidência.

## 3. Arquitetura canônica
Consultar `ARCHITECTURE.md`. Componentes atualmente documentados incluem XLXD core, Echo opcional, Nginx + PHP-FPM, dashboard, callsign database, CallingHome, APRS/D-PRS, certificados, observabilidade, Admin privado, módulos de instalação e suíte de regressão.


## 4. Segurança
Consultar `SECURITY.md`. Segredos não podem ser copiados para documentação de governança.

## 5. Critérios de aceitação globais
Uma mudança só é aceita se:
1. preserva os invariantes acima;
2. não introduz regressão conhecida;
3. possui evidência proporcional ao risco;
4. possui rollback quando necessário;
5. atualiza documentação/testes/histórico se altera permanentemente o projeto.

### LIVE MULTI-TX DISPLAY (2026-11-16)
- **UI-017** — O monitor Ao Vivo deve exibir todas as transmissões ativas recebidas pela API, incluindo pelo menos cinco simultâneas, sem limitar os cards a três nem comprimi-los em uma única linha. O grid deve quebrar em linhas responsivas com largura mínima legível por card; cada card mantém identidade, gateway, protocolo, tempo, MTR e indicador de áudio isolados. Em celular, usar uma coluna. O MTR pode atender até cinco cards, respeitando o limite global de três medições simultâneas e escalonamento justo; a atualização visual TX/RX de baixa latência permanece independente do ciclo MTR. Não alterar XLXD, protocolos, áudio, polling do Live Core ou identidade de streams.
- **UI-018** — Layout responsivo genérico (`dashboard/assets/header-layout-v5.css`, carregado por último): menu em 1 linha ≥1180px, grade em 821–1179px, cartões de Módulos/Conectados no celular, rótulos ≥10px, rodapé com quebra, botão MENU de 44px e `prefers-reduced-motion`. Seletores restritos ao HTML real do instalador; nenhuma regra exclusiva do XLX026 (bolha WhatsApp, consulta Anatel, título Brasil).
- **UI-019** — Rótulos de módulo e protocolo são apenas de exibição e editáveis (`radio.module_labels`, padrão `DV <letra>`; `radio.protocol_labels`). A letra do módulo e o valor canônico do protocolo (`protocol_key()`) permanecem como chave de filtros e lógica, incluindo a regra do módulo C compartilhado (`mod==='?'` + DMR → `C`).
- **UI-020** — O instalador genérico não contém vazamentos do XLX026: TG DMR por módulo derivado da configuração (`radio.dmr_module_tg_base`, padrão 4000), link da Anatel somente quando o país configurado é Brasil, sem rotas `suporte`/`noticias` no builder i18n e sem menu/seções de Suporte ou ANATEL em `safari9-test.html`.


### Integridade do ciclo de stream (CORE-006)
- **CORE-006** — O fallback de late-entry não pode admitir cabeçalho com SID já ativo, cliente inválido ou cliente já transmissor. Uma entrada promovida é consumível uma única vez, não pode ser reaberta após o fechamento e deve ser limpa antes de reutilizar a estrutura do módulo. Uma transmissão legítima em espera com outro cliente/SID deve continuar elegível. Não modificar bloqueios de 7 s, 300 s, TOT ou exceção do módulo E nesta correção.


### Integridade de rotas DCS (CORE-007)
- **CORE-007** — O áudio DCS não deve retornar a qualquer alias de porta UDP do gateway de origem na mesma combinação callsign completo + endereço IP + módulo. Cada gateway recebe no máximo uma cópia; estações de identidade distinta atrás do mesmo NAT permanecem independentes. Preservar sinalização, keepalives, interlink e protocolos restantes. Atualizar cache de destinos na mudança de stream sem consulta por frame.


### Supervisão temporária de realimentação DCS (OPS-008)
- **OPS-008** — Em incidente de realimentação DCS com SID reescrito, permitir supervisão isolada por prazo absoluto de 24 h, comparando fingerprints de áudio somente em memória. A ação exige mesmo IP remoto e identidade do operador, portas distintas, áudio de saída precedendo retorno, pelo menos 60 quadros em cada direção, 12 fingerprints distintos em comum e sobreposição causal ≥60%, além de duplicidade inequívoca do gateway DCS no snapshot de nós fora do módulo E. Limitar a supressão a pacotes de voz DCS de tamanho/tag, IP/porta/SID exatos, em ambas as direções, com expiração de cinco minutos. Preservar conexões, sinalização, outros protocolos e módulo E; não alterar binário, ganho, firewall preexistente ou dashboard. Registrar métricas e ações em arquivos locais privados limitados; limpar apenas tabela própria ao finalizar. É contenção, não substitui correção definitiva do core.
