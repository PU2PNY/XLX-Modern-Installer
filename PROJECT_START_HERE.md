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


## Trabalho ativo — CORE-007 RTT AMBEd (2026-12-23)

- PR de laboratório: https://github.com/PU2PNY/XLX-Modern-Installer/pull/171, ainda draft, não mergeado.
- O patch RTT por PID compila e passa no teste focado de respostas fora de ordem, wrap de PID e limpeza.
- O candidato final de laboratório é 425ec0a3d6b9bfd0e2c92f0217be8a680e68ce0f69977480457ab2ebcb4098c1.
- NÃO PROMOVER: a reconstrução não reproduz os hashes de produção. Permanecem quatro funções YSF VW divergentes e uma função de Talker Alias DMR divergente.
- Produção permanece no hash 87b46acb...; XLXD e softAMBE não foram reiniciados.
- Não há staging independente confirmado. WartyWallaby também é um host XLXD ativo; não o tratar como laboratório.
- Consulte PROJECT_RELEASE_STATUS.md, PROJECT_TEST_MATRIX.md e experimental/xlxd-jitter-rtt-per-pid/reconstruction/VALIDATION-STATUS.md antes de retomar.


## CORE-007 — continuação em 2026-12-23 (estado mais recente)

- PR #171 continua draft e aberto na branch fix/xlxd-jitter-rtt-per-pid-20261223; não fazer merge.
- A origem histórica do patch VW foi identificada em PP5PK/xlxd@e69f2dc, mas essa revisão 2.5.3 e o binário de outubro não reproduzem o baseline de produção de dezembro.
- A fonte exata que gerou as quatro funções YSF VW do baseline 786269... e a função do construtor DMR TA ainda não foi recuperada.
- CI Debian 12 runtime gate 51388628159 PASS, incluindo tests/run-all.sh; Installer CI 51388628078 PASS; Stream identity regression 51388628122 PASS.
- Reconstrução de produção 51388610928 FAIL fechado por divergência dos hashes. Candidato RTT 425ec0a3... e teste focado PASS.
- Produção: XLXD PID 667317 e softAMBE PID 2356478 ativos, NRestarts=0, hash XLXD 87b46acb...; nenhuma alteração/reinicialização.
- Sem staging independente e sem sessão de hardware/radio. WartyWallaby é XLXD público ativo, não staging.
- Status: LAB ONLY / PROMOÇÃO BLOQUEADA. Ver docs/evidence/core-007-source-lineage-20261223.md e experimental/xlxd-jitter-rtt-per-pid/reconstruction/VALIDATION-STATUS.md.
