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

- CORE-006: overlay experimental implementado e validado parcialmente em SW/ENV de laboratório isolado. Normalização YSF VD2/DMR AMBE+2 e corte por injeção de falha passaram. Restore do executável anterior e regressão isolada de tráfego D-STAR/M17/P25 com saída NXDN aprovados. **Piloto PROD restrito autorizado e ativado em 2027-01-01.** Inicialização, ambiente de habilitação, dependências e portas fixas verificadas; primeiro ciclo TX abriu e fechou sem erro crítico observado na verificação inicial. Rollback para o executável anterior disponível, com restore ENV previamente comprovado. Validação funcional de áudio crítico em RF/PROD, desempenho sob carga, outras modalidades e regressão integral pendentes; não incluído no instalador padrão.
