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


### 2026-12-31 — XLX026 TX policy (custom XLXD 2.7.2)
- Base main `cdcbb1997e654b377927bd4f26808a2530772505`; active custom binary before deployment `44baff677dfc8590d3cb117ac242e06ca14d2ae54d07d5f307cffdd8630e2bc6`; deployed candidate `4dedb8740145dc05729e87ac6104a9b0205a3d844a58556c1729f2be1efc09d4`.
- ENV: isolated test results in PROJECT_TEST_MATRIX. Backup binary, service and config retained privately on host; byte/mode restore check passed. Rollback uses prior executable and service restart. No config changed.
- PROD: deployed 16:35 BRT, XLXD active, new binary hash verified on running process, previously bound ingress ports verified, zero automatic restarts at postcheck; SoftAMBE PID unchanged; real DMR login and stream open/close in journal observed. Live hub/core active. This is operational health, not real RF or production enforcement verification; monitor the next actual incident. NXDN ingress, 180 s full duration and HW pending. No release tag created.
