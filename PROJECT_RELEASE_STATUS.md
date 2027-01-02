# PROJECT_RELEASE_STATUS — fotografia atual

Atualizado em: 2026-12-25

## Repositório
- Branch padrão: `main`. Versão declarada: **1.5.0**.
- O histórico anterior (laboratórios, evidências e componentes exclusivos do XLX026) está no branch `archive/pre-1.5.0`.
- Detalhes operacionais e de segurança do servidor XLX026 não são publicados aqui.

## Evidência da versão 1.5.0
| Nível | Situação |
|---|---|
| SW | `tests/run-all.sh` |
| ENV | instalação limpa real em Debian 12 descartável, nos 6 idiomas (`.github/workflows/clean-install.yml`) |
| PROD | o painel XLX026 usa o mesmo módulo de certificados |
| HW/RF | pendente em refletores diferentes do XLX026 |

## Pendências conhecidas
- Validação em rádio do núcleo protegido fora do XLX026.
- Pull requests antigos devem ser revistos um a um; não mesclar em bloco.

## UI-VU-START-001 — 2027-01-02
- Correção do alerta inicial: amostras VU anteriores ou no segundo de abertura não são atribuídas ao novo TX.
- SW/ENV: PHP lint e fixture 7/7 no candidato público e no arquivo PROD; PROD: API HTTP 200/JSON válido, serviços ativos, backup e restore-copy verificados. Validação visual/RF e CI do PR pendentes.

## UI-VU-COPY-001 — 2027-01-02
- Redação objetiva do alerta vermelho; testes SW do VU PASS. PROD: sintaxe JS, asset HTTP 200 com hash idêntico, backup/restore-copy e serviços ativos. Sem alteração de gatilho/timeout. CI multilíngue e visual/RF pendentes.
