## Antes de qualquer mudança
1. identificar branch/commit;
2. registrar versão;
3. identificar baseline que não pode regredir;
4. conferir health/status/logs relevantes;
5. criar backup/ponto de retorno quando houver risco;
6. limitar escopo;
7. testar fora de produção quando possível.

## Diagnóstico
Preferir mecanismos já existentes no projeto: health, status, logs, self-tests e checks. Não instalar observabilidade pesada sem medir custo.

## Deploy
- documentação: branch + PR;
- código de baixo risco: branch + CI + regressão;
- mudança de infraestrutura: plano + backup + janela + validação + rollback;
- produção: somente após evidência compatível com risco.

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

## Ranking V2 — coleta e diagnóstico

- O instalador genérico provisiona `xlx-modern-ranking-v2.timer` e o serviço `oneshot` correspondente. No XLX026 de referência, a instância usa `xlx026-ranking-v2.timer`, `xlx026-ranking-v2.service`, o coletor `/usr/local/sbin/xlx026-ranking-v2.py` e os dados em `/var/lib/xlx026-ranking/{ranking.sqlite3,ranking.json}`.
- O timer executa a coleta a cada 2 minutos. O serviço `Type=oneshot` aparecer como `inactive/dead` depois de terminar é normal; confirme o timer em `active/waiting` e confira o horário `generated_at` do JSON.
- O coletor lê eventos de abertura/fechamento do journal do XLXD e grava SQLite persistente mais um JSON público atômico. Não apagar, recriar ou zerar o SQLite para corrigir um ranking vazio.
- Se o XLXD registra atividade mas o ranking não cresce, compare o texto real de `Opening stream` com os formatos reconhecidos pelo parser. Mudanças de formato podem permitir que o serviço termine com código 0 sem inserir novas linhas.
- Backfill exige preservar o banco, validar a correlação abertura/fechamento e criar backup consistente do SQLite (API `Connection.backup`, incluindo WAL) antes de alterar `meta.last_scan`. Como o fechamento atual informa apenas o módulo, não atribuir duração por indicativo quando há mais de uma abertura simultânea no mesmo módulo.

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


## Supervisão emergencial DCS (OPS-008)

`python3 scripts/xlx026-dcs-feedback-guard.py --self-test` verifica o detector antes de qualquer instalação. Executar como serviço isolado somente por prazo absoluto de incidente, com `--interface`, `--local-ip` e `--deadline` (epoch UTC), após validar interface/endereço e regra `nft -c`. Requer tcpdump e nftables. O script usa o snapshot de nós, não grava áudio nem PCAP; eventos privados e status em `/var/lib/xlx026-dcs-feedback-guard`, arquivos com rotação limitada. A supervisão não substitui a lógica normal de PTT/TOT. Caso instalado com unidade transitória `xlx026-dcs-feedback-guard`, verificar `systemctl status xlx026-dcs-feedback-guard` e consultar `status.json`. Rollback: parar exclusivamente a unidade, verificar que a tabela `inet xlx026_dcs_feedback_guard` foi removida e, apenas se ainda existir, remover essa tabela dedicada. Nunca limpar ruleset inteiro. Um reboot encerra unidade transitória; não tratar como soak completo. Não automatizar edição do core com base nesses eventos; investigar, testar e versionar separadamente.
