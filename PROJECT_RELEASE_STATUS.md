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

## Correção candidata — 2027-01-02
- UI-034: janela inicial do popup de áudio. SW: teste isolado de função PASS. PROD: implantação visual no painel de referência validada por HTTP e PIDs, sem validação visual por transmissão real. CI/merge pendentes; versão pública permanece 1.5.0.
