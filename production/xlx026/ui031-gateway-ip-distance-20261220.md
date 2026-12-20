# UI-031 — distância de gateway por IP (2026-12-20)

Aprovação explícita OPERATOR: usar IP do gateway conectado, não GPS. Fonte local [DB-IP City Lite](https://db-ip.com/db/download/ip-to-city-lite), CC BY 4.0; valor contém link de atribuição. Para recuperação, executar `sudo python3 scripts/provision-gateway-geoip.py` no Debian 12 antes da publicação do endpoint; o script não instala pacote ou reinicia serviços. Base de dezembro/2026, baixar revisão nova com checksum oficial quando necessário. Cloudflare CIDRs oficiais consultados em 2026-12-20; revisar periodicamente.

Overlay ativo distinto do instalador: alterações equivalentes em assets/app.js e novo api/gateway-distance.php. SHA256: app cb943a9549feeeec10cc3dfe3c923ffa75bb2baed7afb5568039507a0294a5db; API ac0ea69f60f70ecc3151e0e60ef1839ab17bad8c33dfaa617834273c86a2f9b5. Rollback: restaurar somente app.js da cópia privada criada antes desta mudança e remover gateway-distance.php; validar hash anterior a7a8af4c10c9062c9c31091bb90fb3673bb45f61a6fea900f33dfc8440e03518, HTTP 200 e Node syntax. Não reiniciar rádio, Nginx ou PHP-FPM. O dataset local pode ser mantido inativo.

Validação: SHA-1 fornecedor PASS, consulta local de IP de exemplo PASS, prova do gateway conectado PY2KCT com visitante sintético sob www-data PASS. Testes sintéticos DMR/YSF/D-STAR, módulo/sufixo, ambiguidade, IP privado, confiança Cloudflare e distância PASS. HTTP ao vivo e endpoint 200, PID XLXD inalterado. Renderização TX real e CI pendentes.


### 2026-12-20 — correção da seleção de estado Live da distância
Somente endpoint atualizado para preferir geração Live mais recente; SHA256 72154b2f6e4f10858e17f27b41288a37c5f6d5e4b931e7806c1782e0a36accbe. Rollback específico: restaurar `gateway-distance-pre-fresh-cache.php` do backup privado desta entrega e confirmar SHA256 anterior ac0ea69f60f70ecc3151e0e60ef1839ab17bad8c33dfaa617834273c86a2f9b5. Lint/fixtures PASS; HTTP real: dois módulos com valores numéricos e identificação exata. Não reiniciar serviços. Visual do operador pendente.


### Estabilidade visual 2026-12-20
A assinatura global invalidava todo o cache quando um módulo mudava. Alteração somente do app.js para guardar por identidade de stream. Backup `app-pre-stable-distance.js` privado; rollback restaurar este arquivo por rename atômico, conferir SHA anterior cb943a9549feeeec10cc3dfe3c923ffa75bb2baed7afb5568039507a0294a5db. Novo SHA fdf972ea40614a464273ad326b78b0487d22fb7f9ed01cb108c63d743afbc255. Node fixture/lint PASS, HTTP 200, dois TX reais com resultados numéricos e mesma identidade; API inalterada, XLXD PID preservado. Visual do operador pendente, nenhum restart.
