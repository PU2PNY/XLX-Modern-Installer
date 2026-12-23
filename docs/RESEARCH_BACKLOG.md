# BACKLOG XLX026 — pesquisado, ainda não aplicado ou não comprovado

Este arquivo separa recomendações de fóruns/comunidades/boas práticas do estado realmente confirmado no repositório. Nada abaixo autoriza alteração automática de produção.

## A — confirmado como pendência de governança
### A1. Reconciliar versão e GitHub Release
- `VERSION`/README: 1.4.6.
- última GitHub Release observada: v1.2.14.
- ação: decidir se 1.4.6 deve ganhar tag/release ou se a documentação deve ser ajustada.
- risco: baixo, desde que não publique artefato não validado.

### A2. Corrigir drift documental
- Em 2026-09-28 foi confirmado que `main` ainda continha `STATUS.md`, `ARCHITECTURE.md`, `BETA-TESTING.md` e `docs/FEATURES.md` com referências obsoletas a Apache/dry-run.
- ação: correção isolada em branch/PR, com teste de regressão documental.
- critério de encerramento: merge + CI da PR; não confundir com validação de runtime em produção.

### A3. Proteger branch principal
- `main` foi observado como não protegido em 2026-09-21.
- candidato: exigir PR/CI antes de alterações diretas.
- aplicar somente após verificar que não bloqueia o fluxo atual do mantenedor.

## B — sem evidência suficiente de aplicação no servidor/repositório
### B1. Ordenação explícita do XLXD após rede pronta
Relatos de comunidade sugerem evitar corrida de boot aguardando rede operacional. Não aplicar `sleep 45` cegamente. Preferir dependência systemd em `network-online.target` se o problema existir e houver prova nos logs.

### B2. Atualizações automáticas de segurança do Debian
Não foi comprovado nesta auditoria se `unattended-upgrades` está configurado no servidor real. Validar antes de propor, pois atualização automática também pode introduzir regressão operacional.

### B3. Política explícita de logrotate para logs XLXD/customizados
Não comprovada nesta auditoria. Primeiro identificar quais logs já são cobertos por journald/logrotate.

### B4. Monitoramento/alertas externos
Prometheus/Grafana/Monit/Zabbix foram citados como possibilidades, mas não há justificativa para adicionar peso ao servidor enquanto Health/self-tests existentes forem suficientes. Só adotar se existir requisito mensurável.

### B5. Teste real de restauração
Backups são documentados, mas esta auditoria não encontrou evidência atual de um restore test completo da versão corrente. Deve ser feito em ambiente descartável.

### B6. Validação independente em VPS Debian 12
Há runtime gate e documentação de beta, mas uma nova instalação limpa da revisão atual deve ser registrada com commit, ambiente e evidência antes de promover mudanças críticas.

### B7. Stereo Tool — autorização/licenciamento para refletor multiusuário
A documentação pública analisada não resolve com segurança se o modelo de uso do XLX026 — áudio de terceiros em refletor público, múltiplos contexts/streams e SDK em servidor — está coberto pela licença comum nem como “instance” é contada.

Ação: obter resposta escrita da Thimeo sobre uso multiusuário, prestação de funcionalidade via Internet, contexts/instances, SDK, backup e servidor público. Sem essa resposta, `PROCESS_CANARY`/`PROCESS` permanecem bloqueados.

### B8. Stereo Tool — contrato runtime do SDK e sizing real
A fundação estática não prova thread-safety/reentrância, custo por context, canais/formato PCM aceitos, funções exatas da API, latência, CPU ou RAM.

Ação: somente após artifact/SDK legítimos fornecidos pelo administrador, validar headers/exemplos oficiais em worker isolado, medir N=1/2/4/8/12/16/20 contexts e congelar o contrato PCM/SDK. Não inferir nomes de funções nem sizing a partir de terceiros.

## C — não aplicar agora
### C1. Upgrade do XLXD apenas por versão
Não promover 2.6.x ou qualquer versão numericamente superior sem laboratório. O baseline atual tem prioridade sobre novidade.

### C2. Ferramentas pesadas de observabilidade
Não instalar apenas por “boas práticas”. Medir necessidade, RAM/CPU/I/O e ganho operacional.

### C3. Delay fixo de boot como solução genérica
Um `sleep` fixo mascara causa. Usar somente como workaround temporário quando logs comprovarem corrida de inicialização e uma dependência systemd correta não resolver.

## D — obsoleto/superado pelos fatos atuais
### D1. “Integrar painel moderno ao instalador”
Já está superado: o README atual documenta dashboard moderno como parte do instalador.

### D2. “APRS/certificados externos”
Superado: arquitetura atual documenta APRS/D-PRS e certificados nativos no repositório principal.

### D3. “Instalação real ainda desabilitada”
Superado: documento antigo estava obsoleto e contradizia o instalador/release atual.

## Regra
Antes de tirar qualquer item deste backlog:
**evidência local → requisito → teste → backup/rollback → laboratório → resultado → decisão registrada → somente então produção.**

## E — SoftAMBE PP5PK (2026-11-03, issue #92): LAB apenas
- Origem pinada: PP5PK/XLX-SoftAMBE_Installer@eff797298744f3b2e1db7bb5b9424db18a03827b, PP5PK/xlxd@f10f91bdc5c19ad5b435d96a6595f945403e093a.
- Patch de 65 arquivos / ~14.892 linhas, contendo vocoder com licenças externas a auditar (GPL/ISC/IMBE) e risco de patente AMBE/AMBE+2 a verificar.
- Recurso: AMBE D-STAR ↔ AMBE+2 DMR/YSF; **não** equaliza diretamente DMR↔YSF DN.
- Bloqueios: mesmo UDP 10100 usado por xuvd; serviço ambed upstream root/BindsTo; Apache versus Nginx; núcleo XLXD personalizado com VW, TOT e turn guard.
- Estado: script opt-in com --plan e --build em ambiente isolado, testes SW específicos; WartyWallaby offline. Nenhum serviço alterado.
- Próximos gates: check de patch/compilação em laboratório, DSP/áudio A/B com rádios, desempenho, licenças, backup e restore efetivo.

### E — atualização factual posterior, PROD 2026-11-03
O operador autorizou a execução direta em produção sem laboratório, registrando exceção aos gates. **Migração de backend aplicada** com snapshot privado SHA verificado, rollback real de xuvd/Helix após falha inicial, build SoftAMBE e health/canais/streams/HTTP validados no PROD. Ver \`experimental/softambe/PRODUCTION-20261103.md\`. Permanecem pendentes: áudio RF, soak, aceitação subjetiva e impacto no tema separado DMR↔YSF DN #91. Os riscos arquiteturais da avaliação inicial continuam válidos como advertência contra a execução do instalador completo.

## F — szechyjs/mbelib (2026-11-03; issue #95)
O repositório \`szechyjs/mbelib@9a04ed5\` contém versão 1.3.0 (2019) com decoder/sintetizador IMBE/AMBE, copyright ISC e aviso de possíveis patentes. O código xuvd do XLX026 já inclui cabeçalho e funções \`mbe_*\` derivadas da família mbelib/OP25; o ELF ativo mostrou funções incorporadas sem \`libmbe.so\` dinâmica. **Não confundir equivalência de API/linhagem com correspondência binária exata ao upstream.** Instalar um segundo libmbe1 não altera o xuvd estaticamente compilado, podendo criar ABI/origem duplicada. Por enquanto, somente estudo/proveniência; sem mudança de áudio, porta, core, systemd ou instalador. Lacuna futura exigiria corpus com direção, clipping, FEC e resultados reproduzíveis, testes de hardware e rollback. Documento: experimental/mbelib/README.md.



## G — XLXD adaptive jitter RTT correlation (2026-12-23): LAB ONLY

- Confirmed code-level defect in the available source: one stream-wide `m_StatsTimer` is reset for each outgoing AMBEd frame and read for each response, even though responses carry an echoed PID.
- Production journal shows repeated overrun drops, but the RTT defect is not yet proven to explain every drop or the largest burst events.
- Candidate patch stores send time by PID and removes it on matched response, release/drop and stream close. Pinned source/build recipe: `experimental/xlxd-jitter-rtt-per-pid/`.
- SW patch apply/build and focused correlation test passed in isolation. No production change.
- Blockers: exact active-binary source/build provenance; independent staging; protocol/concurrency/late-response/PID-wrap tests; soak and before/after measurements; verified rollback.
- Do not promote solely because the laboratory build passes.


### G — atualização final de laboratório (2026-12-23)

- RTT candidate build e teste focado PASS; SHA 425ec0a3...
- Baseline candidate 113cc5e9... não reproduz 786269c7...; 198/202 fingerprints coincidem, quatro funções YSF VW divergem.
- Active candidate 8f68959a... não reproduz 87b46acb...; 198/203 fingerprints coincidem, quatro funções YSF VW e um construtor DMR TA divergem.
- Patch VW nativa PP5PK não aplica ao perfil a79/G3-TOT; o port G3/TOT passa em transporte sintético, mas não equivale à implementação de produção.
- O source snapshot de produção não foi encontrado em /usr/src, /tmp, /var/tmp, /root ou backups pesquisados. Não reverse-engineer nem promover sem revisão.
- WartyWallaby é um host XLXD ativo, não staging. Nenhum staging independente foi confirmado.
- Próximo gate: recuperar a fonte exata das cinco funções divergentes ou validar uma portabilidade com fingerprint e regressão; depois staging, RF/áudio, soak, métricas e rollback.


### G — atualização de linhagem e ambiente (2026-12-23)

- Origem do patch VW nativo confirmada: PP5PK/xlxd@e69f2dcdd9cf004d5ad199f85c27f1fa1e7e5004, revisão 2.5.3. O binário histórico de outubro não coincide nos fingerprints YSF com o baseline atual de dezembro.
- Os archives ysf-vw-source-lab-20261023.tgz e vw-baseline-source-20261023.tgz não preservam OnVwPacketIn; a árvore atual a79 também não. A fonte/patch que gerou as funções YSF VW do baseline 786269... permanece ausente.
- A suíte geral tests/run-all.sh passou em CI Debian 12 (51388628159); Installer CI e Stream identity também passaram.
- Reconstrução exata continua FAIL fechado nos hashes; candidato RTT por PID e teste focado PASS.
- Sem staging independente: SentinelX não possui integração de provisionamento cloud; WartyWallaby é XLXD público ativo e não foi usado.
- Sem acesso a hardware/radio remoto: áudio RF e soak permanecem pendentes.
- Próxima ação: obter a fonte/patch da build de dezembro, disponibilizar VPS staging Debian 12 isolada e acesso de teste a rádios YSF VW/DMR/D-STAR. Não promover por inferência.
