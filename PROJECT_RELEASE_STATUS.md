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

### Candidato pós-1.5.0 — ADMIN-004 (2027-01-02)
Admin de listas sem dupla senha; sessão, CSRF e confirmação preservados. PROD específico: interface e helper publicados com rollback, PID estável e proteção contra POST sem sessão testada; recarga de blacklist observada no journal. Genérico: revisão/CI e teste de runtime pendentes. Sem nova release ou alteração de core; latência de até 30 s observada no código, não garantia de aplicação instantânea.
