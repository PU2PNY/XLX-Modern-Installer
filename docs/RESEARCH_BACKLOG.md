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

## G — Incidente de áudio multiprotocolo intermitente (2026-12-24; Issue #176)

- Sintoma OPERATOR: áudio ruim e oscilante para vários operadores; ainda é necessário separar protocolo nativo, crossmode, origem, transporte e receptor.
- DMR↔YSF DN é adaptação AMBE+2 no XLXD e não passa pelo expansor XOMBE/PCM; o canário XOMBE não pode corrigir esse caminho.
- D-STAR↔DMR/YSF usa XOMBE/AMBED. Logs pré-canário registraram atenuação em 60.236/179.648 frames de 380 streams; inclui frames silenciosos/baixos e não prova fala cortada.
- O normalizador DMR estava em modo global ativo; foi retornado a medição-only (global_natural_dmr=1). Os expansores XOMBE foram desligados em ambas as direções como canário, sem mudar ganhos/EQ.
- WartyWallaby confirmou somente inicialização/bind; PROD confirmou continuidade de um stream. HW A/B, ruído, inteligibilidade e regressão permanecem pendentes.
- Preservar o core XLXD atual; o hash PROD a4058ea0... corresponde ao candidato em backup privado, mas o manifesto não identifica commit exato. Não reconstruir até reconciliar proveniência.
- Relacionados: #91 (DMR↔YSF DN), #97 (corpus/calibração), #118 (cortes D-STAR). Critérios e estado em TEST-076 / RELEASE_STATUS / DECISIONS.

### G.1 — Jitter-buffer overrun após canário (2026-12-24)

- Pós-canário: 9 streams, 8.901 enviados, 8.885 retornados, 0 late, 0 unfilled, 16 drops em 2 streams (7 e 9); peak 24/25; arrival_max 109/122 ms.
- A fonte de referência em WartyWallaby associa cada overrun drop a uma lacuna de 20 ms. O binário PROD contém instrumentação de peak occupancy e drops@first/last; ainda falta provar source/build exato.
- Hipótese a testar: rajadas de entrega fazem a ocupação ultrapassar max(2x alvo, alvo + 12 frames). Não assumir que aumentar headroom é solução: pode acrescentar até centenas de ms de latência.
- Reproduzir primeiro o build XLX026 da branch main em WartyWallaby e comparar SHA com PROD; job ativo: job_c3177976acde. Não duplicar o build.
- Nenhuma mudança de jitter buffer em PROD. Relacionado à Issue #176 e DEC-2026-12-24-040.

### G.2 — Replay pré-codec e overrun do jitter buffer (2026-12-24)

- Hipótese de implementação: o primeiro release não garante que o replay pré-codec tenha sido totalmente liberado; a proteção atual pode descartar frames desse replay.
- Candidato lab: CJitterReplayGuard conta frames AMBE transcodáveis antes do replay e só habilita overrun depois de liberados todos.
- Unit test PASS; build manual PASS; regressão TOT180 DCS/YSF/DMR PASS. Build limpo versionado ainda em execução; DMR pause status publication warning não resolvido em laboratório.
- Nenhum áudio real testado e nenhum binário instalado. Exigir HW A/B e medição de latência antes de promover.
- Issue #176; TEST-078; DEC-2026-12-24-041.

### G.3 — Perfil de ganho no build reproduzível

- O binário PROD codifica YSF→DMR 0 dB; o build main original codifica +1 dB. DMR→YSF -0,4 dB permanece igual.
- Patch de build xlxd-prod-gain-profile.patch adicionado para preservar o perfil conhecido; o candidato manual anterior e o job iniciado antes do patch não são promovíveis.
- Novo build limpo e teste HW ainda necessários.

### G.4 — Build limpo e reconciliação do perfil de ganho

- Build limpo com jitter replay guard passou em job_ead0ef6fed26; candidato e04c5576 contém +1 dB YSF→DMR e foi retido.
- Build final com perfil PROD 0 dB YSF→DMR / -4 dB DMR→YSF em andamento: job_a6492bbdd36a.
- Nenhum dos candidatos foi instalado; HW continua pendente.

### G.5 — Gate de latência do replay guard

- O pre-codec buffer pode reter até 100 frames (~2 s); a nova guarda pode aumentar o atraso inicial ao preservar o replay.
- Medir 0/25/100 frames, latência de primeiro áudio e latência estável contra baseline. Pico PROD observado de 25 frames (~500 ms) não limita o pior caso.
- Não promover sem A/B HW e confirmação de que a continuidade melhorou sem comprometer a conversação.

### G.6 — Build final com perfil de ganho PROD

- job_a6492bbdd36a PASS; SHA 8ab1a0571e3010367cbc5725055d88263054301ff5d9b9d1e5cc808e0c6d1f5f.
- GAIN_YSF_TO_DMR=0 e GAIN_DMR_TO_YSF=-4 preservados; unit test e TOT180 DCS/YSF/DMR PASS.
- Sem AMBED no laboratório; áudio real não testado. Replay buffer pode adicionar até ~2 s no pior caso; latência/HW obrigatórios antes da promoção.
- Não instalado em PROD.
