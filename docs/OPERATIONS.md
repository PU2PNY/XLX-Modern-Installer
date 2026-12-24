# Operação segura — XLX Modern Installer / XLX026

## Antes de qualquer mudança
1. identificar branch/commit;
2. registrar versão;
3. identificar baseline que não pode regredir;
4. conferir health/status/logs relevantes;
5. criar backup/ponto de retorno quando houver risco;
6. limitar escopo;
7. testar fora de produção quando possível.

## Produção
Não usar o XLX026 como ambiente de experimento. Mudança de core, protocolos, áudio/transcoding, rede, systemd, firewall, PHP/Nginx, banco ou persistência deve passar primeiro por laboratório/VPS.

## Diagnóstico
Preferir mecanismos já existentes no projeto: health, status, logs, self-tests e checks. Não instalar observabilidade pesada sem medir custo.

## Deploy
- documentação: branch + PR;
- código de baixo risco: branch + CI + regressão;
- mudança de infraestrutura: plano + backup + janela + validação + rollback;
- produção: somente após evidência compatível com risco.

### XLX026 — app.js customizado de produção

O arquivo ativo `/var/www/html/xlxd/assets/app.js` é um overlay customizado do XLX026 e não é byte a byte igual ao `dashboard/assets/app.js` genérico do instalador nem ao `assets/app.js` do repositório standalone. Ele contém recursos específicos do painel em produção. **Nunca substituir o arquivo inteiro por uma cópia genérica sem reconciliação e revisão do diff.**

Antes de alterar:
- registrar SHA-256, proprietário e modo do arquivo ativo;
- criar backup root-only e validar o backup por restore-to-temp;
- aplicar somente mudanças cirúrgicas sobre o arquivo ativo;
- preservar `root:root` e modo `0644` (modo `0600` impede o Nginx de ler o JavaScript e causa HTTP 403);
- executar `node --check`, confirmar HTTP 200 no HTML e no asset versionado e verificar o conteúdo servido;
- manter rollback pronto. Alteração JavaScript estática não exige reinício de XLXD, Nginx ou PHP-FPM.

## Pós-mudança
Registrar:
- commit;
- arquivos alterados;
- testes;
- resultado;
- regressões;
- rollback disponível;
- impacto observado.

## Proibido
- mudanças múltiplas sem isolamento;
- `chmod 777`;
- apagar arquivos sem backup;
- reiniciar serviços “para ver se resolve” sem diagnóstico;
- atualizar dependência crítica sem comparação de compatibilidade;
- publicar segredos/logs privados.

## Analisador passivo de transmissão
O serviço `xlx-modern-transmission-analyzer.service` observa cópias dos datagramas YSF recebidos. Ele não é proxy, não reencaminha tráfego e não altera áudio.

Estado local: `/var/lib/xlx-modern-transmission-analyzer/state.json`.
Eventos de anomalia: `/var/log/xlx-modern-transmission-analyzer/events.log`.

Interpretação:
- `likely_missing_frames`: somente quando salto de sequência e tempo decorrido são compatíveis;
- `counter_jump`: contador mudou de forma incompatível com perda temporal; não converter automaticamente em “pacotes perdidos”;
- `concurrent_endpoints`: mais de um endpoint recente para o mesmo indicativo;
- o V1 não mede ruído acústico, clipping ou equalização porque não decodifica AMBE/AMBE+2.

## Helix PCM Bridge
A integração experimental Helix deve ser operada em três fases explícitas:
1. `off` — comportamento legado; estado padrão;
2. `shadow` — Helix recebe PCM por datagrama Unix não bloqueante; não existe espera de resposta nem alteração do áudio transmitido;
3. `process` — PCM retornado pode ser usado somente após validação ENV e gate específico de áudio/rollback.

O cliente tem timeout local limitado a 5 ms na V1, com orçamento total por requisição e comportamento fail-open. Erro, socket ausente, timeout ou resposta inválida devem manter o PCM original; em `process`, a primeira falha fixa o restante daquele stream no legado. Não introduza API/cloud no caminho de áudio. Antes de qualquer mudança do transcoder ativo, registre PID, binário/hash, unit/config, tráfego ativo, proveniência das dependências usadas no build e ponto de retorno.

### Gate adicional antes de shadow

Antes de substituir o xuvd conhecido-bom por um build com suporte Helix, execute `experimental/helix-bridge/test-prod-equivalence.sh` em ENV usando:
- uma cópia exata do binário xuvd de produção;
- a árvore OP25 historicamente correspondente;
- opcionalmente o `helix-daemon` para validar `shadow`.

O teste deve ser bit-idêntico nos quatro caminhos do corpus. Não execute este teste em um host onde `127.0.0.1:10100` já esteja em uso. PCAP/corpus bruto de produção não deve ser versionado.

Não aumentar a deadline para esconder falhas sob contenção. A execução adicional do wrapper entregou todos os frames mas acionou fallback em ambos os streams: continuidade foi validada, confiabilidade process permanece PARCIAL. Avaliar scheduling/CPU/latência em soak dedicado antes de qualquer promoção.

### Operação Helix shadow em produção
- `helix-voice-shadow.service` observa PCM via Unix datagram local; ele não participa da entrega do áudio legado.
- `xlx-helix-monitor.timer` atualiza telemetria local a cada 30 s. A análise remota é limitada a cada 15 min ou mudança de anomalia.
- Nunca enviar áudio, conteúdo de voz, indicativo ou payload de rádio à API externa.
- O indicador do Live deve dizer `HELIX • MONITORANDO`/`SHADOW`, nunca `PROCESSANDO`, enquanto `XLX_HELIX_MODE=shadow`.
- Se Helix/monitor/OpenAI falhar, verificar o caminho legado antes de qualquer ação; não reiniciar XLXD por causa do observador.
- `process` continua proibido até seus gates próprios serem concluídos.

## Stereo Tool — operação da fundação LAB

A etapa atual é somente laboratório. Ela não instala Stereo Tool no XLX026, não altera `xlxd`/`xuvd` e não muda o áudio transmitido.

Procedimento permitido:
1. obter o artifact diretamente do fornecedor pelo administrador;
2. manter o artifact fora do Git e fora do webroot;
3. executar `experimental/stereotool/artifact_validator.py` em ambiente de laboratório;
4. interpretar `READY_FOR_SANDBOX` apenas como aprovação para a próxima etapa isolada;
5. registrar SHA-256, arquitetura, GLIBC, origem e resultado sem registrar licença/chave;
6. só depois construir/usar worker sandbox com o SDK oficial.

Rejeitar promoção quando:
- houver dúvida de origem/integridade do artifact;
- SDK oficial não estiver disponível;
- autorização comercial/jurídica para o uso pretendido não estiver escrita;
- licença estiver inválida/ambígua;
- houver crash, state leakage, audio drop ou crescimento de memória;
- latência/CPU/RAM não estiverem medidos;
- emergency bypass e restore não estiverem comprovados.

A unidade em `experimental/stereotool/systemd/xlx-stereotoold.service.example` é **referência**, não deve ser habilitada na etapa atual. A futura unidade deve permanecer `AF_UNIX`-only e sem web UI do fornecedor.

Não usar Stereo Tool para “corrigir” a instabilidade atual de `process` do Helix e não empilhar os dois DSPs automaticamente. Cada mecanismo mantém gates, benchmark e rollback separados.

## TX Turn Guard / anti-ping-pong

O candidato está em `experimental/tx-turn-guard/` e permanece desligado por padrão. `apply-and-build.sh` é somente LAB: aplica o patch à revisão XLXD aprovada e compila, sem instalar, reiniciar ou habilitar o recurso.

Configuração V1 de referência:

```text
XLX_TX_TURN_GUARD=1
XLX_TX_TURN_TRIGGER_MS=2000
XLX_TX_TURN_COOLDOWN_MS=7000
XLX_TX_TURN_RESET_MS=60000
```

Antes de qualquer canário:
1. validar o patch no commit upstream documentado;
2. executar `tests/test-tx-turn-guard.sh` e a suíte geral;
3. testar DMR MMDVM, YSF/C4FM e D-Star separadamente em ENV, incluindo EOT normal e timeout;
4. provar que Wires-X/link/unlink/keepalive/comandos legítimos continuam funcionando;
5. provar que terceiro usuário entra imediatamente durante a janela A/B;
6. provar que módulo independente não é bloqueado;
7. registrar binário/hash/unit/env atuais do XLXD e criar backup root-only;
8. restaurar o binário/config/unit conhecidos em ENV e revalidar protocolos;
9. somente então considerar canário PROD.

Eventos `TXTURN` não devem conter indicativo, RadioID, IP ou payload. O monitor de IA é consultivo e executado por timer separado; a OpenAI recebe somente contadores agregados. Ausência de chave/API não muda o comportamento do guard. Nunca usar resposta da IA como autorização para abrir/fechar stream.

## Chave VW YSF
Consulte `experimental/ysf-vw/README.md`. O padrão é desligado; `1` no arquivo root-owned `/etc/xlx-modern/ysf-vw.conf` admite novos PTTs VW, `0` recusa. Alterar pelo helper privado, sem restart. Ambos os rádios precisam aceitar VW; conversas com DN/DMR/D-Star usam DN. Confirmar o código/binário aprovado e concluir os gates ENV antes da primeira instalação do candidato.

No XLX026, a chave fica em Controle → Início → YSF · Voz larga (VW). A integração requer somente as três regras exatas de `experimental/ysf-vw/sudoers.example`, validadas com visudo. O teste como www-data confirmou alteração OFF→ON sem mudar o PID; não ampliar para sudo arbitrário.

## SoftAMBE PP5PK — avaliação somente LAB (issue #92)
O script experimental/softambe/lab-verify.sh admite --plan (sem rede, somente inventário) e --build (compilação temporária sem privilégios, proibida em host com rádio ativo). Nunca executar installer.sh externo no XLX026. Não iniciar ambed.service com xuvd porque ambos disputam UDP 10100; o modo --build não executa nenhum servidor. Após recuperar WartyWallaby, testar fonte/patch/compilação e comparar com xuvd em serviço isolado. Evidência SW não substitui ENV/HW/PROD.

## SoftAMBE — PROD autorizada em 2026-11-03
O usuário autorizou exceção ao LAB-first. Operação atual observada: \`xlx-softambe.service\` active/enabled, xuvd e Helix disabled/inactive; XLXD/binário e web sem alterações. A configuração copiada do PP5PK está em \`/opt/xlx-softambe/ambed.conf\`; os ganhos -20/+19 dB, EQ=0/0, gate=0/-50 e 3 pares são valores originais/mínima adaptação. Valores de EQ não nulos alteram D-STAR↔DMR/YSF, não DMR↔YSF DN. Não iniciar simultaneamente xuvd e ambed (UDP 10100).
Na próxima manutenção: verificar \`systemctl status xlx-softambe xlxd\`, \`journalctl -u xlx-softambe -n 40\`, health de rede, chamadas com áudio real e CPU/RAM; mudanças de configuração exigem backup, reinício somente de SoftAMBE e verificação. **Não rodar upstream installer.sh**: ele troca XLXD, dashboard e Apache. Procedimento e restore: \`experimental/softambe/PRODUCTION-20261103.md\`.

### Verificações após migração SoftAMBE — produção apenas
A pedido do operador, todos os testes novos ocorrem no XLX026 PROD. Preferir leitura de \`systemctl show\`, \`journalctl\`, \`ss\`, \`ps\`, hash do backup e HTTP. Não injetar pacotes sintéticos em sockets públicos nem reiniciar serviços para testar o monitoramento. Em 2026-11-03 foram observados registros AMBED com timeout pequeno, incluindo um contador inconsistente \`2 of 1\`; manter o dado separado e não alterar áudio por inferência. A qualidade RF depende de teste auditivo e decisão do operador. Se ruim, restaurar o snapshot anterior com o ROLLBACK.sh validado.

### Estado atual após insatisfação do áudio SoftAMBE — 2026-11-03
O operador rejeitou o áudio D-STAR⇄DMR do SoftAMBE; \`ROLLBACK.sh --apply\` restaurou xuvd e Helix shadow com preservação do núcleo XLXD, sem mexer em Nginx/PHP/Live/TOT. Manter \`xlx-unified-voice\` enabled/active no reboot, \`xlx-softambe\` disabled/inactive e não coexecutar transcoders na UDP 10100. O SoftAMBE continua arquivado na VPS para auditoria, não ativo. Não classificar como aprovado o áudio SoftAMBE; o relato negativo OPERATOR é evidência suficiente para não reintroduzir este backend. Pós-rollback: xuvd processou 201 frames com 0 failures em log, mas a qualidade auditiva restaurada ainda requer escuta.


## Canary Xombe (2026-11-26)
Consultar `experimental/xombe/README.md` antes de operar. Override volátil; não reiniciar supondo persistência. Não trocar transcoder durante streams ativos. Não alterar enablement sem plano de boot/rollback.

## Xombe V4 — operação
O backend direto está aprovado pelo operador e ativo. Ver `experimental/xombe/README.md`. Não reiniciar AMBED durante streams; mudança de versão exige backup e validação. O serviço mantém nome legado `xlx-softambe.service`; o binário ativo é Xombe V4. XLXD não precisa reiniciar.

## Ranking V2 — coleta e diagnóstico

- O instalador genérico provisiona `xlx-modern-ranking-v2.timer` e o serviço `oneshot` correspondente. No XLX026 de referência, a instância usa `xlx026-ranking-v2.timer`, `xlx026-ranking-v2.service`, o coletor `/usr/local/sbin/xlx026-ranking-v2.py` e os dados em `/var/lib/xlx026-ranking/{ranking.sqlite3,ranking.json}`.
- O timer executa a coleta a cada 2 minutos. O serviço `Type=oneshot` aparecer como `inactive/dead` depois de terminar é normal; confirme o timer em `active/waiting` e confira o horário `generated_at` do JSON.
- O coletor lê eventos de abertura/fechamento do journal do XLXD e grava SQLite persistente mais um JSON público atômico. Não apagar, recriar ou zerar o SQLite para corrigir um ranking vazio.
- Se o XLXD registra atividade mas o ranking não cresce, compare o texto real de `Opening stream` com os formatos reconhecidos pelo parser. Mudanças de formato podem permitir que o serviço termine com código 0 sem inserir novas linhas.
- Backfill exige preservar o banco, validar a correlação abertura/fechamento e criar backup consistente do SQLite (API `Connection.backup`, incluindo WAL) antes de alterar `meta.last_scan`. Como o fechamento atual informa apenas o módulo, não atribuir duração por indicativo quando há mais de uma abertura simultânea no mesmo módulo.

## TOT180 — operação do limite de transmissão

O limite TOT180 encerra o stream DV após 180 segundos contínuos, medidos desde a abertura efetiva do stream. O cliente permanece conectado ao refletor. Após o corte, o endpoint UDP continua temporariamente impedido de abrir outro stream enquanto ainda envia frames; EOT ou 1,6 segundo sem frames libera a estação.

Sinal de log esperado na implementação: `TX time limit reached for stream ... after 180 seconds`, seguido do fechamento normal do stream do módulo. A validação deve confirmar que o card TX desaparece, a estação continua conectada e um novo PTT funciona depois de EOT/idle. Não confundir esse mecanismo com o indicador visual LIMIT 180s, o intervalo de câmbio ou a pausa DMR.

Não testar TOT reiniciando o XLXD. A receita sintética D-STAR/YSF/DMR foi aprovada em WartyWallaby e o binário TOT180 foi promovido em PROD em 2026-12-08. Para validar RF, executar uma transmissão controlada com duração superior a 180 s em janela sem outra TX crítica e observar `TX time limit reached for stream ... after 180 seconds`, fechamento do card TX e permanência do cliente conectado; depois testar novo PTT após EOT/idle. O evento RF e soak ainda estão pendentes. Não modificar SoftAMBE, normalizador DMR, Helix ou dashboard durante essa validação. Backup e rollback: `docs/RECOVERY.md`, seção TOT180 — promoção PROD 2026-12-08.

## VU de áudio no box TX — interpretação

O texto ao lado do VU indica o nível RMS recebido pelo servidor:
- até 4 luzes azuis: MUITO BAIXO — orientar o operador a aumentar o nível de transmissão;
- 5–6 azuis: BOM NÍVEL;
- verde (7–13): ÓTIMO;
- amarelo (14–16): RUIM;
- vermelho (17–18): PÉSSIMO — o painel exibe alerta central para reduzir o nível do microfone/áudio.

O alerta é apenas informativo: não bloqueia o operador, não reduz ganho automaticamente e não altera o áudio. O popup abre quando uma amostra `audio_vu` fresca atinge 17–18 segmentos RMS vermelhos e permanece por até 7.000 ms após a última amostra vermelha distinta; cada nova amostra vermelha reinicia o prazo. Releituras do mesmo `ts_ms` não renovam a contagem. Sem novo pico por 7 segundos, remove somente a entrada daquele stream; novo pico após a expiração pode reabrir o aviso. Fim do TX ou troca de stream remove imediatamente e cancela o timer. Transmissões simultâneas têm timers independentes. O marcador peak-hold de `peak_dbfs` isolado não dispara o popup. A medição indica nível recebido, não comprova BER, clipping ou qualidade subjetiva completa.

## Identidade de gateway e distância no Ao Vivo — LIVE-028 / UI-031

A identidade exibida deve seguir a evidência do XLXD: indicativo do operador no evento de stream e gateway no campo Via node do registro STATION correspondente. Para DMR/YSF, a associação exige indicativo, módulo, protocolo quando disponível e horário compatível em até dois segundos. Mais de um candidato igualmente válido significa identidade ambígua; não preencher gateway por suposição.

O rótulo LINK indica acesso por outro gateway/rede apenas enquanto o operador está online; uma estação desconectada continua Offline. O rótulo REPETIDORA e os detalhes de frequência, offset, cidade/UF, rede e color code só aparecem depois de uma correspondência exata com RadioID. Um link externo não é automaticamente uma repetidora.

O clima local reutiliza api/ham-weather.php e o widget atual. O IP do visitante fornece localização aproximada; a localização do navegador só é usada quando o próprio visitante concede permissão. O widget aparece no cartão standby e fica oculto durante TX.

A distância usa o snapshot público /api/digital-lab.php e apenas uma posição APRS/D-PRS válida, única e com last_seen de até 15 minutos. O cálculo Haversine ocorre no navegador. O snapshot é armazenado em memória por até 30 segundos. Não usar o IP do transmissor, localização municipal do RadioID ou posição antiga para estimar a distância. Ausência de posição deve ser apresentada como indisponibilidade, não como zero quilômetro.

O campo de redes do RadioID representa redes cadastradas/suportadas pela repetidora, não a rota efetivamente usada por uma sessão. Para a rota da sessão, usar somente o `Via node` observado no XLXD.

## Ranking V2 — atividade de conexões

- O coletor de atividade usa somente 'New client ... added with protocol' e 'Client ... removed with protocol' do journal do XLXD. Handshake, login, monitor socket e keepalive não representam uma nova sessão.
- A métrica de ontem é a quantidade de sessões aceitas. O cartão por período apresenta estações únicas por indicativo+sufixo e, em texto secundário, quantidade de sessões abertas/encerradas.
- “Desconectou” significa que o XLXD removeu a sessão; isso inclui desconexão normal, timeout e keepalive. Não interpretar como desligamento manual do rádio.
- O SQLite mantém a tabela connection_events separada da tabela TX. Nunca apagar/recriar ranking.sqlite3 para corrigir contadores. A tabela nova não armazena IP/endpoint.
- O primeiro backfill usa journalctl --grep e começa na primeira entrada disponível do journal. A cobertura anual pode ser parcial se o journal começar depois de 1º de janeiro; a UI deve mostrar a data inicial observada.
- Antes de backfill manual ou alteração do coletor, criar backup consistente do SQLite com Connection.backup() (incluindo WAL). Não editar meta.last_scan nem apagar registros para “zerar” a estatística.
- O coletor atualiza o JSON no timer já existente de dois minutos; a interface reaproveita o refresh atual de 60 segundos. Não criar timer, endpoint de polling ou consulta externa adicional.

- O bootstrap automático é limitado aos últimos sete dias; não iniciar replay integral do journal dentro do timer de dois minutos. Mês e ano ficam parciais antes da data inicial persistida. Backfill mais antigo exige execução separada, medição de duração/CPU e autorização.

## SOAK passivo XLX026 — 15 dias

Instalação de produção atual:
- Script: /usr/local/sbin/xlx026-soak15.py
- Serviço oneshot: xlx026-soak15.service
- Timer: xlx026-soak15.timer (amostra a cada 5 min)
- Dados privados: /var/lib/xlx026-soak15/ (root-only)
- Relatório sob demanda: sudo /usr/bin/python3 /usr/local/sbin/xlx026-soak15.py report
- Estado: sudo /usr/bin/python3 /usr/local/sbin/xlx026-soak15.py status
- Verificar timer: systemctl list-timers xlx026-soak15.timer
- Ver logs: journalctl -u xlx026-soak15.service --since today --no-pager

O coletor não altera serviços nem o caminho de rádio. Captura logs relevantes dos serviços XLXD/XOMBE/normalizador/VU e kernel, estados e reinícios, API Live, UDP/interface counters, sockets, CPU/memória/disco. Os erros UDP são analisados por delta; o valor cumulativo não significa que houve erro novo no intervalo. A janela termina automaticamente após 15 dias e o coletor para somente o próprio timer.

Análises diárias às 08:00 BRT devem comparar a janela móvel de 24 h com os dias anteriores. Correções automáticas só podem usar ações determinísticas, reversíveis e previamente autorizadas; alterações no core, áudio, codecs, portas, rede, firewall ou regras TX exigem o processo de mudança e rollback do projeto.

## Controle — Monitoramento SOAK15

Abrir /controle/?view=soak após autenticação administrativa. Selecionar 24h, 7d ou 15d; usar Atualizar para nova leitura. A tela apresenta progresso, eventos recentes, timeouts AMBED, streams, estatísticas de pacotes, API Live, keepalive, monitor sockets, serviços/reinícios, UDP e interfaces por delta, recursos do host e resumo diário.

Downloads disponíveis:
- Pacote completo .tar.gz (state sanitizado, amostras, eventos e relatórios).
- Eventos .jsonl.
- Amostras .jsonl.
- Último relatório .md.

Os exports são executados por /usr/local/sbin/xlx026-control-helper através de regras exatas em /etc/sudoers.d/xlx026-soak15-control. Não conceder acesso direto de www-data a /var/lib/xlx026-soak15. Os dados brutos podem conter callsigns/IPs; não anexar ao GitHub nem publicar. O painel não inicia, pausa, reinicia ou altera o coletor.

## Cabeçalhos HTTP do Controle

O Nginx é a única origem de X-Frame-Options, X-Content-Type-Options e Referrer-Policy. O PHP do Controle não deve emitir cópias desses cabeçalhos; mantém somente CSP (incluindo frame-ancestors none), noindex e no-store. Ao revisar respostas HTML e downloads, confirmar uma única ocorrência de cada cabeçalho global.
