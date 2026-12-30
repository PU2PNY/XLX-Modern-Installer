## 1.5.0 — 2026-12-25

### Novo / New
- Certificados opcionais, com calendário por país (Internacional, BR, PT, US, GB, ES, FR, DE, IT, AR, MX, CA, AU e JP), aniversário do refletor e datas próprias, tudo editável no Admin privado sem reinstalar. / Optional certificates with a calendar per country, reflector anniversary and custom dates, all editable in the private Admin without reinstalling.
- `--certificates`, `--cert-country` e `--standard-core` no instalador. / New installer options.
- Núcleo XLXD protegido ativado por padrão, com retorno automático ao núcleo padrão se não iniciar. / Protected XLXD core enabled by default, with automatic return to the standard core if it does not start.
- `sitemap.xml`, imagem social compatível e idioma correto nos dados estruturados. / Sitemap, compatible social image and correct language in structured data.
- Teste de instalação limpa real em Debian 12, nos seis idiomas. / Real clean-install test on Debian 12 in six languages.

### Corrigido / Fixed
- Certificados e consultas usavam sempre o fuso de São Paulo; agora usam o fuso do refletor. / Certificates always used the São Paulo timezone; they now use the reflector's own.
- Textos que continuavam em português nos outros idiomas. / Texts left in Portuguese in the other languages.
- Ecos curtos de pontes YSF não contam mais como transmissão no histórico. / Short YSF bridge echoes no longer count as transmissions.
- Reforços no servidor web. / Web server hardening.
- Guias que ainda citavam Apache. / Guides that still mentioned Apache.

### Removido / Removed
- Consulta ANATEL, interfaces de instalação alternativas, módulos antigos e laboratórios sem uso no instalador. Ficam no branch `archive/pre-1.5.0`. / ANATEL lookup, alternative installer interfaces, old modules and laboratories not used by the installer. They remain in the `archive/pre-1.5.0` branch.

## Unreleased — Antiloop de rajadas curtas de TX (2026-12-25)
- Sudoers limitado às ações de consulta e desbloqueio manual, sem conceder shell root; SID dedupe e tratamento de streams simultâneos adicionados; validação `visudo -c` PASS.
- Source/build PROD exatos recuperados; candidato antifalhas compilado e validado em LAB, com desbloqueio ADMIN e estado separado do detector legado. Ainda não promovido a produção.
- Refeito como camada independente no perfil combinado G3/NAT + XOMBE V13, preservando DMR TX Pause, TOT180 e o detector legado; testes de regressão sintéticos passam. Produção permanece bloqueada pela diferença entre baseline histórico e ELF ativo.

- Adicionado candidato LAB para identificar quatro transmissões curtas consecutivas por callsign+módulo+protocolo e aplicar supressão TX de 300 s sem desconectar a estação.
- Incluído protótipo de desbloqueio manual ADMIN na página privada <private-admin>, com sessão, CSRF, senha, confirmação e auditoria.
- SW/LAB: build, testes C++ de estado, helper e sintaxe PHP/bash/Python passaram; replay do caso PY1MBY identificou 13 janelas sobrepostas.
- **Não ativado em produção:** o binário LAB não reproduz o ELF PROD. Promoção depende da fonte/build exatos, regressões de protocolos, backup/restore e canário.

## Unreleased — Popup crítico de áudio: 7 segundos após o último pico vermelho (2026-12-10)

- Requisito UI-025, decisão DEC-2026-12-10-033 e teste TEST-069; supersede o comportamento sem timeout de UI-024.
- Cada nova amostra RMS vermelha (17–18 segmentos) reinicia os 7 segundos; timestamp repetido não renova. Sem novo pico, o aviso expira; TX encerrado remove imediatamente. Timers independentes por stream.
- SW/ENV/PROD PASS: suíte direcionada, teste do overlay customizado, 7 s deslizantes, reset por amostra distinta, deduplicação, reabertura, encerramento TX, simultaneidade; HTML e JS públicos HTTP 200. CI #950, Debian #553, Stream identity #589 e Production parity #296 PASS. Backup/rollback verificados; nenhum serviço reiniciado. HW real vermelho pendente.

## Unreleased — Popup crítico de áudio permanece até o fim do TX (2026-12-09)

- Requisito UI-024, decisão DEC-2026-12-09-031 e teste TEST-068.
- Remove a expiração automática de 7 segundos do popup **ÁUDIO PÉSSIMO**. O aviso permanece enquanto houver estação alertada transmitindo; cada entrada é removida quando o respectivo TX termina, preservando alertas simultâneos.
- SW/CI PASS (#943, #546, #291, #582); app.js customizado do XLX026 atualizado cirurgicamente e validado em produção (Node lifecycle, HTTP 200 e conteúdo publicado). Backup/rollback verificados; nenhum serviço reiniciado.

## Unreleased — VU: rótulo maior e aviso amarelo por 3 segundos (2026-12-09)

- Requisito UI-023, decisão DEC-2026-12-09-030 e teste TEST-067 versionados na PR #134.

- Aumenta somente a fonte do rótulo inline do VU para 9 px no desktop e 8 px no celular, preservando dimensões da cápsula e dos segmentos.
- Mantém o aviso RUIM por 3.000 ms após o RMS sair da faixa amarela para azul/verde; nova entrada no amarelo reinicia a retenção e o vermelho crítico continua independente.
- Os segmentos continuam acompanhando o RMS real; sem polling adicional, alteração de áudio, protocolos ou serviços. SW/CI e produção validados; desktop/mobile conferidos; backup e rollback disponíveis; nenhum serviço reiniciado.

## Unreleased — XLX026 TOT180 multiprotocolo (2026-12-08)
- Adiciona enforcement absoluto de 180 s no core XLXD compartilhado por DCS/D-STAR, YSF e DMR. Fecha somente o stream DV e mantém o cliente conectado; bloqueia frames do mesmo endpoint até EOT ou 1,6 s sem atividade.
- Preserva o perfil G3/NAT + XOMBE V13, DMR TX Pause e YSF keep-link. Build limpo e testes sintéticos SW/ENV PASS. Promovido em PROD em 2026-12-08 com backup/rollback verificados; XOMBE V13 e normalizador DMR preservados. Teste RF real do corte de 180 s e soak continuam pendentes.

## Unreleased — Pausa temporária de TX DMR

- Nova opção para pausar por cinco minutos o TX DMR após dois episódios de reconexão com streams curtos da própria estação. Histórico de 24 horas mostra ⛔ e contagem local durante a pausa.
- Ativada em PROD no XLX026 em 2026-12-06; painel/API e 13 listeners UDP foram validados após o reinício. A confirmação da pausa em rádio real permanece pendente.

## Unreleased — Ranking V2: compatibilidade com journal XLXD (2026-12-03)

- O coletor reconhece os formatos legado e atual de abertura de stream do XLXD, incluindo o token de sufixo opcional.
- Preserva o SQLite histórico, a API V3, o timer de dois minutos e a interface Ranking; não altera XLXD, protocolos, áudio ou layout.
- Acrescenta regressões para formatos antigos, atuais e registros com sufixo.

## Unreleased — sincronização do XLX026 (2026-11-27)

- Atividade de 24 h com coluna Sufixo entre Indicativo e Nome, botões +/− e proteção contra XML parcialmente reescrito pelo XLXD.
- Certificado clássico, traduções ampliadas e consulta Anatel com importação local opcional.
- Revisão XLXD fixada no instalador, receita do core de referência, perfil isolado Xombe V9 e fontes de recuperação do Live Core V2 e do Live Hub.

## Unreleased — réplica genérica: layout, rótulos editáveis e remoção de vazamentos XLX026 (2026-11-24)

- A) Novo `dashboard/assets/header-layout-v5.css` (último CSS no `index.php`): menu em 1 linha ≥1180px, grade 821–1179px, cartões de Módulos e Conectados no celular, rótulos ≥10px, rodapé com quebra, MENU 44px, `prefers-reduced-motion`. Portado da produção só com regras genéricas; seletores adaptados ao HTML do instalador (tabela de módulos com 11 colunas, `.module-reference`).
- B) `radio.module_labels` (padrão `DV A`…`DV Z`) e `radio.protocol_labels` em `site.example.php`; `config.php` expõe `label` por módulo; `protocol_key()` (canônico, usado na lógica) separado de `protocol_label()` (exibição). Regra do módulo C/DMR e filtros usam letra e chave crua. Filtro de módulo em Conectados passa a ser populado (valor = letra, texto = rótulo).
- C) Removidos vazamentos XLX026: TG DMR fixo (cabeçalho, rodapé, `config.php`, `app.js`) derivado da configuração; rodapé corrigido com o nome do refletor; link Anatel só com país BR; Suporte/Notícias(ANATEL/LABRE) fora de `safari9-test.html`; `suporte`/`noticias` fora do builder i18n; comentários residuais removidos.
- UI-018..020 / TEST-060. Sem mudança em XLXD, protocolos, áudio, systemd ou Nginx. Sem deploy em produção.

## Unreleased — painel: idiomas completos, gateway desconhecido e laço do Helix (2026-11-09)

- Páginas centrais traduzidas por frase inteira em en/es/fr/de/it (Ao vivo, Conectados, Módulos, Refletores, Ranking, MTR, diálogo RadioID, selo Helix); acaba com textos mistos como “Waiting for a próxima transmissão” e “All os países”. Builder passa a traduzir `data-label` (legendas da tabela no celular).
- Widget de clima/propagação ganha textos em espanhol, francês, alemão e italiano (antes só pt/en).
- Tabelas móveis (V39) detectadas por estrutura, não pelo título em português — o layout móvel volta a funcionar fora do pt-BR.
- Gateway “Não identificado”: `live.php` usa `mb_strtoupper` (o `strtoupper` ASCII nunca casava “NÃO”), e o JS reconhece o rótulo traduzido; o painel deixa de mostrar “UNIDENTIFIED”/“GATEWAY” como indicativo com marcador de gateway diferente.
- Locução de conectados usa o nome do refletor configurado e o idioma do painel, em vez de “XLX zero vinte e seis” fixo em pt-BR.
- Selo Helix: corrige laço do MutationObserver (reescrita incondicional do subtree observado consumia CPU durante TX), oculta o selo onde o monitor Helix não existe, pausa com a aba oculta e consulta a cada 5 min quando não instalado.
- UI-013..015, PERF-004, TEST-056/057; novo `tests/test-dashboard-core-i18n.sh` em `run-all.sh`. Sem mudança em XLXD, protocolos, áudio, systemd ou Nginx.

## Unreleased — layout responsivo para múltiplas TX no Ao Vivo (2026-11-16)

- Exibe todas as transmissões ativas em cards independentes; grid quebra em linhas com largura mínima de 560 px e uma coluna em telas móveis.
- Dimensiona fotos QRZ pelo número real de colunas, sem reduzir o operador apenas porque existem mais transmissões.
- MTR atende até cinco cards, com no máximo três consultas simultâneas e rotação justa; TX/RX e Live Core permanecem independentes.
- UI-017 / DEC-2026-11-16-023 / TEST-059. CI e fixture visual lab-host 1–5 PASS; promoção PROD registrada separadamente.

## Unreleased — mbelib upstream audit; no production codec change (2026-11-03)

- Compared szechyjs/mbelib 1.3.0 (2019, ISC + patent notice) with XLX026's already embedded mbelib/OP25-compatible codec functions.
- Verified read-only in PROD that xuvd contains relevant mbe_* symbols and does not dynamically link libmbe.so; the upstream library is not a drop-in replacement for the existing extended codec/encoder pair.
- Recorded decision MBELIB-001..003 / TEST-055, provenance and issue #95. No new dependency, binary, daemon, service, live audio processing or deployment.



## Unreleased — restore previous transcoder after SoftAMBE audio rejection (2026-11-03)

- Operator rejected actual D-STAR↔DMR audio produced by SoftAMBE. The previously agreed production rollback was executed; root-only backup hash verified, xuvd/Helix shadow restored, SoftAMBE inactive/disabled and XLXD unchanged.
- Enabled \`xlx-unified-voice.service\` to persist after future reboot (the old rollback script started it but left it disabled); no changes to its binary, DSP, Helix mode, XLXD core or web dashboard.
- PROD verification: xuvd SHA d3ea28ef..., XLXD SHA 3991b040..., same XLXD PID, an observed real 201-frame AMBE+2→D-STAR xuvd stream with no reported failures, three HTTP200 routes.
- SoftAMBE remains only as archived optional candidate. No real-radio acoustic approval is claimed for the restored backend until operator listens.

## Unreleased — Authorized SoftAMBE PROD runtime (2026-11-03)

- Installed PP5PK-pinned SoftAMBE as exclusive alternative transcoder to xuvd; no XLXD binary/core, web stack or dashboard replacement; reused 3 pairs and original gain/EQ/gate defaults, with EQ off in both directions.
- Captured 22.2MB root-only backup, verified SHA and staged restores; first systemd start failed on a too-private directory and **real rollback** restored xuvd/Helix while XLXD PID stayed fixed. Corrected directory permissions and promoted a functioning restricted service.
- PROD control keepalive, 4 logged AMBED transcoded streams with 0 observed timeouts, 3 public HTTP endpoints 200 and no XLXD restart; xuvd/Helix disabled but preserved for rollback.
- Records exact SHA256, service paths, evidence levels and restore command in experimental/softambe/PRODUCTION-20261103.md; audio hardware/soak and DMR↔YSF DN issue remain not proven.

## Unreleased — SoftAMBE optional LAB evaluation (2026-11-03)

- Audits PP5PK/XLX-SoftAMBE_Installer and its 65-file patch against the XLX026 xuvd/Helix architecture, UDP 10100, Nginx, YSF VW, turn guard and independent codec paths.
- Adds an **off-by-default, LAB-only** pinned source/patch evaluator, --plan without network and --build with non-root temporary compilation; no binary/service/audio change or redistributed third-party vocoder.
- Adds SOFT-001..005, TEST-046..048 and offline tests; flags ENV/HW/PROD and license review as pending, without claiming direct DMR↔YSF DN equalization.
- Tracks the optional study in issue #92, separate from DMR↔YSF DN audio issue #91.

## Unreleased — optional native YSF VW

- Adds an opt-in Voice FR wire path isolated to native YSF clients of the same module, preserving the source datagrams without claiming cross-codec support.
- Adds a root-owned admission key and limited, authenticated control-page integration; switching affects new PTTs without polling or service restart.
- Preserves central TOT180/turn-guard admission and rejects mixed-mode terminators; adds real-router/UDP transport and legacy protocol regression gates.
- Production promotion and RF audio validation are recorded separately; see experimental/ysf-vw/README.md.

## Unreleased — TX Turn Guard V1

- Versions the optional XLXD 2.5.3 per-module anti-ping-pong patch and advisory observer; off remains the default.
- Preserves the existing 180 s TOT, third-party admission and module independence.
- Adds a reproducible C++ gate using the patched XLXD classes and full admit/EOT sequence.
- Remote observation skips quiet/identical summaries and enforces at least 15 minutes between attempts; voice and identities are excluded.
- Production activation remains gated on protocol regression and full restore; no production service is changed.

## Unreleased — Stereo Tool LAB foundation

- Adds a **lab-only** foundation for future Stereo Tool integration without installing the proprietary product or changing XLXD/xuvd/audio production paths.
- Adds static artifact validation with SHA-256, ELF64/architecture/GLIBC checks and identity-symbol sanity checks; the validator does not dynamically load or execute the supplied library.
- Adds safe ZIP quarantine rules rejecting traversal, absolute-path escapes, symlinks and special files, plus bounded package/unpacked/file-count limits.
- Adds a hardened `xlx-stereotoold.service` reference restricted to local Unix sockets; it is documentation/reference only and is not installed or enabled.
- Adds synthetic/mock regression coverage so public CI does not require or redistribute Stereo Tool binaries, SDK files or licenses.
- Records ST-001…ST-010, TEST-030/031, security/operation/recovery rules and the process-isolation architecture in `docs/STEREOTOOL_INTEGRATION.md`.
- lab-host ENV gate passed for the mock/static foundation. Real Stereo Tool SDK/artifact, licensing authorization, runtime sandbox, PCM inventory, multi-context benchmark, delay-matched fail-open, shadow/canary and production rollback remain blocked/pending.
- Fixes a pre-existing literal `\\n` in `tests/run-all.sh` so the Helix shadow-monitor and project-governance calls remain separate executable lines; no runtime service behavior is changed.

## Unreleased — Connected station de-duplication

- Excludes synthetic DExtra self-nodes created by the reflector itself from public Connected counts when the endpoint matches the XLXD service address and no Via/Peer evidence exists; remote DExtra and other protocols remain visible.

- Prevents repeated XLXD XML `NODE` sessions from inflating the public Connected count when callsign, suffix, protocol and module identify the same station session.
- Keeps the most recently active duplicate as the public canonical row.
- Preserves the raw connection list internally for TX/endpoint correlation, avoiding changes to stream identity logic.
- Adds a dedicated regression test. No XLXD, protocol, transcoder or audio change is required.
- Production validation found and corrected one second-order duplicate caused by an old callsign resolving to the current RadioID callsign after the initial de-duplication; resolved identities are now part of canonical station matching.
- XLX026 production validation finished with 0 duplicate canonical groups while preserving distinct protocol/module connections and without restarting XLXD/xuvd.

## Unreleased — Ranking midnight rollover and annual period

- Preserves persistent ranking data across day/month boundaries instead of making the page appear empty at midnight.
- Adds an ANUAL view for the current calendar year.
- Automatically shows the rolling 7-day period when a new day has no transmissions yet, while keeping HOJE selectable.
- Detects midnight rollover while the Ranking page remains open.
- Versions and provisions the persistent ranking collector used by the dashboard, with 400-day retention and year coverage metadata.
- Adds `tests/test-ranking-rollover.sh` to prevent regression.
- Production XLX026 validation on 2026-10-01 confirmed API v3/year data and the ANUAL control without restarting XLXD; annual coverage correctly remains partial because retained journal history begins on 2026-07-29.

## Unreleased — Helix PCM Bridge V1

## 2026-09-30 — Helix PCM bridge: total deadline and reproducible ENV gate
- Reconcile the explicit operator ceiling to 1..5 ms; replace per-read timeouts with one monotonic connect/write/read deadline.
- Use non-blocking Unix connection and I/O; full backlog, trickle replies and invalid headers preserve original PCM.
- Reject unknown HXP1 response flags and retain per-stream sticky legacy fallback.
- Add adversarial deadline regression to run-all and a synthetic AMBED E2E lab runner with mid-stream Helix failure, multi-TX, DSP isolation, RSS/CPU and latency evidence.
- ENV: Rust gates PASS; installer suite failures=0; exact legacy ELF equivalence and binary restore PASS; two streams 40/40 Helix responses each.
- No production transcoder/XLXD restart, no process activation, no PU2PNY-OS integration. Production shadow still requires its remaining gates.


- Adds an experimental local PCM contract between the existing legacy codec backend and Helix Voice.
- Keeps Helix optional and legacy radio compatibility mandatory.
- Adds explicit `off`, `shadow` and `process` modes; default is `off`.
- Makes the client fail-open: connection, timeout or invalid-response failures leave the original legacy PCM untouched.
- Keeps the legacy AMBE/AMBE+2 decoder/encoder outside the Helix core.
- Adds contract regression tests and provenance documentation; production processing remains gated.
- ENV/lab-host confirms bit-identical `off`/missing-Helix/`shadow`, successful PCM mutation in `process`, safe sticky fallback per stream, multi-stream continuity, and HXP1 latency below 3.653 ms maximum in a 2,000-frame direct run.
- Keeps the bounded V1 process budget at one total 1..5 ms monotonic deadline after adversarial measurement; any process failure pins that stream to the legacy path until close.
- Production transcoder remains untouched. Historical OP25 provenance and the exact active binary were recovered from backup, including the documented one-byte FEC 3→4 patch, but a clean source rebuild still does not reproduce the active ELF byte-for-byte.
- Behavioral equivalence was then proven in ENV against the exact production xuvd binary: four deterministic codec/module paths were bit-identical in both `off` and `shadow`, and 828 real AMBE+2→D-Star frames captured passively from PROD replayed bit-identically with 0 transcoder failures while Helix observed all 828 frames.

## Unreleased — Passive Transmission Analyzer V1

- Adds a passive YSF transport analyzer for frame-counter continuity, inter-arrival/jitter, concurrent endpoint detection and reconnect/session churn.
- Uses conservative loss estimation: sequence jumps are not labeled as packet loss unless elapsed time is compatible with missing 100 ms YSF network frames.
- Keeps the analyzer outside the audio/transcoding path; it does not modify, delay, retransmit or normalize traffic.
- Writes bounded local state and anomaly-only logs with log rotation and no OpenAI dependency.
- Production deployment on XLX026 was validated without restarting XLXD; the service stayed near 10 MB, observed real YSF keepalives and automatically flagged PS7JAP with two concurrent YSF endpoints. Real YSFD voice-frame validation remains ENV-only until observed in production.

## Unreleased — Canonical governance and documentation parity

- Restores the mandatory project governance documents to the maintained branch.
- Aligns Architecture, Status, Features, beta validation guidance and README with the authoritative Nginx + PHP-FPM stack.
- Adds a regression test that blocks missing canonical documents, version drift and obsolete Apache/dry-run documentation.

## Unreleased — 24h gateway repeater info correction

- Restricts the information button in the 24-hour activity Gateway / Repeater column to rows where the gateway callsign is actually different from the operator callsign.
- Keeps the RadioID confirmation requirement: a different gateway receives the information button only after it is confirmed as a repeater.
- Adds a regression gate so same-callsign gateways cannot regain the repeater information button.

## Unreleased — Admin maintenance timeout hardening

- Gives only the private Admin route a bounded 30-second FastCGI read window for validated maintenance operations such as RadioID rebuilds.
- Keeps the public dashboard and API FastCGI budget at 15 seconds, avoiding a global timeout increase.
- Adds a regression gate so future Nginx changes cannot silently remove the Admin-specific timeout or widen the public timeout.

## v1.4.3 — Usability and runtime hardening

- Replaces the long scrolling form with one large question at a time so a required answer cannot be skipped silently.
- Keeps a visible Back action on every question and makes the private Admin URL slug explicitly editable.
- Uses black text on the bright blue/red/yellow action buttons, a white focused input with black text, wider fields and thicker progress bars for low-vision readability.
- Adds a Show/Hide password control and keeps the password requirements visible before submission.
- Validates the generated XLX comment length before installation so the answer stream cannot shift at the upstream 100-character limit.
- Validates automatic YSF UDP port 42000 before installation so the upstream conditional port prompt cannot shift unattended answers.
- Checks for an existing tmux installer session before fresh-install markers, preserving SSH-disconnect recovery after `/xlxd` has been created.
- Starts tmux attached in isolated 256-color mode and records unexpected UI exits instead of silently dropping to `[exited]`.
- Makes the 91% state explicit: if final validation fails, the UI shows the real captured error and a secure log path instead of looking frozen.

## v1.4.2 — Beginner-first resilient installer

- Makes `bash start.sh` the recommended one-command installation path for beginners.
- Removes the second-terminal, SSH-tunnel and browser requirement from the normal path; the web installer remains optional for advanced use.
- Reduces the visible wizard to four stages and asks only for essential identity/location/YSF data plus the private Admin password.
- Applies reviewed technical defaults automatically: HTTPS, Echo E, modules A–E, YSF UDP 42000, 433125000 Hz and auto-link C.
- Generates the Admin username/private path automatically and keeps the password hidden from review/log output.
- Uses a high-contrast dark interface with thicker progress bars and Enter-to-next behavior.
- Keeps the valid `12345` example on the YSF reflector ID while preserving the XLX ID contract at exactly three alphanumeric characters.
- Runs the visual installer inside an automatically managed `tmux` session so an SSH disconnect can be recovered by running `bash start.sh` again.
- Adds a dedicated beginner-installer regression gate and keeps `install.sh` as the authoritative installation engine.

## v1.4.0 — Graphical web installer

- Adds the browser-based XLX Modern Installer as the recommended high-contrast installation interface.
- Uses the same reviewed `install.sh` engine and answer sequence; the graphical layer does not fork XLXD installation logic.
- Starts with an explicit Portuguese/English language choice and guides the operator through eight short steps.
- Adds large readable controls, strong contrast, thick progress bars, keyboard focus indicators, beginner instructions and reduced-motion support.
- Pressing Enter moves through text answer fields, and the final review hides the Admin password.
- Keeps the XLX reflector ID contract at exactly three alphanumeric characters while using `12345` as the valid example for the YSF reflector ID.
- Runs the web interface only on `127.0.0.1` and requires an SSH tunnel plus a temporary random token; it is not exposed directly to the Internet.
- Refuses to overwrite an active XLXD installation and stops on old XLXD remnants so cleanup can be reviewed before destructive action.
- Keeps the Textual and classic terminal installers available as fallback paths.
- Adds a dedicated Web installer regression gate for Python, JavaScript, API authentication, answer ordering and accessibility markers.

## v1.3.1 — Beginner guided installer

- Reworks the Textual interface into a simple step-by-step wizard without the confusing sidebar.
- Adds a dedicated first screen for installer language selection (Português/English).
- Reduces each page to the information needed at that stage and auto-generates public text fields.
- Adds clear examples and recommended defaults directly below fields.
- Pressing Enter in text responses moves focus to the next answer; after the last answer it focuses Continue.
- Uses high-contrast Back, Continue and Cancel controls.
- Keeps technical command output hidden during normal installation while a large progress bar and human-readable stage are shown.
- On validation errors, the affected field receives focus and a clear message is displayed.
- Installer language and dashboard language remain independent.

## v1.2.12 — 2026-09-09

## v1.2.13 — Identity and installer examples

- identifies the distribution and modern dashboard as XLX Modern Installer / PU2PNY;
- preserves explicit attribution to XLXD upstream authors LX3JL/LX1IQ and to Daniel K. — PP5PK as installer technical base;
- uses XLX026 (`xlx026.net`) as the official production example in the installation questionnaire;
- replaces legacy example identifiers `BRA`/`xlxbra.net` with `026`/`xlx026.net`;
- no runtime protocol, reflector-core, dashboard data-path or security behavior was changed.

### Fresh-install runtime parity

- Synchronizes the generic installer with the current dashboard/runtime behavior validated after the v1.2.11 fresh-VPS failures.
- Fixes the weather fallback that could print a literal `${tr(...)}` expression to visitors instead of a translated message.
- Adds per-install asset cache busting so reinstalling the same domain on a formatted VPS cannot reuse JavaScript/CSS cached from an older installation.
- Prevents the obsolete standalone **Bip** menu proxy from being exposed while preserving the panel audio/accessibility functions.
- Adds a final-render parity gate that exercises `status.php` and `live.php` through Apache and requires readable XLXD XML, log and callsign database sources before installation may continue.
- Verifies the current public routes for Live, Connected, Modules, APRS/D-PRS, Certificates and reflector list during fresh installation.
- Normalizes historical exported `PUBLIC_URL` artifacts before the Health monitor is installed, preventing internal Stream/YSF Health probes from calling a literal invalid URL.
- Extends regression coverage to syntax-check every generated JavaScript file in all six dashboard languages.
- Retains the v1.2.11 Certbot behavior: ACME/rate-limit failures remain non-destructive, HTTP remains available, and HTTPS retry is scheduled automatically when Let's Encrypt supplies a retry time.
- Release gating includes the full repository CI, public-release audit, production-parity regression, stream-identity regression and the Debian 12 runtime gate with Health one-shot snapshot validation.

## v1.2.11 — 2026-09-09

- Fixes a fresh-install regression introduced in v1.2.10 where `LE_LOG` referenced itself before initialization under `set -u`, aborting the dashboard install before Certbot ran.
- Initializes the Let's Encrypt log path safely in both the dashboard installer and the generated HTTPS retry helper.
- Adds a regression test preventing the unbound-variable pattern from returning while preserving automatic Certbot retry after Let's Encrypt rate limits.

## v1.2.10 — 2026-09-09

- Added explicit handling of Let's Encrypt rate limits without replacing Certbot.
- Parse the ACME `retry after` timestamp and schedule a one-shot systemd retry using `xlx-modern-https-retry`.
- Final output now shows the URL that is actually available immediately (HTTP or HTTPS).
- Added end-to-end readiness checks for Live, Connected, Modules, APRS/D-PRS, Certificates, APIs, APRS service, Health service, private Admin, Apache, XLXD and Echo before reporting installation complete.
- Added regression coverage for rate-limit parsing and final readiness invariants.

# Changelog

## v1.2.9 — 2026-09-09

- Fixed a fresh-install blocker where the dashboard i18n builder translated the protected native route sentinel for `certificado`, causing the installed `index.php` to lose the Certificate route and stop at `Native Certificate route is missing`.
- Route-protection sentinels are now language-neutral numeric identifiers and the build fails immediately if any protected route sentinel remains unresolved.
- Added a six-language regression build that requires `certificado`, `digital-lab`, their native views, and the QR library to survive translation unchanged.
- No XLXD production restart is required by this release.

## v1.2.8 — 2026-09-09

### Fresh-install hardening after Debian 12 VPS audit

- Fixed the Admin install chain so functional validation no longer depends on translated UI labels. Stable DOM/action markers now validate Access, RadioID and Interlink capabilities.
- Added explicit unexpected-error diagnostics (file, line, return code and failing command) to the top-level installer and critical Admin/dashboard/APRS/certificate stages, preventing silent returns to the shell.
- Migrated package automation from `apt` to `apt-get` and declared required Debian 12 utilities such as `sudo`, `procps`, `iproute2`, `util-linux`, `openssl`, `rsync` and `python3`. Mandatory `full-upgrade` remains disabled.
- Kept HTTPS/Certbot non-fatal for recoverable ACME failures; the real ACME diagnostic and retry helper remain available while the public dashboard can continue over HTTP.
- Made APRS/D-PRS a native, mandatory dashboard capability: its UI/API ships under `dashboard/`, while only the background service and SQLite state are provisioned outside the webroot. Removed the active `vendor/xlx-aprs-dprs` architecture.
- Kept APRS account behavior aligned with the production reference: cryptographically generated passwords, hash-only storage, day/month birthday verification for authorized password recovery, auth-version rotation and remembered-token revocation. Raw birthday values are no longer written in SELF_REGISTER audit details.
- Made Certificates fully native to this repository and dashboard. Removed the active external `XLX-Certificate-Generator` install path.
- Added versioned certificate signing payloads and a shared HMAC signature library. Automated tests now prove a valid token succeeds while a one-character-tampered token and a changed record fail.
- Certificate QR verification uses the native route `/?page=certificado&validar=...&token=...` on the installed reflector.
- Completed native APRS/Certificate UI catalogs for English, Spanish, French, German and Italian and added regression checks against untranslated/mangled native strings.
- Preserved v1.2.6/v1.2.7 live-stream identity, QRZ/TX and frontend stability fixes while rebasing this release on the current public `main`.
- Updated README/README.en/README.pt-BR to document the actual server, dashboard, Admin, APRS/D-PRS, certificate, CallingHome, observability, HTTPS and security behavior.
- Added release-hardening regression coverage for Admin markers, Debian dependencies, APRS recovery semantics, native architecture and explicit `INSTALLATION COMPLETE` terminal state.

## v1.2.7 — 2026-09-08

### Painel sincronizado e estabilidade do TX

- Corrige a alternância entre foto do QRZ e GIF causada por leituras rápidas transitórias do estado de TX.
- Evita falso bip de encerramento ao exigir 900 ms de estabilidade antes de remover uma transmissão confirmada.
- Reutiliza imediatamente a foto pública do QRZ já carregada, sem retornar ao GIF entre atualizações.
- Inclui os ajustes móveis mais recentes do XLX026, correção do botão de acessibilidade e fallback para navegadores antigos.
- Mantém o painel global e configurável, sem dados privados ou identidade fixa do XLX026.
- As páginas Suporte e Simulado ANATEL permanecem excluídas da distribuição pública.

## v1.2.6 — 2026-09-08

### Fixed
- Made live transmission keys unique across legitimate DMR/YSF Stream ID reuse by including the stream start time.
- Prevented the dashboard translator from changing callable JavaScript identifiers in Spanish and French builds.
- Prevented the live callsign MutationObserver from rewriting identical text and retriggering itself.
- Connected the persistent callsign directory to status connections, active transmissions and history.
- Aligned access-list backups and Interlink audit events with the validated Admin contract.
- Added the `noimageindex` crawler directive without restoring the removed Quick Guide.
- Added regression checks for callable identifiers and identical live callsign rewrites.

## v1.2.5 — 2026-09-08

### Fixed
- Unified all installation data questions into the main reflector questionnaire: city/region, YSF reflector ID, Admin username, private Admin URL and Admin password now appear before the single settings review.
- Removed the separate `INSTALL` confirmation; pressing ENTER on the reviewed settings is the only normal installation confirmation before execution continues.
- Fixed bundled APRS/D-PRS integrity validation by regenerating `SOURCE-MANIFEST.sha256` after the bundled README/install changes.
- Added a regression guard that verifies every bundled APRS/D-PRS file against its manifest.
- Restored the production visual separation between **Modules** and **Connected**: standalone menu items and independent page layouts.
- **Modules** now follows production order: access-identification table first, then module cards.
- **Connected** now follows production layout: filters plus station table, without the merged summary-card block.
- Restored the production 1240 px dashboard content width.
- Removed hard-coded reference-server identifiers from the public Modules JavaScript; REF/XRF/DCS/YSF labels now derive from installation data.

## v1.2.4 — 2026-09-07

### Fixed
- Replaced the fragile Certificate route hook with a semantic, idempotent integration compatible with the current dashboard page structure and module ordering.
- Added a regression test that applies the Certificate hook twice to the current dashboard and validates route, navigation and view integration.
- Dashboard footer version is now rendered from the installer VERSION instead of a stale hard-coded v1.2.0 label.
- Corrected the Admin installation report: no terminal route is provided (`terminal_route_admin=no`), and the reported Admin baseline is 1.5.1.
- Propagated the selected installer language into runtime-data, callsign-directory, Admin and Certificate modules and translated their active PT/EN operational messages.

## v1.2.3 — 2026-09-07

### Fixed
- Removed the mandatory `apt full-upgrade` from clean-server installation; only the package index and required dependencies are handled by the installer.
- HTTPS certificate issuance is now non-destructive: a Certbot/ACME failure no longer aborts or discards an otherwise valid reflector installation.
- Added explicit handling for the Debian 12 Certbot 2.1.x / Python 3.11 `AttributeError: can't set attribute` reporting bug.
- Added `xlx-modern-https-retry DOMAIN EMAIL` for controlled HTTPS recovery without reinstalling the reflector.
- CallingHome uses HTTPS only after a valid certificate actually exists; otherwise it remains on HTTP until TLS is ready.
- Final validation now tests the protocol actually available and reports HTTPS as pending instead of failing the whole installation.
- HTTPS diagnostics no longer falsely claim DNS/port failure without evidence; relevant ACME diagnostics are surfaced when available.
- Added regression tests preventing mandatory full OS upgrades and fatal HTTPS behavior from returning.

## v1.2.2 — 2026-09-07

### Fixed
- Fixed fresh-install rollback after a successful Admin 8/8 installation.
- Private Admin route validation now checks stable functional markers instead of translated UI labels.
- Admin wrapper now reports the exact failed invariant instead of a generic rollback message.
- Public release audit now recognizes only two exact historical ZIP blobs that were manually reviewed and contain no credentials or secret files; any different archive still triggers review.

## 1.2.1 — 2026-09-07

- Fixed fresh-install Admin rollback at step 6/8 caused by a crawler-protection validation mismatch.
- Added real known-crawler denial to the private Admin while keeping X-Robots-Tag and meta noindex protections.
- Step 6 now reports each credential/security validation separately instead of ending with an opaque rc=1.
- Added regression coverage for PT-BR and English Admin crawler/security markers.

## v1.2.0 — 2026-09-07 — Production parity release

### Dashboard
- Synchronized the public installer with the current validated production behavior.
- Restored **Modules** as an independent page from **Connected**.
- Added NATO phonetic module names from **Alfa** through **Zulu**.
- Standardized **Gateway / Repeater** terminology.
- Added public QRZ operator photos in live TX with local caching and fallback animation.
- Added 🛰️ live-position links to APRS/D-PRS when a recent real position exists.
- Added Digital Lab APRS/D-PRS/GPS assets and APIs.
- Added repeater enrichment and module capability presentation.
- Kept the visible activity history at 24 hours.
- Applied the live endpoint/polling optimizations used in production.

### Installer
- Installer UI remains selectable at startup: Portuguese (Brazil) or English.
- Dashboard language remains selectable from six complete catalogs.
- APRS/D-PRS is now bundled in this repository and installed by default.
- Admin username, password and private URL slug are collected before installation begins.
- Admin minimum password length changed to 8 characters.
- Inputs that are logically case-insensitive accept upper- or lowercase.
- The private Admin page is installed without a public menu link.

### Administration and operations
- Added public operational observability for XLXD, DMR data/metadata, YSF data, APRS/D-PRS, history and regression self-tests.
- Health is local-only in the public package: no Telegram integration and no private CrossMode/Unified Voice implementation is shipped.
- Timezone and module count are inherited from each reflector installation instead of using reference-server defaults.
- Updated Admin baseline to the current production feature set.
- Whitelist, blacklist and per-reflector XLX Interlink management retained.
- RadioID management, integrity checks, Health status and protected restart retained.
- CallingHome remains part of installation/post-install validation.

### Public-release policy
- No production passwords, tokens, private IP data or private Admin route are published.
- Support, ANATEL simulator and News are excluded from the standard public dashboard.

### Helix ENV follow-up: processing reliability remains partial
The full lab wrapper retained all 80 multi-TX output frames, but both streams entered sticky legacy fallback after 4 and 5 Helix responses. Earlier runs completed 40/40 Helix replies per stream. Both results are retained; do not promote processing reliability or widen the 5 ms budget based on the best run alone. Shadow/process production gates remain pending.

Three additional controlled multi-TX repeats retained 40/40 frames per stream with zero codec failures, while Helix replies before sticky fallback varied to 35/34, 2/28 and 18/14. This strengthens the classification: fail-open continuity PASS, `process` repeatability under contention PARCIAL. PR #65 was merged only as default-off experimental code; production activation remains blocked.

## 2026-10-01 — Helix shadow production observation
- Enables the previously validated Helix bridge on XLX026 in `shadow` only after exact legacy hash verification and a complete ENV service/config rollback test.
- Keeps XLXD untouched and the transmitted audio on the legacy path; `process` remains blocked.
- Adds a dedicated low-frequency local telemetry monitor plus sparse OpenAI analysis of technical metrics only; no radio audio, voice content or callsigns are sent.
- Adds `/api/helix-status.php` and a compact `HELIX • MONITORANDO` Live-box indicator.
- Initial PROD streams observed 18/18, 108/108 and 72/72 Helix shadow frames with zero fallback and zero codec failures; 24 h soak remains pending.

## Unreleased — bounded AI supervision and connectivity recovery

- Distinguish OpenAI connectivity from completed technical analysis; retry transient connectivity errors once, preserve honest failure state, respect rate-limit backoff and cache healthy probes.
- Add opt-in minute-level technical supervision with hourly healthy summaries, absolute 15-minute remote minimum and no station identity/audio/logs.
- Add deterministic START-only recovery for three failed auxiliary daemons with two-sample confirmation, 30-minute cooldown and three daily attempts; model output is never executed.
- Include bounded state/audit, dashboard integration patch, hardening, regression tests and independent rollback. No radio/transcoder restart or protocol/audio change.

## Unreleased — animated AI reading figure

- Replace the decorative segmented bar with an inline SVG AI/document reader and visible scanning beam.
- Remove a static !important transform that overrode animation keyframes. Animate only monitoring/analyzing states; respect reduced motion and preserve status text/accessibility.
- Keep animation in CSS with no extra requests, JavaScript timers, dependencies or radio-path changes. Provide an exact-contract integration patch and asset rollback.

## Unreleased — Xombe experimental (2026-11-26)
- Adiciona patches do adaptador AMBED e ganho v3, receita de build isolado, evidência e rollback. Sem modificar core, painel ou instalação padrão. TEST-061 / Issue #115; RF v3 pendente.

## 2026-11-26 — Xombe V4
V4 aprovado pelo operador e ativo no XLX026. Ganho por stream apenas D-STAR→DMR/YSF; default da biblioteca zero; sentido inverso inalterado. V3 foi retirado por falha direcional/testes. CTest 88/88, ENV UDP 100 frames, PROD ping PASS. HW auditivo pós-V4 pendente. Receita em `experimental/xombe/`.

## 2026-12-08 — Classificação do VU e alerta de áudio no box TX

- Exibe a classificação ao lado do VU de 18 segmentos: MUITO BAIXO, BOM, ÓTIMO, RUIM e PÉSSIMO.
- Ao acender vermelho (17–18 segmentos RMS), mostra aviso central com indicativo/módulo/protocolo e orientação para baixar o áudio; fecha em até 7 segundos ou imediatamente no fim do TX.
- Reaproveita `audio_vu` e a atualização ao vivo existente; sem polling adicional, processamento de áudio ou alteração de serviços/protocolos.
- Textos e alertas localizados nos seis idiomas suportados: pt-BR, en, es, fr, de e it.



## 2026-12-16 — UI-026: ícones no menu do XLX026
- Adiciona ícones SVG inline, discretos e temáticos aos dez links existentes do menu de produção.
- Mantém rótulos, rotas, ordem, estado ativo e menus fixo/mobile. Os traços herdam `currentColor` no claro e no escuro.
- Patch limitado ao renderizador de navegação e CSS visual inline; sem mudanças em TX/RX, VU, fotos, histórico, áudio, polling, APIs, XLXD, protocolos ou serviços.
- Produção validada por PHP lint, contrato HTML 10/10 e HTTP 200 nas dez rotas. Captura visual independente ainda pendente.

## 2026-12-18 — LIVE-028 / UI-031: gateway, clima local e distância segura
- Corrige a associação de STATION não-D-STAR pelo operador, módulo, protocolo e horário; gateway permanece derivado de Via node e associações ambíguas são rejeitadas.
- Exibe LINK amarelo para acesso externo; detalhes de repetidora (cidade/UF, frequência, offset, rede e color code) somente quando RadioID confirma o gateway exato.
- Move o widget existente de clima/propagação para o cartão standby. Distância condicional usa posição APRS/D-PRS recente e localização do visitante; nunca usa IP do transmissor.
- Testes TEST-072/073 adicionados; PR #145 integrada à main após GitHub Actions 4/4 PASS.

## 2026-12-18 — LIVE-028/UI-031: overlay XLX026 implantado
- Corrigida associação não-D-STAR por operador, protocolo, módulo, horário e Via node; caso real PY1RCM → PY4RWC B confirmado pelo endpoint de histórico em produção.
- LINK amarelo somente quando o operador está online via gateway externo; offline permanece Offline. RadioID só classifica repetidora após confirmação exata.
- Widget de clima/propagação movido para o cartão standby; distância condicional baseada em APRS/D-PRS recente e localização do visitante, sem geolocalizar IP do transmissor.
- Backup root-only, restore-test, PHP/Node lint, testes sintéticos e HTTP 200 passaram. Nenhum serviço de rádio reiniciado.
- GitHub Actions 4/4 PASS e PR #145 integrada à main (`e897761231350716bc025ac2f45038c4f28c04f8`). Visual browser e RF real permanecem pendentes.
## Unreleased — UI-032: clima local compacto no RX e busca por cidade/CEP (2026-12-18)

- Substitui os três painéis de clima/propagação por um único bloco compacto de clima local dentro do cartão RX/standby.
- Busca por cidade ou CEP fica recolhida até o operador clicar em “Alterar local”; resultados do Open-Meteo Geocoding exigem seleção explícita.
- Mantém localização aproximada por IP e localização precisa por navegador sob permissão. Coordenadas de cidade/CEP não são usadas para distância APRS.
- Geocodificação com cache de 24 h; forecast com cache de 10 min; crédito Open-Meteo e GeoNames visível.
- Remove chamadas NOAA/SWPC não utilizadas do endpoint de clima.
- PR #148 merged; CI 4/4 PASS; implantação XLX026 validada em 2026-12-18, sem reiniciar serviços de rádio. Registro e hashes em production/xlx026/ui032-rx-weather-only-v1.md.

## 2026-12-22 — Ranking: conexões e desconexões das estações

- Adiciona cartão com o total de sessões aceitas pelo XLXD ontem.
- Adiciona cartão de estações únicas conectadas/desconectadas com filtros Hoje, Ontem, 7 dias, Este mês e Anual; sessões repetidas são informadas separadamente.
- O coletor usa eventos 'New client' e 'Client ... removed', persiste contagens idempotentes no SQLite e informa quando a cobertura histórica é parcial.
- Desconexões incluem encerramentos normais e timeout/keepalive. IPs não são armazenados.
- PR #167 merged; CI 8/8 PASS. Publicado em PROD com backup/restore-to-temp PASS; XLXD, Nginx e PHP-FPM não foram reiniciados.

### Limite de recuperação histórica

- O bootstrap automático do contador de conexões lê somente os últimos sete dias do journal. Mês e ano mostram cobertura parcial anterior à data inicial; não é feita varredura integral do journal no timer.


## 2026-12-25 — Reconciliação documental do runtime de áudio

- Registrado inventário PROD: XOMBE V13 é o backend ativo; xuvd/Helix bridge está inativo e os units Helix shadow/process não existem.
- Documentado conflito de endpoint UDP 10100 entre XOMBE e xuvd.
- Registrado gate FTO UNCERTAIN do AdaptiveGain e ausência de teste HW/áudio real.
- Criado backup preventivo privado e verificado por extração isolada; nenhum runtime/áudio foi alterado.


- Complemento 2026-12-25: documentada a distinção entre o CAGC legado AMBED (PCM/CVocodecChannel) e XOMBE Direct (frame adaptation sem passagem pelo CSignalProcessor), sem alteração de produção.


## 2026-12-25 — Anti-loop de transmissões repetidas (LOOP-001..LOOP-013)

- Ativa proteção genérica para quatro TX consecutivas de até 10 s, gaps EOT→próxima abertura de até 2 s e sequência até 45 s; suprime novas TX por 300 s sem desconectar a estação.
- Abrange protocolos de estações nos módulos A–D; módulo E e peers PROTOCOL_XLX interlink são isentos.
- Deduplica SID, ignora cabeçalhos duplicados, late-entry órfão e streams simultâneos para evitar falso positivo.
- Adiciona consulta e desbloqueio individual ADMIN em <private-admin> com sessão, CSRF, senha, confirmação e auditoria; sudoers limitado às duas ações.
- PR #179 merged; candidato PROD 630e1ef3… implantado, XOMBE V13 preservado. Build, C++/helper, TOT180, DMR TX Pause e CI PASS. Primeiro evento RF real ainda pendente.


## Unreleased — CORE-006 / XLXD 2.7.2 late-entry lifecycle (2026-12-30)

- Rejeita fallback com SID já aberto ou transmissor já master e impede nova promoção de uma entrada consumida. Limpa o pendente associado antes da reutilização do stream.
- Mantém a entrada tardia legítima de outro cliente/SID. Não modifica codec, parâmetros de áudio, TOT, limiares do bloqueio PTT ou exceção de penalidade do módulo E.
- ENV: regressão direta do defeito original e variantes por protocolo PASS. PROD: backup/restore, restart, hash do binário ativo, 14 portas fixas, serviços, reconexões e HTTP 200 verificados. Gate inicial de portas efêmeras causou rollback e foi corrigido; validação de voz real e soak pendentes. Ref. #183.


## Unreleased — CORE-007 / DCS duplicate endpoint feedback (2026-12-30)

- Agrupa destinos DCS por callsign completo e endereço dentro do módulo; guarda aliases UDP e elimina realimentação do master/owner, sem afetar outras identidades no mesmo NAT. Cache invalidado em cabeçalho novo, sem consulta por frame.
- ENV: teste de rede isolada baseline vs candidato demonstrou 160→0 pacotes retornando ao alias e duas→uma cópia de voz ao gateway duplicado; outro gateway recebeu áudio. PROD: contenção de emergência, backup/restore, deploy, hash/portas fixas, serviços e HTTP 200 verificados; áudio real e soak pendentes.


## Unreleased — OPS-008 / supervisão DCS temporária (2026-12-30)

- Adiciona supervisor de 24 horas para realimentação com SID remapeado, correlação causal de fingerprints AMBE em memória e confirmação de gateway duplicado; supressão de cinco minutos por IP/porta/SID de voz, sem reiniciar XLXD ou desconectar estações.
- Registra eventos locais limitados, estado e contadores; remove somente a tabela dedicada ao final. SW autoteste PASS; PROD primeira ação automática observada. Soak de 24 h e investigação definitiva pendentes; unidade transitória não sobrevive reboot.
