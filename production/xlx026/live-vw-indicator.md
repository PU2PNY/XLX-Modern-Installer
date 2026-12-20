# UI-033 — indicação YSF VW no TX ao vivo

Base main: fbb528085750decff8656ac5670b84e98f811425, VERSION 1.4.6. Overlay específico XLX026; não substitui o app.js customizado nem promove o core genérico.

O coletor passivo existente recebe YSFD. O binário local ysf_decode já usado pelo monitor GPS valida FICH; novo cliente persistente, somente tráfego YSF, deadline 25 ms, backoff 30 s, sem guardar datagramas. Cabeçalho válido DT=3 e frame de voz FI=1 DT=3 do mesmo fluxo -> VW; DN/dado inválido/terminador removem. Sem cabeçalho observado não indicar. O RX quality existente correlaciona início, operador, IP e unicidade, e o modo exige IP conhecido e início do cabeçalho a até 1,5 s do início do TX. O painel só exibe C4FM/YSF · VW quando recebe a evidência. A assinatura visual inclui o campo de modo; sem consultas adicionais do navegador.

Preparar em staging com prepare-live-vw-indicator.py. Validar Python, PHP, Node, cargo test, build Rust release em checkout isolado. Guardar backup root-only dos quatro fontes e binário ativo, verificar cópia por SHA-256 e restore-to-temp; instalar apenas os artefatos preparados preservando proprietário/modo. Reiniciar somente xlx-rx-quality e xlx026-live-core-v2 em janela sem TX, não XLXD. Confirmar HTTP, snapshot, serviços, PID XLXD e histórico. Reverter os cinco arquivos e apenas os dois serviços se falhar. Teste RF VW e DN obrigatório para aceite visual final.

Evidência 2026-12-20: WartyWallaby fixture Python/PHP PASS (VW/DN/EOT/sem cabeçalho, identidade, amostra antiga, ambiguidade); build isolado Rust cargo test 4/4, PHP lint, Node check e py_compile PASS. Ainda não comprova rádio real. Promoção PROD deve ser registrada separadamente.

## Promoção XLX026 — 2026-12-20

**PROD infraestrutura:** alteração aplicada após janela ociosa. Backup root-only dos 5 arquivos e restore-to-temp verificados por SHA-256. Reiniciados apenas coletor passivo e Live Core V2; XLXD manteve PID 452925. WebSocket snapshot, fallback PHP e JS público responderam; serviços ativos; sem alteração de histórico/configuração. Hashes ativos: Python fdbd59d89f416fce8ef103ddcea6a93301104da19f5333626ef70a854ab5f1f8, Rust fde4956000e29eaf41e64bee213924842a07a1fbe3bcc2fb98b01568041de09a, PHP fe0387e9f32af43d612db6430503a5bc60da25ee39892d1c7629f0fb7663674a, app.js 3c12b11d2827075e8dcdef5bcac64d864c9f28a8155a2dbb314747a80603245b, binário 924f46cc6e8ff9e58383b3d702f9f422b30b97826d27414754b9c0dc33392b05. Sem TX VW real comprovado nesta etapa; aceite HW/visual pendente.
