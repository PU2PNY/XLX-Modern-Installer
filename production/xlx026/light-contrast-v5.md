# XLX026 light theme contrast V5 — UI-030

## Scope

Production-specific presentation overlay, not a generic dashboard replacement. Uses the existing `html[data-theme="light"]` attribute and V1–V4 theme layers; excludes the independent high-contrast accessibility modes. Corrects the literal backslash-n before the V2 link in the production index. The link uses a versioned URL. Does not modify any JavaScript, APIs, radio data, protocol services, audio, timers, polling, or layout dimensions.

Affected pages: Ao Vivo (24h history, status, links, counters, MTR metrics and VU readout), Módulos, Conectados, Ranking, Refletores, Consulta de indicativo, Simulado ANATEL. Global header protocol labels, menu control, and link contrast. Preserve green/red semantic indicators and active TX outline. Dark theme selector rules are not changed.

## Baseline and verified state

- GitHub base: main `7ea62d28c23a9da0480efcb62760dd405170d697`; VERSION 1.4.6. Runtime production index already had V1–V4 overlays; it was not identical to the generic repository template.
- Production index SHA-256 before: `8da32d60d9af43cb66e677860d4cfc7737b41ba0b84dd58ec7ce06ac23655de1`; final: `d3d8bbcb89541ddde2ec174f13fa935bc12f908da276ed7b61092bbd50285c50`.
- Production CSS SHA-256: `47d21492a17c89da77033e79e5b8c4851b8b1cd57fec2fccc364c6992ccfc6c8`.
- SW: static contract, CSS integrity and scope, presentation-only properties, selected contrast calculation (minimum 4.5:1 reference pairs) passed. This is not a whole-page WCAG certification.
- PROD: PHP lint, restore-to-temp verification, rollback --check, exact publicly served CSS hash, HTTP 200 on all ten menu destinations. Actual browser viewport 1363 px: observed computed colors on all seven affected pages; actual TX and history rendered, connected and reflector rows, lookup, ranking and simulator. Browser light/dark switch verified on Ranking during V5 initial validation, dark CSS unchanged. The final addendum darkens one inline ranking heading and was HTTP/hash verified. Mobile real-device visual QA remains pending (local Chromium executable absent; cloud browser had desktop viewport only).
- PROD service PIDs before/after were identical: XLXD 779305, Nginx 1025, PHP-FPM 992. No service restart. No HW protocol test requested or performed.

## Restoration and promotion

Root-only backup `/opt/xlx026-backups/LIGHT_CONTRAST_V5_FINAL_20261216T212935Z/`. Verify `sudo python3 /opt/xlx026-backups/LIGHT_CONTRAST_V5_FINAL_20261216T212935Z/ROLLBACK.py --check`. Run the same command without `--check` to restore pre-V5 index and remove the exact V5 asset. Script refuses a changed index; do not blindly roll back after later edits. No restart required.

On a matching production-like revision, stage `theme/xlx026-theme-contrast-v5.css` into the assets directory with mode 0644, verify hash, apply `light-contrast-v5-index.patch` only after validating the exact source hash and the prior V1–V4/theme-mode dependencies. Preserve index owner root:www-data mode 0640, lint and atomically publish; check all public routes and CSS hash. V1–V4 and the existing theme controller were pre-existing runtime dependencies and were not replaced in this change. The patch is intentionally not applied to generic installer dashboard.

Regression: `python3 tests/test-xlx026-light-contrast.py`; manual browser QA at 390/1280 widths, especially mobile stacked tables, submenu expanded, dark and high-contrast states. Preserve the actual UI-026 menu icons baseline.
