# XLX026 — UI-032: clima local compacto no RX

**Data:** 2026-12-18  
**Repositório:** PU2PNY/XLX-Modern-Installer  
**PR de implementação:** #148 — merged  
**Commit de implementação:** 9169eec40294e1e2b7b5fdaa00078ff8cb457647  
**Servidor:** host_c79ebf2fc42c4d3b

## Escopo implantado

- O cartão RX/standby apresenta somente o clima local; os cartões de propagação HF e VHF/UHF não são renderizados.
- Busca de cidade ou CEP fica recolhida por padrão e abre pelo botão “Alterar local”.
- Open-Meteo Geocoding retorna até oito candidatos; o operador seleciona o local. Não existe seleção silenciosa do primeiro resultado.
- Localização por cidade/CEP é aproximada e não é emitida como posição do visitante para a distância APRS.
- Localização por IP e GPS do navegador continuam disponíveis.
- O endpoint de clima não consulta NOAA/SWPC para dados de propagação que não são exibidos.
- Geocodificação tem cache de 24 h; previsão mantém cache de 10 min.
- Atribuição Open-Meteo e GeoNames visível.
- Nenhuma mudança em XLXD, DMR, D-STAR, YSF, áudio, Helix, transcoder, portas ou serviços.

## Arquivos ativos e hash

| Arquivo | SHA-256 antes | SHA-256 implantado |
|---|---|---|
| `/var/www/html/xlxd/index.php` | `3f4fdc0176a364fcce1a8da3f13b9492cc658c226f468ba2d6c17a904f3b2ec4` | `d7d267f3be71dd08b7753eb4a6eaab11fdf5b0cfff867e89decd9c0a34a1edc3` |
| `/var/www/html/xlxd/api/ham-weather.php` | `7b68f1401766a8fc7151e7e6a76c3664847c2f76bb70d6df39d5f1c567849b88` | `8af3e093312b4d5206529ebb348c9e0ca802dad27eef0fbdb6ae082d20e58095` |
| `/var/www/html/xlxd/assets/ham-weather-widget.js` | `8c129c71359ccf6c2b55a62fef328478e8850fae596c54a3a4f5fdd8caabe7d6` | `ba3d78e0ff10814e7aa8600f65f6653f2979f66f1ee0b0fd162787e66e259471` |
| `/var/www/html/xlxd/assets/ham-weather-widget.css` | `7c934676997fd158a31cd3e24e47b9c93c7ad1202f9346a60b352fa81e1c4103` | `7befec57d5ddc018e988f66503748d3fabda0fd98dd9df4a3344b41f527a6702` |
| `/var/www/html/xlxd/assets/live-gateway-weather-distance-v1.css` | `637f89b694fcd1923782ae27dc8fd053dc2ac77caeb2df2c08f20f422269411e` | `2a08a940af40ec39220bcbc78c92bc4795bc73501f355ac20da98f87cdf373bf` |

## Backup e rollback

- Backup root-only: `/root/xlx026-ui032-backup-20261218T203615Z`.
- Manifest: `manifest.json` dentro do diretório de backup.
- Foram salvas cópias dos cinco arquivos e verificada a integridade SHA-256 das cópias de restauração.
- Publicação por arquivos temporários no mesmo diretório e `os.replace` (substituição atômica).
- O script de implantação continha rollback automático para os cinco arquivos se qualquer validação pós-publicação falhasse.
- O rollback não foi acionado porque todas as verificações passaram.
- A validação foi de backup/restauração dos cinco arquivos; não equivale a restore completo do VPS.

## Evidências por nível

### SW / CI

- PHP lint: PASS.
- Node syntax: PASS.
- CI: 4/4 PASS no commit `9125f303dc9bb2e2b2946feaed3275e9378eb49b`: validate, regression, parity e Debian 12 runtime.
- Regressões de fallback, i18n e dashboard: PASS.

### ENV

- Cópia temporária dos arquivos no VPS.
- PHP lint e Node check: PASS.
- Geocoding de “Santa Isabel”: oito resultados.
- Consulta de previsão usando coordenadas selecionadas: PASS.
- Cache de teste isolado; nenhum arquivo ativo foi alterado nessa fase.

### PROD

- Hash guard confirmou exatamente os cinco hashes de baseline antes da implantação.
- Busca e previsão testadas via Nginx/PHP-FPM local.
- Contrato validado: `source=geocoding`, `approximate=true`, objeto `weather` presente e nenhum payload `space` de propagação.
- HTML serviu as versões novas de CSS/JS e o rótulo “Clima local”.
- Assets JS/CSS responderam HTTP 200.
- `xlxd`, `nginx` e `php8.2-fpm` permaneceram `active`.
- Nenhum serviço foi reiniciado.

### Visual / HW

- Não foi capturada imagem de navegador após a implantação; não declarar screenshot PASS.
- Não houve teste de hardware de rádio nem mudança no caminho TX/RX. A validação visual final do layout depende da conferência no navegador do operador.

## Condições do fornecedor

- Open-Meteo free tier: uso não comercial, limites publicados de 600 chamadas/min, 5.000/h e 10.000/dia, sem SLA.
- Dados meteorológicos Open-Meteo: CC BY 4.0.
- Dados de geocodificação baseados em GeoNames: CC BY-NC 4.0 conforme o repositório geocoding-api.
- Uso comercial exige licença/plano apropriado. Atribuição está presente no widget.

## Resultado

**PROD API/assets PASS; serviços ativos; sem reinício.**  
**Visual screenshot: pendente de confirmação pelo operador.**
