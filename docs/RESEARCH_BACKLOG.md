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


## DMR-SVC — serviços adicionais (2026-12-21; pesquisa, não instalação)
- ETSI TS 102 361-2: https://www.etsi.org/deliver/etsi_ts/102300_102399/10236102/02.05.01_60/ts_10236102v020501p.pdf — TA e GPS in-band, LC alternado preservando late entry. TS 102 361-3 é referência de dados. Não confundir Tier III/trunking com Tier II convencional.
- https://github.com/kf7eel/hbnet — GPS/APRS/SMS, encaminhamento unicast, aplicações externas, MQTT, registro de peers; projeto em desenvolvimento, não instalar inteiro; avaliar apenas data gateway opt-in em laboratório, licença e interoperabilidade.
- https://github.com/g4klx/DMRGateway — interop múltiplas redes e anúncios; software de gateway no hotspot, não outro master obrigatório no XLX. Comandos Private Call de controle precisam continuar distintos de voz privada.
- https://github.com/kf7eel/hbnet_external_services — consultar clima, mensagens, páginas curtas; adotar, se houver necessidade, comandos simples PING/ECHO/ID/STATUS e clima, mensagens APRS bidirecionais, caixa de entrada com consentimento/limites; não habilitar email público, MQTT público, controle remoto ou loops inter-redes por padrão.
- https://github.com/n0mjs710/HBlink4 — experiência OpenBridge entre redes; apenas após parceria e isolamento, sem reencaminhar voz privada ou dados sem rota explícita. Avaliar TG dinâmicas, roteamento por ID e eco isolado, sem duplicar serviço existente.
- Também avaliar GPS dedicado por fabricante, confirmação de SMS, qualidade por slot/BER/RSSI/packet loss, presença e identificação de repetidor verificadas, chamadas de grupo em ambos slots como estudo (não mudar slot/CC atual), CSBK sinalização/diagnóstico. Não habilitar radiokill/stun, monitoramento de microfone remoto, criptografia de tráfego amador ou trunking sem avaliação técnica/regulatória.
- Não afirmar ausência de todos os itens acima: ausência confirmada apenas para TA TX e encaminhamento Private Call no core inspecionado; monitor passivo não comprova serviço de SMS/dados. Ver DMR-SVC e matriz.

- DMR-SVC-002/005: planejar autenticação opt-in por gateway, vínculo de identidade de assinante (gateway autenticado não prova sozinho o operador), rotas unicast sem broadcast, limites e testes HW. DMR-SVC-003A CRC UDT passivo implementado; UDT NMEA/texto, SMS e APRS bidirecional continuam em estudo, sem confundir CRC com interpretação/entrega.

- DMR-SVC-002A: standalone authentication and destination-policy test passed; next actual isolated integration, rate limiting/replay risk review, gateway enrollment, revocation, real client and RF verification. No production forwarding. CSBK and NMEA header observation now displayed; these counts do not prove interpretation of messages.

- DMR-SVC-002B: actual isolated local UDP integration PASS. Next: opt-in segregated gateway pilot, real hardware, subscriber identity, revocation/DoS/NAT and collision risk review; only then live authentication deployment and private messaging. No global strict activation on current public clients.
