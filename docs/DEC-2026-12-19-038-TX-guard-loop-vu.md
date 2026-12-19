# DEC-2026-12-19-038 — TX guard por estação, proteção contra loops e orientação de áudio

**Status:** requisito aprovado pelo operador; implementação e promoção ainda pendentes.
**Base documental:** main fbb528085750decff8656ac5670b84e98f811425.
**Escopo:** XLXD TX admission/close, estado de penalidades, histórico/API do dashboard e alerta visual do VU. Não alterar o caminho de áudio, ganho, codec, transcoder ou RF.

## 1. Anti-Ping-Pong V1 — substituir a lógica de dupla

A lógica anterior de detecção de dupla A→B→A e bloqueio de ambos os participantes fica **supersedida**. Não desenvolver nem promover V2 multiestação.

A nova V1 é individual por estação e módulo:
1. Após o EOT de qualquer estação, outra estação que abrir TX antes de completar 3.000 ms recebe uma infração individual.
2. A primeira e a segunda infrações da mesma estação dentro da rodada de conversa são apenas contabilizadas; não bloqueiam a transmissão.
3. Se a estação tentar novamente iniciar antes de 3.000 ms após o EOT de outra estação, depois de já ter acumulado duas infrações, negar essa terceira abertura por 7.000 ms.
4. A tentativa negada não renova nem prolonga a penalidade.
5. O estado é individual por callsign/identidade normalizada e módulo. Terceiros nunca são bloqueados por infração alheia.
6. A rodada expira após 60 segundos sem atividade de conversa no módulo; o relógio de decisão é monotônico.
7. Limite exato: gap < 3.000 ms é infração; gap >= 3.000 ms é permitido.
8. Módulo E é isento de toda penalidade automática.
9. O painel reutiliza o aviso já existente, com ⛔ e contagem regressiva, identificando estação, módulo e tempo restante.

**Interpretação operacional:** duas infrações são registradas; o bloqueio ocorre na tentativa irregular seguinte (terceira). Isso segue a sequência explicitada pelo operador.

## 2. Proteção contra loop/reconexão — 300 segundos

A regra atualmente chamada de DMR TX Pause deixa de ser exclusiva do DMR. Sua finalidade é detectar uma estação/hotspot em loop de teste, com ciclos anormais e repetidos de conexão/desconexão e streams curtos, inclusive em milissegundos.

- Aplicação aos protocolos e sessões dos módulos A, B, C e D.
- Módulo E isento.
- Penalidade de TX por 300 segundos (5 minutos) para a identidade/endpoint responsável.
- Manter a sessão/conexão; não desconectar o operador.
- Não bloquear outros operadores nem outras estações.
- Tentativas durante a penalidade não renovam o prazo.
- Histórico deve registrar identidade, módulo, protocolo, motivo, início, expiração e tempo restante calculado.
- O painel deve mostrar ⛔, contagem regressiva e o tempo decorrido/faltante até a liberação.
- A detecção deve distinguir reconexão real de retransmissões normais, múltiplos frames/streams legítimos e instabilidade transitória de rede. Limiares e janela precisam de teste sintético e ENV antes de produção.

A implementação atual baseada exclusivamente em `PROTOCOL_DMRMMDVM` não satisfaz este requisito e deve ser substituída por detecção multiprotocolo, preservando a identidade real da estação e os mecanismos nativos de segurança que não conflitem com a penalidade.

## 3. TOT 180 segundos e módulo E

TOT 180 s permanece independente das outras regras. A nova política do operador isenta o módulo E de todos os bloqueios automáticos, inclusive TOT, Anti-Ping-Pong e loop/reconexão. O TOT continua ativo em A–D.

## 4. VU — orientação progressiva, sem alterar áudio

Preservar o VU RMS de 18 segmentos e a coleta atual. Não aplicar ganho automaticamente nem alterar o áudio transmitido.

- Um ou dois LEDs amarelos: recomendação visual de reduzir aproximadamente 2 dB.
- Zona vermelha: recomendação visual de reduzir aproximadamente 5 dB.
- Esses valores são orientações relativas ao nível recebido, não calibração absoluta de dBFS nem medição de clipping.

### Abertura de TX
Durante o primeiro segundo de cada stream, se o RMS atingir o limite crítico já definido, mostrar um popup por aproximadamente 3 segundos: “Pico de áudio detectado. A IA está monitorando sua transmissão.” Deve ocorrer no máximo uma vez por stream nessa janela.

### Picos posteriores
Manter o alerta crítico já existente para novos picos RMS, com cabeçalho adicional “IA DETECTOU ÁUDIO IRREGULAR”, identificação da estação/módulo/protocolo, recomendação em dB e seta animada apontando para baixo. A animação deve ser leve, local e acessível, respeitando prefers-reduced-motion. Não adicionar polling nem reconstruir o overlay a cada amostra.

O termo “IA” na interface só pode indicar que o monitor inteligente está acompanhando telemetria. O classificador de RMS é uma regra local; não afirmar análise semântica/acústica por IA se ela não ocorrer. Áudio bruto e conteúdo de voz não podem ser enviados à API externa.

## 5. Gates e rollback

- Atualizar patch XLXD e testes unitários/sintéticos; compilar a revisão combinada com TOT180.
- Testar gap 2.999/3.000 ms, duas infrações, terceira infração, penalidade de 7 s, retry sem extensão, reset de rodada, identidade, módulos independentes e E livre.
- Testar loop/reconexão em D-Star, DMR e YSF, módulos A–D, E isento, terceiros livres, conexão mantida, histórico/countdown e liberação após 300 s.
- Testar VU: primeiro segundo/3 s, picos posteriores, amarelo -2 dB, vermelho -5 dB, múltiplos streams, fim de TX, acessibilidade e seis idiomas.
- Backup e restore testados antes de qualquer promoção. Não reiniciar XLXD com TX ativo. Rollback se houver regressão.
- CI/SW, ENV, HW e PROD devem permanecer níveis separados. Esta decisão não autoriza afirmar implementação ou produção concluída.
