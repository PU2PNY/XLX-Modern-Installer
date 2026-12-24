# PROJECT_MASTER_SPEC — XLX Modern Installer / XLX026

Fonte oficial de requisitos técnicos e operacionais. Este documento não substitui README, CHANGELOG, SECURITY ou código; ele define os invariantes que futuras mudanças devem preservar.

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
- **UI-015** — Recursos exclusivos do XLX026 não aparecem em instalações genéricas: locução de conectados usa o nome do refletor configurado e o idioma do painel; o selo Helix só aparece quando o monitor Helix opcional existe.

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

### HELIX / LEGACY RADIO COMPATIBILITY
- **HELIX-001** — Helix é opcional. A ausência, falha ou incompatibilidade do Helix não pode impedir um rádio legado compatível de usar o caminho DMR/YSF/D-Star já funcional.
- **HELIX-002** — A primeira integração usa fronteira de processo e IPC local PCM; o decoder/encoder de codec legado permanece fora do núcleo Helix.
- **HELIX-003** — O cliente PCM deve ser fail-open: erro, timeout ou resposta inválida preserva o PCM legado original. Em `process`, após a primeira falha de um stream, o restante daquele stream permanece no caminho legado para evitar alternância repetida de processamento. Nenhuma dependência remota/cloud pode entrar no hot path.
- **HELIX-004** — O estado padrão em produção é `off`. `shadow` usa IPC Unix datagram não bloqueante, sem esperar resposta e sem comitar PCM. `process` usa request/reply local com timeout estritamente limitado (máximo 5 ms na V1, com orçamento total por requisição) e exige validação ENV e gate separado de áudio/rollback antes de produção.
- **HELIX-005** — Usuários sem Helix não podem exigir firmware, rádio ou hotspot especial para continuar conversando pelos protocolos legados suportados.
- **HELIX-006** — O orçamento IPC é uma única deadline monotônica de 1..5 ms para conectar, escrever e ler a resposta completa. Conexão e I/O não podem bloquear sem limite; respostas atrasadas não podem comitar PCM. A primeira falha mantém o stream em legado conforme HELIX-003. O sistema operacional não oferece garantia hard real-time.

### STEREO TOOL / EXTERNAL DSP
- **ST-001** — Stereo Tool é opcional e proprietário. O repositório/instalador público não pode redistribuir `libStereoTool`, CLI, licença, chave ou pacote do fornecedor; o artifact deve ser fornecido pelo administrador.
- **ST-002** — Qualquer biblioteca proprietária do Stereo Tool deve ser carregada somente em worker isolado (`xlx-stereotoold` ou equivalente), nunca dentro de `xlxd`, `xuvd`, PHP/Nginx ou processo web.
- **ST-003** — O data plane usa somente IPC local; o worker de produção não pode expor web UI do Stereo Tool nem abrir `AF_INET`/`AF_INET6`. Cloud/API externa não entra no hot path.
- **ST-004** — Estado DSP deve ser independente por stream/PTT. Saturação de contexto produz bypass, não fila de voz. Mudança de preset/artifact é geracional e não altera PTT já aberto.
- **ST-005** — `PROCESS` deve ser fail-open e sticky por PTT: primeira falha usa PCM original até fechar o stream. Antes de qualquer canário, o bypass original deve ser delay-matched ao caminho processado para evitar salto temporal.
- **ST-006** — Upload de artifact executável exige privilégio elevado, quarentena, limites de tamanho/quantidade, SHA-256, inspeção ZIP segura, ELF/arquitetura/GLIBC/símbolos, sandbox posterior e trilha de auditoria. Artifact ativo é imutável e não pode ser apagado/substituído durante validação de outro.
- **ST-007** — Identificadores e chamadas runtime do SDK não podem ser inventados. Inicialização/processamento/settings/meters/presets só serão implementados contra headers/exemplos da versão efetivamente licenciada.
- **ST-008** — Produção com `PROCESS_CANARY`/`PROCESS` exige autorização comercial/jurídica escrita do fornecedor para refletor multiusuário, definição de “instance”/contextos e uso de SDK/servidor público, além de licença runtime válida.
- **ST-009** — A primeira etapa permitida é fundação de laboratório e validação estática. `READY_FOR_SANDBOX` não equivale a artifact aprovado, licença válida, qualidade aprovada, `SHADOW` ou `PROCESS`.
- **ST-010** — Stereo Tool e Helix não devem ser empilhados automaticamente no caminho de áudio. Qualquer comparação/combinação futura requer corpus comum, benchmark, A/B e gate de rollback independente.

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

A arquitetura e os gates de Stereo Tool ficam detalhados em `docs/STEREOTOOL_INTEGRATION.md`.

## 4. Segurança
Consultar `SECURITY.md`. Segredos não podem ser copiados para documentação de governança.

## 5. Critérios de aceitação globais
Uma mudança só é aceita se:
1. preserva os invariantes acima;
2. não introduz regressão conhecida;
3. possui evidência proporcional ao risco;
4. possui rollback quando necessário;
5. atualiza documentação/testes/histórico se altera permanentemente o projeto.

### HELIX SHADOW PROD / IA
- **HELIX-007** — Quando `shadow` for explicitamente habilitado pelo operador em produção, a interface deve identificá-lo como observação/monitoramento, nunca como processamento do áudio. O caminho transmitido continua legado; indisponibilidade do observador não pode derrubar o áudio.
- **HELIX-008** — Monitoramento por IA do Helix fica fora do hot path. Somente telemetria técnica agregada pode sair do servidor; áudio, conteúdo de voz, indicativos e payloads de rádio não são enviados à IA. Falha da API externa não pode afetar XLXD, xuvd ou o áudio.
- **HELIX-009** — O monitor local deve validar serviço Helix, socket, xuvd, XLXD, hash do candidato e fallbacks; chamadas externas devem ser limitadas e orientadas a resumo/anomalia, preservando baixo consumo.

### TX TURN GUARD / ANTI-PING-PONG
- **TURN-001** — O TOT existente de 180 s permanece independente e não pode ser alterado por este recurso.
- **TURN-002** — A detecção V1 é por módulo lógico: `A -> B -> A` somente arma a dupla quando os dois intervalos EOT→novo stream são de até 2.000 ms por padrão. Uma alternância isolada A→B não basta.
- **TURN-003** — Depois de armada a dupla, cada EOT de A ou B inicia 7.000 ms de inelegibilidade para novo stream DV de voz somente para A/B naquele módulo. Tentativa negada não reinicia nem prolonga o prazo; em `elapsed >= 7000 ms`, a estação volta a ser elegível.
- **TURN-004** — Terceira estação C não pode ser bloqueada pela dupla e, ao conseguir abrir stream no mesmo módulo, quebra o estado A/B. Estado de um módulo não bloqueia módulo independente.
- **TURN-005** — A identidade usada é o `MY`/origem transmissora já normalizada pelo XLXD; gateway, peer, IP ou repetidora não podem substituir o operador quando a origem estiver disponível. O relógio de decisão é monotônico e o estado é efêmero.
- **TURN-006** — O guard atua somente na admissão de novo stream DV. Keepalive, conexão e controle fora de stream não são bloqueados. Qualquer protocolo que transportar comando legítimo como stream DV exige exceção explícita comprovada em ENV antes de produção.
- **TURN-007** — O recurso permanece `off` por padrão no candidato. Habilitação requer variável explícita, validação de DMR/YSF/D-Star, backup e restore testado.
- **TURN-008** — A IA é somente observadora consultiva, fora do hot path. Pode receber apenas contadores técnicos agregados sem áudio, conteúdo de voz, indicativo, RadioID, IP ou payload; falha ou opinião da IA nunca pode liberar/bloquear stream nem alterar o temporizador local.

- **TURN-009** — Observador remoto consulta somente resumos com eventos novos/diferentes; silêncio e resumo idêntico não geram chamada. Respeitar mínimo absoluto de 900 s entre tentativas, inclusive mudança de avaliação e falha da API.

- **TURN-010** — Ao iniciar cooldown real, o box de TX deve informar todos os indicativos inelegíveis naquele módulo e exibir a contagem regressiva de até 7 s. O aviso usa estado autoritativo local, não resposta remota de IA; deve desaparecer na expiração ou terceira estação. Não apresentar espera como transmissão ativa.
- **TURN-011** — A promoção deve preservar integralmente o TOT180 existente da PR #54 e a configuração efetiva. O binário conhecido-bom c0283b7f deve ser recuperado/reproduzido ou ter equivalência comprovada; código divergente em /usr/src não representa automaticamente o processo ativo.
- **TURN-012** — Identidades do aviso permanecem somente no estado local/painel público de rádio; o observador externo recebe exclusivamente contadores agregados. Estado é limitado por módulo e temporário, sem logs de áudio ou consulta externa por PTT.

### YSF VW NATIVO
- **VW-001** — VW é opcional e OFF por padrão; configuração inválida deve recusar novos PTTs VW.
- **VW-002** — Encaminhar o quadro YSF original somente a clientes YSF nativos do mesmo módulo; excluir origem, peers e outros protocolos/transcoder.
- **VW-003** — Preservar DN, gatekeeper, admissão central, TOT180 e TX Turn Guard. Não converter Voice FR para outros codecs sem implementação validada.
- **VW-004** — A chave administrativa exige sessão, CSRF, senha e helper limitado; alteração vale apenas para novos PTTs e não reinicia XLXD.
- **VW-005** — Promoção exige baseline reproduzido, testes ENV, backup/restore e rollback. Transporte sintético não comprova áudio RF.

### AI SUPERVISION
- **AI-001** — Separar conectividade, supervisão local, análise remota completa e recuperação executada. Timestamp de análise só após resposta completa real.
- **AI-002** — Probe saudável mínimo 900s; retry transitório máximo duas tentativas de 12s, sem retry imediato 401/403/429. Falha mantém estado desconectado; retomada local em ~1–2min, respeitando backoff.
- **AI-003** — Supervisão local por minuto; chamadas remotas mínimo absoluto 900s, rotina saudável horária, só serviços/recursos agregados, sem identidade/áudio/logs/segredos.
- **AI-004** — Recuperação local somente START de live-core-v2, live-hub e health-monitor em failed por duas amostras, 30min entre tentativas, máximo 3/dia UTC por serviço. Nunca executar texto da IA nem iniciar inactive/unknown/active. Não alterar núcleo, rádio, áudio, TOT, rede ou segurança.
- **AI-005** — Estado privado persistente limitado, auditoria de tentativas, instalação opt-in, backup/restore conferido e rollback independente do rádio.

- **UI-AI-001** — Indicador de IA deve mostrar figura leve de leitura animada nos estados monitoring/analyzing, sem transformar animação em evidência de análise remota; aria-hidden, foco desativado e prefers-reduced-motion devem ser preservados. Manter layout responsivo, sem chamadas externas/timers de animação JS.

### SOFTAMBE / OPTIONAL LAB EVALUATION
- **SOFT-001** — Avaliar SoftAMBE de PP5PK exclusivamente como alternativa de transcoder D-STAR AMBE ↔ DMR/YSF DN AMBE+2. Não representar esta função como melhoria ou equalização direta DMR ↔ YSF DN, nem como suporte VW crossmode.
- **SOFT-002** — Preservar sem alterações o XLXD, \`xuvd\`, Helix, Nginx/PHP-FPM, dashboard e portas de produção. O \`ambed\` candidato e o \`xuvd\` usam o controle UDP 10100 e nunca podem ser iniciados simultaneamente no mesmo endereço/porta. Feature OFF por padrão.
- **SOFT-003** — Congelar a proveniência (commits do installer/base e blob SHA do patch), verificar compatibilidade do patch, compilar somente em laboratório não privilegiado e manter dependências e licenças de terceiros fora do pacote público até auditoria.
- **SOFT-004** — A avaliação de laboratório não deve instalar pacotes, alterar arquivos de serviço, executar o novo binário, expor sockets nem reiniciar serviços. Qualquer integração runtime exige aprovação posterior, isolamento, fail-open, rollback restaurado e medições SW/ENV/HW.
- **SOFT-005** — Promoção exige testes A/B separados de D-STAR→DMR, DMR→D-STAR, D-STAR→YSF DN, YSF DN→D-STAR e da rota DMR↔YSF DN inalterada, com latência, CPU, áudio, múltiplos streams, interlinks, VW nativo, TOT180 e regressão do Live. Não considerar \`CI PASS\` como autorização de PROD.

### SOFTAMBE / AUTHORIZED PRODUCTION OVERRIDE (2026-11-03)
- **SOFT-006** — Após autorização expressa do operador para intervenção direta sem VPS de teste, registrar a exceção a CORE-004/SOFT-004, sem reclassificar testes no próprio servidor como ENV ou HW. Alterar somente o transcoder externo, nunca instalar o sistema completo de PP5PK sobre o XLXD e painel personalizados.
- **SOFT-007** — O backend alternativo utiliza fonte e patch pinados com hashes verificados, SoftAMBE executável isolado, valores upstream de ganho/EQ/gate, serviço systemd hardened, conflito exclusivo com xuvd na porta 10100, retirada reversível do Helix e recuperação de falha com rollback. Preservar arquivo de backup privado, logar estado anterior e guardar evidência de restauração real.
- **SOFT-008** — DMR↔YSF DN continua sem DSP exclusivo; não afirmar que a troca de AMBE D-STAR↔AMBE+2 melhora essa direção. A aceitação de áudio com rádio real, estudo de carga e soak são gates adicionais não satisfeitos pelo deploy técnico.

### SOFTAMBE / OPERATOR REJECTION AND RESTORE (2026-11-03)
- **SOFT-009** — Se o operador rejeitar qualidade do codec substituto em tráfego real, efetuar rollback comprovado para o transcoder conhecido-bom; não ajustar por tentativa em PROD após avaliação negativa. Desabilitar SoftAMBE, restaurar xuvd + Helix em shadow, validar hash/processos/soak e manter XLXD sem restart.
- **SOFT-010** — O serviço restaurado precisa sobreviver a reboot; quando o script de rollback restaurar operação mas deixar xuvd disabled, habilitar o serviço somente após conferir a exclusividade da UDP 10100, documentando o desvio frente ao estado antes da migração.

### MBELIB — provenance and non-duplicating integration (2026-11-03)
- **MBELIB-001** — O xuvd utiliza funções mbelib compatíveis com implementações OP25 embutidas no executável. Não introduzir outra instalação de libmbe1/libmbe.so ou alterar a cadeia de áudio somente para “adicionar” o repositório szechyjs/mbelib sem evidência de lacuna real.
- **MBELIB-002** — Fixar proveniência/compromissos da biblioteca de referência, distinguir ISC de licenças de derivados OP25 e de eventuais direitos de patente. Não afirmar identidade bit-a-bit entre upstream e símbolos já embutidos sem confronto de fontes/build.
- **MBELIB-003** — Qualquer alteração futura de vocoder/decoder só avança mediante corpus comparável, correção mensurável, teste de áudio RF, backup com restore, regressão e rollback; preservar o xuvd restaurado após a rejeição OPERATOR do SoftAMBE.



### LIVE MULTI-TX DISPLAY (2026-11-16)
- **UI-017** — O monitor Ao Vivo deve exibir todas as transmissões ativas recebidas pela API, incluindo pelo menos cinco simultâneas, sem limitar os cards a três nem comprimi-los em uma única linha. O grid deve quebrar em linhas responsivas com largura mínima legível por card; cada card mantém identidade, gateway, protocolo, tempo, MTR e indicador de áudio isolados. Em celular, usar uma coluna. O MTR pode atender até cinco cards, respeitando o limite global de três medições simultâneas e escalonamento justo; a atualização visual TX/RX de baixa latência permanece independente do ciclo MTR. Não alterar XLXD, protocolos, áudio, polling do Live Core ou identidade de streams.
- **UI-018** — Layout responsivo genérico (`dashboard/assets/header-layout-v5.css`, carregado por último): menu em 1 linha ≥1180px, grade em 821–1179px, cartões de Módulos/Conectados no celular, rótulos ≥10px, rodapé com quebra, botão MENU de 44px e `prefers-reduced-motion`. Seletores restritos ao HTML real do instalador; nenhuma regra exclusiva do XLX026 (bolha WhatsApp, consulta Anatel, título Brasil).
- **UI-019** — Rótulos de módulo e protocolo são apenas de exibição e editáveis (`radio.module_labels`, padrão `DV <letra>`; `radio.protocol_labels`). A letra do módulo e o valor canônico do protocolo (`protocol_key()`) permanecem como chave de filtros e lógica, incluindo a regra do módulo C compartilhado (`mod==='?'` + DMR → `C`).
- **UI-020** — O instalador genérico não contém vazamentos do XLX026: TG DMR por módulo derivado da configuração (`radio.dmr_module_tg_base`, padrão 4000), link da Anatel somente quando o país configurado é Brasil, sem rotas `suporte`/`noticias` no builder i18n e sem menu/seções de Suporte ou ANATEL em `safari9-test.html`.

### XOMBE experimental
- **XOMBE-001** — Build pinado e reproduzível, opt-in por stream, sem alteração do core; padrão legado preservado.
- **XOMBE-002** — Ganho direcional v3 e rollback hash-verificado; não promover sem teste de hardware e instalação limpa.

### XOMBE-001 — Transcodificação direta opt-in e isolada por stream
Build fixado e reproduzível; caminho direto somente para AMBE+ / AMBE+2; XLXD core não alterado; caminho legado permanece fallback. O ganho por stream é opt-in e zero por padrão na biblioteca.

### XOMBE-002 — Ganho direcional D-STAR → DMR/YSF
Configurar -0.5 log2 apenas quando D-STAR é codec de entrada e AMBE+2 é codec de saída. O sentido DMR/YSF → D-STAR não recebe ganho. A validação RF continua necessária.

## Sincronização de referência XLX026 — 2026-11-27

- **CORE-006** — Fixar a revisão do XLXD da instalação padrão e oferecer receita limpa separada para o core de referência com TOT180, TX Turn Guard e YSF VW. Reinstalação só do painel preserva o XLXD em uso.
- **UI-021** — O histórico de 24 h mostra Sufixo entre Indicativo e Nome, apenas com valor explícito da estação correlacionada dentro da TX. O botão de expansão usa +/− e mantém seu estado acessível. Leituras parciais do XML preservam o último estado íntegro.
- **DATA-002** — Certificado mantém a validação existente ao trocar o layout. A consulta Anatel usa uma base local opcional, fora do webroot, e oferece a fonte oficial quando indisponível.
- **XOMBE-003** — O perfil de recuperação V9 é explícito, isolado, reproduzível e sem instalação de serviço. O perfil V4 continua padrão do script experimental.

- **DMR-PAUSE-001** — Aplicar a decisão de 2026-12-06 na admissão de voz DMR, com identificação do operador, liberação automática e status compacto ⛔ mm:ss no histórico de 24 horas.

## TOT-001 — Limite absoluto de transmissão contínua

- Toda transmissão DV ativa em **D-STAR/DCS, DMR e YSF/C4FM** deve ser encerrada pelo servidor ao completar **180 segundos desde a abertura efetiva do stream** (CPacketStream::Open). O tempo não pode ser reiniciado por novos frames.
- O limite é independente do intervalo de câmbio, da regra de espera de TX, da pausa DMR e do indicador visual de 180 segundos.
- Ao atingir 180 segundos, o servidor fecha **somente o stream de voz**. A conexão do cliente/rádio com o refletor permanece online; keepalive e tráfego de controle não são desconectados.
- Enquanto o mesmo endpoint UDP remoto continuar enviando frames, o servidor rejeita frames e novos headers desse endpoint, inclusive com novo stream ID e tentativa de late-entry. A trava é liberada por EOT do endpoint ou após **1,6 segundo sem frames DV**.
- A identidade do bloqueio é o endpoint remoto exato (IP + porta UDP), evitando penalizar outro operador atrás do mesmo NAT que use outra porta.
- O timeout normal de inatividade de 1,6 segundo permanece independente e inalterado.
- O indicador visual “LIMIT 180s” não substitui a regra no XLXD; a aplicação do limite deve ser comprovada no core.
- Aprovação exige testes em D-STAR, DMR e YSF, incluindo 179 s sem corte, 181 s com frames recentes e corte efetivo, troca de stream ID bloqueada, liberação por EOT, expiração por 1,6 s ocioso, endpoint diferente não afetado, cliente permanecendo conectado e timeout normal preservado. Evidências SW, ENV, HW e PROD devem permanecer separadas.

### UI-022 — Classificação do nível de áudio no box TX

O box TX da página Ao Vivo usa o VU/Meter existente de 18 segmentos e mostra, imediatamente após a última luz, uma classificação visual derivada do mesmo nível RMS que acende os segmentos:
- 0–4 segmentos azuis: **MUITO BAIXO**, com orientação para aumentar o áudio.
- 5–6 segmentos azuis: **BOM NÍVEL** (faixa de transição, sem alerta).
- 7–13 segmentos verdes: **ÓTIMO**.
- 14–16 segmentos amarelos: **RUIM**.
- 17–18 segmentos vermelhos: **PÉSSIMO**.

Ao atingir vermelho (17 ou 18 segmentos RMS), mostrar um aviso flutuante central, responsivo e acessível, identificando indicativo, módulo e protocolo e recomendando reduzir o nível do microfone/áudio transmitido. O aviso dura no máximo 7 segundos e desaparece imediatamente quando o TX correspondente termina. Um único aviso por stream evita repetição; alertas simultâneos podem ser exibidos juntos.

A regra só usa amostras `audio_vu` recentes e o estado TX já publicado. Os rótulos e avisos usam os catálogos i18n das seis localidades suportadas (pt-BR, en, es, fr, de e it). Não adiciona polling, não altera áudio, ganho, codec, VU Tap, XLXD, serviços, protocolos ou regras de transmissão. A classificação representa **nível recebido pelo servidor**, não uma medição completa de qualidade acústica, BER ou clipping.

### UI-023 — Aviso amarelo persistente e legibilidade do VU

- O rótulo inline do VU usa fonte de 9 px no desktop e 8 px no celular. A alteração não aumenta a cápsula, não muda a altura/largura dos segmentos e não desloca os demais elementos.
- Quando o RMS entra na faixa amarela (14–16 segmentos), o rótulo mostra **RUIM** enquanto a faixa amarela estiver ativa. Ao retornar para azul ou verde, mantém **RUIM por 3.000 ms contados da transição**, depois retorna à classificação atual do RMS.
- Uma nova entrada na faixa amarela cancela a retenção anterior; vermelho (17–18) sempre prevalece e mantém o alerta crítico independente de 7 segundos.
- Fim do TX, troca de stream ou amostra VU obsoleta limpam a retenção. Os segmentos continuam representando o RMS atual em tempo real; somente o rótulo mantém temporariamente o aviso.
- Não adicionar polling, chamadas de rede, processamento de áudio, alteração de ganho/codec, VU Tap, XLXD, transcoder, Helix, serviços ou regras de transmissão.

### UI-024 — Popup de áudio PÉSSIMO permanece até o fim do TX (histórico; supersedido por UI-025)

- O popup central acionado quando o RMS atinge 17–18 segmentos vermelhos permanece visível enquanto a estação identificada continuar transmitindo; não existe timeout de 7 segundos nem outro prazo automático.
- O popup é removido imediatamente quando o ciclo de vida do Live confirma o encerramento do TX correspondente.
- Se houver alertas simultâneos, remover somente a estação cujo TX terminou; manter o popup enquanto existir pelo menos uma estação alertada ainda transmitindo.
- Uma troca de stream no mesmo módulo encerra a entrada do stream anterior. Continua valendo um único alerta por stream.
- Este requisito substitui exclusivamente o limite máximo de 7 segundos descrito em UI-022. Os demais critérios de UI-022 permanecem válidos.
- Não adicionar polling, timers de expiração, chamadas de rede ou processamento de áudio; não alterar VU, ganho, codec, XLXD, VU Tap, transcoder, Helix, protocolos ou serviços.


### UI-025 — Popup crítico por 7 segundos após o último pico vermelho

- O popup central é acionado por uma amostra `audio_vu` fresca cujo RMS alcance 17–18 segmentos vermelhos.
- Cada nova amostra RMS vermelha, identificada por um `audio_vu.ts_ms` distinto, reinicia o prazo de 7.000 ms daquela estação/stream. Releituras do mesmo timestamp não renovam o prazo.
- Sem nova amostra RMS vermelha por 7 segundos, remover somente a entrada daquele stream. Se outro pico vermelho ocorrer depois que o aviso expirou, o popup pode aparecer novamente para o mesmo TX.
- O fim do TX ou a troca de stream remove imediatamente a entrada e cancela seu timer, mesmo que ainda não tenham transcorrido os 7 segundos.
- Transmissões simultâneas têm timers independentes: expirar/encerrar uma estação não remove o aviso de outra.
- Manter uma única entrada por stream; a atualização do prazo não deve recriar o card nem reiniciar a animação a cada amostra.
- O disparo continua baseado no RMS (17–18 segmentos); o marcador peak-hold de `peak_dbfs` isolado não dispara o popup.
- Este requisito supersede exclusivamente o comportamento sem timeout de UI-024. Permanecem os limiares, layout, acessibilidade, i18n e encerramento imediato de TX de UI-022, além da retenção amarela de UI-023.
- Não adicionar polling, chamadas de rede ou processamento de áudio; não alterar ganho, codec, VU Tap, XLXD, transcoder, Helix, protocolos ou serviços.


### UI-026 — Ícones discretos nos menus do XLX026

- Os dez links já existentes no menu principal do XLX026 devem exibir um ícone vetorial pequeno e semanticamente correspondente: Ao vivo, Módulos, Conectados, Suporte, APRS / D-PRS, Ranking, Certificado, Simulado ANATEL, Consulta de indicativo e Lista de refletores XLX.
- Ícones são SVG inline, decorativos para leitores de tela (`aria-hidden=true`), sem fontes externas, imagens remotas, dependências, JavaScript adicional ou requisições.
- A cor dos traços herda `currentColor`, acompanhando automaticamente o tema claro/escuro e os estados normal/hover/ativo.
- Preservar rótulos, ordem, rotas, estado ativo, cabeçalho, dimensões e comportamento do menu fixo/mobile. O menu fixo clonado deve conservar os ícones presentes na navegação original.
- Não alterar TX/RX, fotos, VU, transmissões simultâneas, histórico, dados, APIs, polling, áudio, XLXD, protocolos ou serviços.
- O painel de produção XLX026 possui overlay próprio com dez itens; não substituir seu `index.php` pelo template genérico de oito itens. Toda promoção deve partir do arquivo de produção atual, com hash, backup e rollback verificados.

### LIVE-028 — Identidade de operador, link externo e repetidora

- Para DMR e YSF/C4FM, separar o indicativo do operador do gateway de rede. Associar o evento Opening stream ao registro STATION por indicativo do operador, módulo, protocolo quando disponível e LastHeardTime com tolerância máxima de 2 segundos.
- O gateway deve vir exclusivamente do campo Via node do registro STATION correspondente, incluindo seu sufixo/módulo de origem. Não substituir o gateway pelo indicativo do operador quando a associação falhar.
- Se houver mais de uma associação igualmente válida, rejeitar a associação como ambígua e não inventar gateway.
- Quando o gateway confirmado for diferente do operador, exibir LINK em amarelo no cartão TX e no status do histórico enquanto o operador estiver online. Uma estação offline permanece Offline; LINK nunca deve mascarar desconexão.
- Consultar RadioID somente para gateways com identidade de estação comprovada ou repetidor local explicitamente elegível. Exibir REPETIDORA, cidade/UF, frequência, offset, rede e color code somente quando o RadioID confirmar exatamente o gateway. Um link externo sem cadastro de repetidora continua identificado como LINK, nunca como repetidora presumida.
- Preservar operador, gateway, sufixo do gateway e protocolo como campos distintos. Não usar geolocalização de IP para classificar operador, link ou repetidora.
- Não alterar XLXD, DMR, D-STAR, YSF, áudio, Helix, transcoder, portas, CallingHome, regras de TX ou serviços de rádio.

### UI-031 — Clima local no standby e distância condicionada a GPS/APRS

- Reposicionar o widget de clima e propagação já existente para dentro do cartão verde Aguardando transmissão. O widget só fica visível nesse estado; durante TX fica estacionado em um contêiner oculto, sem duplicar IDs, inicializações ou chamadas.
- Reutilizar a API de clima existente: geolocalização aproximada por IP como padrão e localização mais precisa pelo navegador somente após ação/permissão do visitante. Identificar claramente quando a localização for aproximada.
- No cartão TX, calcular a distância em linha reta entre a posição pública APRS/D-PRS recente do operador e a localização do visitante, usando Haversine no navegador.
- A posição do operador só pode ser usada quando o indicativo/SSID corresponder sem ambiguidade, as coordenadas forem válidas e o último beacon tiver até 15 minutos. Posições antigas, futuras, inválidas ou com múltiplos SSIDs candidatos não podem produzir distância.
- Se não houver GPS/APRS recente ou a localização do visitante estiver indisponível, exibir o motivo e não estimar a posição do operador por cidade, RadioID ou IP.
- Nunca geolocalizar o IP de transmissão: esse IP pertence ao hotspot, gateway ou peer de rede, não necessariamente ao operador de RF. Não exibir nem armazenar coordenadas exatas do visitante ou do operador.
- Reutilizar o snapshot público APRS/D-PRS existente, com cache local de 30 segundos e atualização limitada; não criar polling agressivo nem chamadas externas adicionais para a distância.
- Preservar responsividade, acessibilidade, seis idiomas, temas claro/escuro e funcionamento de TX/RX, histórico e múltiplas transmissões. Nenhuma alteração no core de rádio ou nos serviços.


### UI-032 — Clima local compacto no RX e busca por cidade/CEP

- O cartão RX/standby deve exibir somente o clima local; não renderizar propagação HF, dados solares, Kp, VHF/UHF tropo ou painéis meteorológicos independentes abaixo do cartão.
- O clima deve permanecer dentro do cartão standby, em layout compacto e responsivo, sem alterar a estrutura/estado de TX, multi-TX, histórico, protocolos ou áudio.
- Manter temperatura, sensação térmica, condição, umidade, pressão, vento, rajadas, probabilidade de precipitação e visibilidade quando disponíveis.
- Oferecer busca explícita por nome de cidade ou código postal/CEP usando Open-Meteo Geocoding API; apresentar os candidatos e exigir seleção quando houver ambiguidade. Nunca selecionar silenciosamente o primeiro resultado.
- A busca geográfica e a previsão devem ocorrer no backend PHP por HTTPS, com host allowlist, validação de coordenadas, limites de tamanho/tempo de resposta e cache. Não expor chaves (a API pública não exige chave para uso não comercial).
- Localização automática por IP aproximado e localização precisa via navegador mediante ação/permissão continuam disponíveis. Coordenadas selecionadas por cidade/CEP são aproximadas e não podem ser usadas como localização GPS do visitante no cálculo de distância APRS.
- Não consultar NOAA/SWPC no endpoint do widget local; não gerar chamadas de propagação sem interface/consumidor ativo.
- Atribuir crédito visível a Open-Meteo e GeoNames. O endpoint gratuito Open-Meteo é apenas para uso não comercial (limites publicados: 600/min, 5.000/h e 10.000/dia, sem garantia de disponibilidade). Dados meteorológicos Open-Meteo são CC BY 4.0; dados de geocodificação baseados em GeoNames seguem a licença de dados indicada pelo repositório geocoding-api (CC BY-NC 4.0). Uso comercial exige licença/plano comercial.
- Preservar seis idiomas, temas claro/escuro, acessibilidade e baixo consumo. Nenhuma mudança em XLXD, DMR, D-STAR, YSF, áudio, Helix, transcoder, portas ou serviços.

### UI-033 — Atividade de conexões no Ranking

- Adicionar dois cartões independentes sem alterar as métricas atuais do Ranking: (1) total de sessões aceitas pelo XLXD no dia civil anterior; (2) estações únicas que conectaram e que foram desconectadas no período selecionado.
- O segundo cartão oferece Hoje, Ontem, 7 dias, Este mês e Anual. Estação única é identificada por indicativo + sufixo, independentemente de reconexões, protocolo ou módulo; os totais de eventos/sessões são apresentados como informação secundária.
- A fonte de conexão é o journal do XLXD: somente eventos 'New client ... added with protocol' contam como conexão; somente 'Client ... removed with protocol' contam como desconexão. Pacotes de handshake, login, keepalive e sockets de monitor não contam como novas conexões.
- Desconexões representam remoção da sessão pelo XLXD e podem decorrer de encerramento normal, timeout ou keepalive; a interface não pode afirmar que todas foram manuais.
- O histórico é persistido no SQLite do coletor com IDs idempotentes, retenção limitada e backfill somente dos registros ainda retidos no journal. Cada período informa cobertura; nunca apresentar ausência de histórico como zero confirmado.
- Excluir nós DExtra internos quando o endpoint do evento for exatamente o endereço local configurado no ExecStart do XLXD. Não persistir IP/endpoint no banco de estatísticas.
- Reutilizar o JSON e o ciclo de atualização existentes do Ranking; não criar polling adicional, não alterar XLXD, protocolos, áudio, serviços de rádio ou layout de outras páginas. Layout desktop em dois cartões e empilhamento responsivo em telas estreitas.

- DATA-004 — O coletor Ranking V2 deve persistir eventos de conexão/desconexão XLXD em tabela separada, com deduplicação idempotente, identificação por indicativo+sufixo, limites de período em horário local, metadados de cobertura e preservação integral da tabela TX existente. IPs e payloads de tráfego não são armazenados.

### DATA-004 — Limite seguro de backfill de conexões

- O bootstrap automático do coletor deve recuperar no máximo os últimos 7 dias do journal, usando filtro de eventos XLXD. Não percorrer todo o journal histórico no timer de 2 minutos.
- Períodos mensais e anuais anteriores à data inicial persistida devem exibir cobertura parcial e a data desde a qual os eventos estão disponíveis. A coleta contínua amplia a série futura; backfill mais antigo exige procedimento separado, medido e autorizado.

### AUD-001 — Estabilidade de áudio multiprotocolo e processamento reversível

- Objetivo: investigar e reduzir áudio intermitente, cortes de sílabas e mudanças abruptas de qualidade sem mascarar defeitos de RF, origem, transporte ou vocoder.
- Separar caminhos antes de propor DSP:
  - DMR↔YSF DN: adaptação/reempacotamento AMBE+2 no XLXD; normalmente não passa por PCM, XOMBE ou Helix.
  - D-STAR↔DMR/YSF: transcoding AMBE/AMBE+2 por XOMBE/AMBED.
  - D-STAR nativo e YSF VW: caminhos distintos; não alterar para corrigir outro crossmode.
- Durante o incidente de 2026-12-24, o normalizador DMR foi retornado a global_natural_dmr=1 (somente medição) e os dois expansores XOMBE foram desligados como canário. Ganhos, EQ, binário XOMBE e core XLXD foram preservados.
- Esse estado é um canário de produção, não um padrão permanente do instalador até aprovação HW. Não reativar gate, normalização global ou novos filtros sem A/B auditivo, medições por direção e rollback.
- Não aplicar ganho/EQ global, não converter métricas RMS em prova de inteligibilidade e não considerar contadores AMBED isolados como perda RF audível.
- Critérios de aceite: A/B com rádios reais nos caminhos nativos e crossmode; ausência de cortes de sílabas, clipping e robotização adicional; ruído de pausa aceitável; frames retornados sem late/unfilled/drops nas amostras correlacionadas; latência/CPU dentro do baseline; VW, DN, D-STAR e múltiplos streams sem regressão.
- Evidência e estado atual: Issue #176; testes e limites em TEST-076; decisão DEC-2026-12-24-039.

### AUD-001 — adendo de buffer adaptativo

- Overrun drops do jitter buffer são uma falha de continuidade: a implementação de referência documenta uma lacuna de 20 ms por frame descartado.
- Não aumentar multiplicador, headroom ou limite de buffer em PROD sem build reproduzível, teste de rajada, medição de latência e regressão multiprotocolo. Buffer maior pode trocar cortes por atraso excessivo.
- Preservar o canário XOMBE sem expansor e DMR normalizer em medição-only enquanto a causa residual é investigada.

### AUD-001 — requisito adicional: preservar o replay inicial do transcoder

- O jitter-buffer overrun guard não pode descartar frames AMBE do replay pré-codec ainda pendentes de liberação aos ouvintes.
- A proteção normal contra crescimento de fila deve voltar a atuar somente depois que todos os frames transcodáveis do replay inicial tiverem sido liberados; streams sem replay mantêm o comportamento normal após o primeiro release.
- Não aumentar headroom, multiplicador ou atraso do buffer como substituto desta correção sem medição de latência e teste de rajada.
- O requisito é candidato SW/ENV até validação HW; não autoriza instalação automática em PROD.

### AUD-001 — preservar o perfil de ganho conhecido

- A correção do jitter replay não pode alterar ganhos de protocolo. Perfil PROD observado a preservar: GAIN_YSF_TO_DMR=0 dB e GAIN_DMR_TO_YSF=-4 dB (-0,4 dB).
- O build candidato deve aplicar e testar explicitamente esse perfil; nenhuma alteração de ganho/EQ faz parte do AUD-001.

### AUD-001 — gate de latência do replay inicial

- A preservação dos frames iniciais não pode degradar a baixa latência do XLX026. O pre-codec buffer admite até 100 frames (~2 s); o candidato pode reter esse backlog.
- Antes de produção, medir o atraso entre início do TX de origem e primeiro áudio recebido, tanto com replay de 0, 25 e 100 frames quanto em regime estável.
- Comparar com o baseline operacional; rejeitar a promoção se a latência percebida aumentar de forma incompatível com a conversação, mesmo que os drops diminuam.
- Exigir A/B auditivo em DMR, YSF e D-STAR; SW PASS não substitui HW.
