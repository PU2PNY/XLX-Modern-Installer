# PROJECT_START_HERE — XLX Modern Installer / XLX026

Este é o ponto inicial obrigatório para qualquer IA, desenvolvedor ou mantenedor antes de alterar o projeto.

## Projeto
- Repositório principal: `PU2PNY/XLX-Modern-Installer`
- Repositório do dashboard standalone: `PU2PNY/XLX-Modern-Dashboard`
- Branch padrão: `main`
- Baseline Git verificado antes da sincronização de 2026-11-27: `22d4fcd5cac9159cb39dbcff3a434a9166833869`. Confirme o head atual antes de trabalhar.
- Versão declarada em `VERSION` e README: `1.4.6`
- XLX026 é a referência de produção e demonstração, mas credenciais/dados privados não pertencem ao repositório.

## Ordem obrigatória de leitura
1. `PROJECT_MASTER_SPEC.md`
2. `PROJECT_RELEASE_STATUS.md`
3. `PROJECT_TEST_MATRIX.md`
4. `CHANGELOG.md` (histórico canônico já existente; não duplicar)
5. `ARCHITECTURE.md`
6. `SECURITY.md`
7. `docs/OPERATIONS.md`
8. `docs/RECOVERY.md`
9. `docs/DECISIONS.md`
10. `docs/RESEARCH_BACKLOG.md`

## Regra de continuidade
GitHub + documentação versionada são a memória técnica persistente. A conversa é ambiente de trabalho, não fonte exclusiva de verdade.

Antes de modificar qualquer coisa:
**GitHub → documentos canônicos → branch/commit atuais → código atual → requisitos → testes → backup/rollback → mudança mínima → validação → documentação → commit/PR.**

## Baseline de produção
Em 2026-09-21 o operador informou que o servidor XLX026 e a tela ativa estavam funcionando perfeitamente. Esse relato deve ser preservado como baseline operacional, porém é marcado como **relato do operador** enquanto não houver uma inspeção técnica independente do servidor no mesmo momento.

Não substituir, refatorar ou atualizar componentes críticos apenas por existir uma versão mais nova. Toda mudança deve provar que não degrada o baseline.

## Evidência
- `DOC`: confirmado em documentação/código.
- `SW`: teste local/automatizado executado com evidência.
- `ENV`: validado em ambiente reproduzível/VPS.
- `HW`: validado em hardware real, quando aplicável.
- `PROD`: validado diretamente em produção.
- `OPERATOR`: relatado pelo operador, sem verificação independente naquele registro.

Nunca promover um nível por inferência.

## Regra de segurança
Não publicar senhas, tokens, chaves privadas, certificados privados, bancos, backups de produção, sessões, logs sensíveis ou dados pessoais. Consulte `SECURITY.md`.

## Regra de Git
- Não alterar `main` diretamente quando a mudança puder ser revisada via branch/PR.
- Não reescrever histórico.
- Não apagar requisito aprovado silenciosamente.
- Não declarar teste como PASS sem evidência.
- Mudanças de alto risco exigem rollback definido antes da execução.

## XLXD profile snapshot — 2026-12-08

- Produção observada: `xlxd.service` MainPID 455636, executável `/xlxd/xlxd`, SHA-256 `35a80151e14bf1d38dfdf1b783a4ff352c7c7340ac4ebe5b560d191cc9637cc6`.
- A árvore-fonte de referência tem o mesmo SHA-256 e não contém a regra absoluta TOT180. O selo visual “LIMIT 180s” não é prova de enforcement.
- Transcoder ativo: `xlx-softambe.service`, binário `ambed-xombe-v13-noise-gate-20261130`; normalizador DMR ativo. Não modificar esses serviços nesta correção.
- A pausa DMR está compilada no patch versionado, mas `XLX_DMR_TX_PAUSE=1` não estava presente no ambiente do XLXD na inspeção; não habilitar sem autorização específica.
- Candidata TOT180: branch `fix/tot180-g3-xombe-v13-20261208`. Testes de laboratório e promoção PROD devem ser confirmados em `PROJECT_RELEASE_STATUS.md` antes de declarar o limite ativo.

## Áudio multiprotocolo — snapshot operacional 2026-12-24 (AUD-001)

- Issue de acompanhamento: https://github.com/PU2PNY/XLX-Modern-Installer/issues/176.
- Repositório observado: main@01fdf847750361631f42cf4345eb53273a9d3f2c; VERSION=1.4.6.
- PROD: xlxd.service ativo, PID 1591068, SHA-256 a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8. O hash corresponde ao xlxd.candidate no backup privado XOMBE_V13_HANDSHAKE_FIX_20261223; a origem/commit exato do build ainda precisa ser reconciliado. Não recompilar nem substituir esse core por aproximação.
- PROD: xlx-softambe.service ativo, PID 1866326, XOMBE V13 SHA-256 5675b6c11264b9c1edc5c58097f88acce2c8935f0e956ae4a302a060e2975f48. Canário atual: AMBED_SOFT_GATE_DSTAR_TO_DMR=0 e AMBED_SOFT_GATE_DMR_TO_DSTAR=0; ganho e EQ preservados.
- PROD: xlx-dmr-normalizer.service ativo, PID 1865456; global_natural_dmr=1 (somente medição, preserva AMBE+2 original).
- Continuidade do canário: dois streams observaram XOMBE Direct expander: off; um stream concluído teve 182/182 retornados, 0 late, 0 unfilled e 0 drops. Isso não substitui escuta de rádio.
- Backups: /opt/xlx026-backups/XOMBE_EXPANDER_OFF_CANARY_20261224T183559/ e /opt/xlx026-backups/DMR_NORMALIZER_PRE_ROLLBACK_20261224T183350/.
- Validação HW de áudio DMR, YSF DN, D-STAR e crossmode permanece PENDENTE. Não declarar AUD-001 resolvido até escuta A/B real.
- Separação obrigatória: DMR↔YSF DN é adaptação AMBE+2 no XLXD e não passa pelo expansor XOMBE; crossmode D-STAR↔DMR/YSF usa XOMBE/AMBED; YSF VW é caminho separado. Não aplicar filtros globais supondo que alcancem todos os caminhos.

O snapshot XLXD de 2026-12-08 acima permanece histórico; este snapshot de 2026-12-24 prevalece apenas para o estado atual de áudio e os hashes/pids observados.

### Atualização do incidente — pós-canário 2026-12-24

- Em nove streams concluídos após o canário: 8.901 enviados, 8.885 retornados, 0 late, 0 unfilled e 16 drops.
- Os drops concentraram-se em dois streams (7 e 9); picos de buffer 24/25 e arrival_max 109/122 ms.
- A fonte de referência do jitter buffer documenta que cada overrun drop causa uma lacuna de cadência de 20 ms. O binário PROD contém a instrumentação correspondente, mas o source/build exato ainda está em reconciliação.
- Não aumentar headroom/ratio em PROD sem medir latência. Build reproduzível do perfil atual em andamento em WartyWallaby. Issue #176 acompanha.
- O canário removeu o expansor, mas não eliminou todos os drops; áudio continua sem aprovação HW.

### Candidato de correção do jitter replay — laboratório (2026-12-24)

- Foi identificado que o overrun guard atual é habilitado após o primeiro release, embora frames do replay pré-codec ainda possam estar em fila/in-flight.
- Candidato: CJitterReplayGuard conta os frames AMBE transcodáveis do pre-codec buffer e mantém a evicção de overrun desabilitada até todos esses frames serem liberados; depois, a proteção normal volta a atuar.
- Build manual isolado: SHA-256 ccdb4383c4856809ae7a7e57fc8dbe55da8c450122cc5e667aae3fa5efca8221, 1.737.576 bytes. Unit test JITTER_REPLAY_GUARD_PASS; regressão sintética TOT180 DCS/YSF/DMR PASS.
- Build limpo pelo script versionado está em execução; não instalar o candidato ainda. Nenhuma alteração do XLXD foi feita em PROD.
- O binário PROD comparado ao build canônico tem .text idêntico; a diferença funcional identificada é GAIN_YSF_TO_DMR: PROD 0 dB, main 1 dB. Preservar essa diferença ao reproduzir o perfil, sem ajustar ganho nesta correção.

### Preservação do perfil de ganho PROD — 2026-12-24

- A comparação binária mapeou a diferença de 2 bytes: GAIN_YSF_TO_DMR=0 dB em PROD; main original tinha +1 dB. GAIN_DMR_TO_YSF=-4 dB (-0,4 dB) em ambos.
- Foi adicionado experimental/xombe/xlxd-prod-gain-profile.patch e o build script agora fixa esses valores para preservar o comportamento PROD.
- O build manual anterior ccdb4383 foi compilado antes desse patch e contém +1 dB YSF→DMR; não usar para promoção.
- O job limpo job_ead0ef6fed26 iniciou antes da inclusão do perfil de ganho; seu resultado não será candidato de promoção. Após terminar, executar um novo build limpo com o script atualizado.

### Resultado do build limpo sem perfil de ganho PROD — 2026-12-24

- Job job_ead0ef6fed26 concluiu PASS: build completo, JITTER_REPLAY_GUARD_PASS e regressão sintética TOT180 DCS/YSF/DMR PASS.
- Candidato e04c55767050e506f95916b3276392cd41b2d63f81d237b762d19b0161b31991, 1.737.576 bytes.
- Esse build começou antes do patch de ganho PROD e contém o perfil main YSF→DMR +1 dB; não é promovível.
- Build limpo final com perfil PROD YSF→DMR 0 dB e DMR→YSF -4 dB está em execução: job_a6492bbdd36a.

### Risco de latência do replay guard — gate obrigatório

O pre-codec buffer pode conter até 100 frames (aproximadamente 2 s). O candidato evita descartá-los durante o replay e, portanto, pode elevar o atraso inicial em relação ao comportamento atual. O pico observado foi 25 frames (~500 ms), mas isso não limita o pior caso. Não promover sem medir atraso inicial e latência estável contra o baseline em laboratório e em rádios reais.

### Resultado final do build com perfil PROD — 2026-12-24

O build limpo com XOMBE V13, perfil de ganho PROD e jitter replay guard concluiu PASS (job_a6492bbdd36a). Candidato SHA-256 8ab1a0571e3010367cbc5725055d88263054301ff5d9b9d1e5cc808e0c6d1f5f, 1.737.576 bytes. Perfil: YSF→DMR 0 dB; DMR→YSF -4 dB. Unit test e regressão sintética TOT180 DCS/YSF/DMR PASS.

**Não instalado em PROD.** Ambiente de build não tinha AMBED, portanto não validou áudio real. O guard pode elevar o atraso inicial com replay grande (até 100 frames/~2 s); medir latência e fazer A/B HW antes de promoção.
