# CORE-007 — investigação da linhagem YSF VW e gates restantes

Data: 2026-12-23. Escopo: somente leitura da produção e reconstrução em CI isolada.

## Descoberta da origem histórica do patch VW

- O patch nativo de YSF VW em `experimental/ysf-vw/ysf-vw-native.patch` foi criado para `PP5PK/xlxd@e69f2dcdd9cf004d5ad199f85c27f1fa1e7e5004`.
- O blob de `src/cysfprotocol.cpp` nesse commit é `c2ed19c57c13fd4d5e7601a4a07e159642a91eb6`, igual ao índice-base declarado pelo patch. Portanto a linhagem original do patch foi identificada com precisão.
- Essa revisão é XLXD 2.5.3, não a árvore G3/TOT baseada em `ik4nzd/XLXD-2.6.0@a79a3bf8d883bd35911a34648d71e6980726b4e8`.

## Por que essa descoberta ainda não reproduz a produção atual

- O binário histórico de 2026-10-23 (`3991b040...`) contém `OnVwPacketIn`, mas seus fingerprints de YSF não coincidem com o baseline atual de 2026-12-20 (`786269c7...`). O método de recepção também tem nome/forma diferente (`Task` na linhagem 2.5.3 versus `RxTask` no baseline atual).
- Os dois arquivos de fonte preservados no servidor, `ysf-vw-source-lab-20261023.tgz` e `vw-baseline-source-20261023.tgz`, têm SHA-256 `abfc4ddb10a4c7a3f685118359d562b1eea4802858ce8ead0c6b5c0ec51087ef` e `0cb328c2d8819a03df563e4632aa271fbdcf6b5a4d6e2a7f84da208fcb69c663`. Ambos contêm o mesmo `src/cysfprotocol.cpp` (Git blob `6b91b41fdcd50cf98865e085c897a5d1b418d2aa`) e nenhum contém `OnVwPacketIn`.
- A árvore disponível `/usr/src/xlxd` está em `a79a3bf...`; seu `cysfprotocol.cpp` e `cysfprotocol.o` também não contêm `OnVwPacketIn`, embora o ELF ativo o contenha. Logo, essa árvore não é a fonte integral do binário ativo.
- Não foi encontrado snapshot que contenha a implementação YSF VW exata do baseline `786269...`. Não reconstruir por engenharia reversa do ELF; recuperar a fonte/patch de produção ou fazer uma portabilidade revisada com equivalência de comportamento e fingerprints.

## Evidência de teste

- GitHub Actions PR #171, head `8b7c5422d212dbce9ac3f381e52d9a17b6d09b13`:
  - Debian 12 runtime gate, run `51388628159`: PASS. O passo `tests/run-all.sh` e a regressão de paridade concluíram com sucesso.
  - XLX Modern Installer CI, run `51388628078`: PASS.
  - Stream identity regression, run `51388628122`: PASS.
  - XLXD source reconstruction, run `51388610928`: FAIL fechado nos fingerprints/hashes de produção; compilação e testes sintéticos anteriores ao gate passaram.
- Candidato RTT: SHA-256 `425ec0a3d6b9bfd0e2c92f0217be8a680e68ce0f69977480457ab2ebcb4098c1`; compilação e teste focado de correlação por PID, respostas fora de ordem, wrap e limpeza: SW PASS.
- Reconstrução baseline: `113cc5e9...` versus `786269c7...`, não coincide; 198/202 fingerprints iguais, quatro métodos YSF divergentes.
- Reconstrução ativa com Talker Alias: `8f68959a...` versus `87b46acb...`, não coincide; 198/203 fingerprints iguais, quatro métodos YSF e o construtor `CDmrmmdvmStreamCacheItem` divergentes.
- Testes sintéticos DMR pause/burst, TOT180, DG-ID/keepalive, Wires-X e VW transport: SW PASS. Isso não comprova RF/áudio real.

## Limites ENV/HW

- Produção verificada sem alteração: XLXD PID 667317 e softAMBE PID 2356478 ativos, ambos `NRestarts=0`; ELF ativo `87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea`.
- Não há host de staging dedicado disponível nas integrações SentinelX. WartyWallaby é outro XLXD público ativo e não foi usado nem deve ser tratado como staging.
- Não há sessão remota de rádio/hardware disponível para teste RF/áudio. Nenhum soak de rádio foi executado.
- Nenhum binário candidato foi instalado; nenhum serviço de produção foi reiniciado.

## Decisão operacional

CORE-007 permanece LAB ONLY / PROMOÇÃO BLOQUEADA. Para fechar os gates restantes é necessário: (1) fonte/patch exato do YSF VW e DMR TA do baseline atual, ou port revisada e equivalente; (2) VPS Debian 12 independente para staging; (3) acesso a dois rádios YSF VW e caminho real D-STAR/DMR/YSF para teste de áudio; (4) soak e medição antes/depois; (5) restore completo demonstrado no staging.
