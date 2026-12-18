# XLX026 production overlay — LIVE-028 / UI-031

**Status: deployed to XLX026 production on 2026-12-18; HTTP/API and software regression checks passed. Browser visual QA and RF hardware validation remain pending.**

The active XLX026 webroot contains production-specific code and must not be replaced with the generic dashboard template. The generic implementation is in the dashboard source tree. Production promotion must be a surgical overlay based on the exact files below.

## Verified active-file baseline

Captured read-only from SentinelX on 2026-12-18:

| File | SHA-256 |
|---|---|
| /var/www/html/xlxd/api/common.php | b0ab768ecbb207c401814cc72ed0e596fa95e9aa41cc50b99c090ae4011e7d6e |
| /var/www/html/xlxd/assets/app.js | 081b45598cb0d1fbb02710d0c130e97e4e186fd1a2ec7706346374f69b74dbe1 |
| /var/www/html/xlxd/index.php | d3d8bbcb89541ddde2ec174f13fa935bc12f908da276ed7b61092bbd50285c50 |
| /var/www/html/xlxd/assets/ham-weather-widget.js | 056ccb9e7da1cf78fc99d5bff7f26df8b0b04dcb7c0253c43769d629aa392da5 |
| /var/www/html/xlxd/assets/ham-weather-widget.css | 7c934676997fd158a31cd3e24e47b9c93c7ad1202f9346a60b352fa81e1c4103 |

## Required production-only adaptations

1. Add operator-index matching to the active api/common.php implementation. Keep its xlx026_* naming and preserve the D-STAR-specific lookup. Replace only the two non-D-STAR lookups in active/history stream mapping.
2. Patch active assets/app.js using its current TX-card, standby-card, repeater-enrichment and history-status functions. Do not replace the file with the generic template.
3. Wrap the existing hamWeatherWidget in a hidden parking container in the active index.php; add the stylesheet link without removing any production navigation, theme or layout overlays.
4. Add the viewer-location event to the active ham-weather-widget.js; retain its current API, lazy-load behavior and language support.
5. Add assets/live-gateway-weather-distance-v1.css and the existing /api/digital-lab.php APRS/D-PRS snapshot lookup.

## Promotion gates

- Exact baseline hashes must match, or the patch aborts.
- Back up all five existing files before any write.
- Apply to temporary copies first; run PHP lint, Node syntax checks, regression tests and HTML/CSS contract checks.
- Verify gateway fixture PY1RCM → PY4RWC B, yellow LINK status, and RadioID-only repeater classification.
- Verify distance only with a unique APRS/D-PRS position no older than 15 minutes and visitor location; do not use transmitter IP.
- Verify weather widget appears inside standby and is parked while TX is active.
- Publish by atomic file replacement; verify HTTP 200 and protected service PIDs. No service restart is expected.
- Rollback restores only the five original files and removes the new CSS asset; do not restart XLXD, audio, Helix, Nginx or PHP-FPM.

**ENV dry-run PASS (2026-12-18):** the hash-guarded script matched the exact active baseline, staged all changes in a temporary directory, passed PHP lint for common.php/index.php, passed Node syntax checks for app.js/weather widget JS, and passed CSS brace validation. The temporary directory was removed. **No production file was changed.** Actual publication remains pending PR/CI approval and a visual/function check.


**Precisão da informação de rede:** o campo `network` do RadioID lista as redes cadastradas/suportadas pela repetidora; não prova sozinho qual rede transportou uma sessão específica. A rota observada da sessão continua sendo o `Via node` registrado pelo XLXD.

## Final production evidence — 2026-12-18

| Active file | Final SHA-256 |
|---|---|
| `api/common.php` | `f502f0f9b928d8b8709b130bce13d9f1f4fbd49c60b66e09b2f20aa2da63a1f7` |
| `assets/app.js` | `e03eafd37e4c2b11ac6afc8229c80444d0a77a3830dbaea14c637dd35278f5ed` |
| `index.php` | `3f4fdc0176a364fcce1a8da3f13b9492cc658c226f468ba2d6c17a904f3b2ec4` |
| `assets/ham-weather-widget.js` | `8c129c71359ccf6c2b55a62fef328478e8850fae596c54a3a4f5fdd8caabe7d6` |
| `assets/live-gateway-weather-distance-v1.css` | `637f89b694fcd1923782ae27dc8fd053dc2ac77caeb2df2c08f20f422269411e` |

- Backup manifest SHA-256: `b69a60b76fc331b7d8c8629c731c5ad3dd133e6b6a39426f4547b59e3d55b5fa`.
- PHP synthetic and production-history tests PASS; Node distance/freshness tests PASS; PHP and Node syntax PASS.
- Production `/api/status.php?history_hours=24` returned `ok=true`, 1,304 history records and PY1RCM → PY4RWC B / C4FM-YSF / module C / station-strict.
- HTTP 200: `/ao-vivo`, `/api/status.php`, `/api/digital-lab.php`. Services xlxd, nginx and php8.2-fpm remained active.
- Distance is intentionally absent when visitor location or fresh unique APRS/D-PRS position is missing. This is not a failure; no coordinates are inferred from the transmitter IP.
- No Playwright/browser runtime available in this session; visual screenshot and RF/HW validation are not claimed.
