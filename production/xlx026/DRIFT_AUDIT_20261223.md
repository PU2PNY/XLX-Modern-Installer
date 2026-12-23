# Auditoria de divergência do XLX026 — 2026-12-23

## Escopo e evidência

Inspeção direta de produção. Este relatório registra proveniência e divergência; não declara equivalência entre template, fonte e executável.

- Instalador: branch fix/xlx026-health-reconciliation-20261223, HEAD 01fdf847750361631f42cf4345eb53273a9d3f2c.
- Dashboard standalone: HEAD 5524d945ad5f851beb52ac1dd5e9939a86f8dfee.
- XLXD source checkout: HEAD a79a3bf8d883bd35911a34648d71e6980726b4e8; worktree: ## HEAD (no branch);  M src/cgatekeeper.cpp;  M src/main.h.
- XLXD PROD: PID 667317; SHA-256 87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea.
- SoftAMBE PROD: PID 2356478; não foi reiniciado.

## Arquivos-chave do painel

| Arquivo | SHA-256 produção | SHA instalador | SHA standalone | Instalador | Standalone |
|---|---|---|---|---|---|
| index.php | 73fc08b56dc5950a5efc1bd047a22f22bb40bcebd2b8784c531e71edaaba061e | aa5a499d04c9c54569e189e03284c991f3a795c605f46b2d43acddc6e9e38566 | de2018e67b5b045bca1994557b7964d21dd2bfb9348e3e5567e02d61b453484c | DIVERGENTE | DIVERGENTE |
| assets/app.js | 72085b2b465e5737d7fb7e7bb92567e53087f433d04362840737b41aa7dec25a | 16111911d34547e4a2b87b7583a5bd053e18af990cc2921c7a934c8fb57510d2 | 5323960711328ef9cc11616f4866fe18895af7b194fabe7a63ac4d14c884a125 | DIVERGENTE | DIVERGENTE |
| assets/app.css | 552d92747bbfaa8d1c8f1908606ca6be444d59e412a46607ea685a5850a56ed8 | 45125925f25130a621f6379140735d73af096c9a1a2a260b3065e62ef6610a26 | 3412f0b1941cdbb3d8bd56d094e64571abd4dc0ac299169e0a299d0a1c399674 | DIVERGENTE | DIVERGENTE |
| assets/atividade-24h-conectados-v1.css | c561c1f8162bf77bc0a283dca71b4036f66f395cf70ac33633c43bf6bd48586d | 08ed5d5a841e34af4ff1fae8a2e4afd6d583f2f0917979f4b9501abd89feb6e0 | 9803a5c28a5dadb5475a35d510413187eb07892025695f2741735b805c9e201b | DIVERGENTE | DIVERGENTE |
| api/common.php | 0f62fca19fac7dd9012a512c61939c51bbb34ec4d0e33792d3c6d5a1eba005d5 | 2b6d0026d480612bea5b122a699417372b1c9bf08a13bc0e7fcf3dcb0053a9da | 585e06371f48f73bab8238e18d8a0d72e578379af88d859134efe3ccc5252387 | DIVERGENTE | DIVERGENTE |
| api/status.php | d1f2e063cc2fbfa55f38f6d50b186b9c6a4d664e2146b108b04da079120de102 | 888ee57f69faef7209de407232bafd1b1db023f3200956284059fabfcea5d589 | 7fdffb0efa72fc8895db3acb6a3e57b9bbe866ebd88b4c8a37eb4a9497b5d5af | DIVERGENTE | DIVERGENTE |
| api/live.php | 1c8c563b1169e60cb2e9405d0e7aed6c93c6778358f79916c95ef03c238a592b | 3f8cbc0d7013b832133424ff5b559dbca585c2cd9c5d298a6bc6f1ae09f38197 | f582a78bd0c8897494648aba34fae1d85ee9155c1f8788db7d2e326971f0982c | DIVERGENTE | DIVERGENTE |
| api/ranking-v2.php | 030867ffd9e0107a977361c250748735f36fbe6570b277017b9dddea522a7316 | 80e9aa8746d1e9439b6e6841f88180bceeb13e36337cbe58c005b1084596a5f1 | 25ab2ccc9cf541797b52a64d69a839e32acf14a50cd6d459ff7316b965e2283c | DIVERGENTE | DIVERGENTE |
| api/presence.php | 8181695d279c74129e055d90062a5216f3ab366f86c82d1e196f9d7bd959eccc | AUSENTE | AUSENTE | DIVERGENTE | AUSENTE |
| api/rx-quality.php | fe0387e9f32af43d612db6430503a5bc60da25ee39892d1c7629f0fb7663674a | AUSENTE | AUSENTE | DIVERGENTE | AUSENTE |
| ranking-v2-view.php | dc319718ee7a70342d3fca8882b4335e6770394328689ba53b775ee933d63988 | eef9f1baa1a1b5240ddae6912c37fd280ed28f2f5fda2745f1f8bcdb9a96ad94 | b8888aa8621f12b246d0182620ee68b2971d7cfc9bbdf594042e56f5a63972c9 | DIVERGENTE | DIVERGENTE |

Os arquivos listados foram copiados byte a byte para production/xlx026/runtime-snapshot/ e têm SHA-256 em runtime-snapshot/SHA256SUMS. A varredura automatizada de padrões comuns de segredo nos 11 arquivos e no coletor retornou zero correspondências. Isso não substitui revisão de código antes de qualquer publicação/deploy.

## APIs específicas de produção

- api/presence.php e api/rx-quality.php existem na produção, mas não estavam presentes nos dois templates comparados; foram incluídas no snapshot de referência.
- O snapshot inclui também o coletor ativo /usr/local/sbin/xlx026-ranking-v2.py.

## XLXD — proveniência não reconciliada

- Checkout fonte: upstream ik4nzd/XLXD-2.6.0, commit a79a3bf8d883bd35911a34648d71e6980726b4e8, HEAD detached.
- Worktree modificado em src/cgatekeeper.cpp e src/main.h; delta exato versionado em production/xlx026/xlxd-source-observed.patch.
- O delta observado altera a exceção do módulo E no loop guard, mantém o link conectado após penalidade de TX, publica expiração em /run, e ajusta timeout/autolink/frequência YSF e DMRMmdvm.
- O binário ativo tem SHA-256 diferente do hash de build de 2026-12-08 documentado anteriormente. Não foi comprovado que o patch atual reproduz o ELF de produção.
- Não compilar, substituir ou reiniciar XLXD até reconstruir a proveniência do binário, reproduzir a compilação em laboratório e passar regressões/rollback.

## Decisão de sincronização

- Snapshot exato dos arquivos ativos do painel e do coletor foi versionado para preservar o estado real de produção.
- Não substituir o webroot ativo pelos templates genéricos: todos os arquivos-chave comparados divergem.
- O snapshot é referência de código, não pacote de deploy. Mudanças futuras devem ser feitas em branch/PR e promovidas como patch cirúrgico com backup/restore.
- A divergência de versão VERSION/README 1.4.6 versus última GitHub Release v1.2.14 permanece sem resolução nesta auditoria.

## Limites

- Não foi feito build novo do XLXD nem do transcoder.
- Não houve teste RF/áudio por esta auditoria.
- Nenhum arquivo ativo do painel, XLXD ou SoftAMBE foi substituído nesta reconciliação.
