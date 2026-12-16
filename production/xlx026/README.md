# XLX026 production overlay — navigation icons

This is a production-specific overlay for the active XLX026 dashboard. It is intentionally separate from the generic installer dashboard because the production menu has ten entries, including **Suporte** and **Simulado ANATEL**, and the active production `index.php` is customized.

## Applied change

- Adds one small inline SVG icon to each of the ten existing menu links.
- Icons use `currentColor`, so they follow the current light/dark theme automatically.
- The fixed desktop menu copies the original navigation with `cloneNode(true)`; the inline icons are therefore copied without another script or request.
- The mobile menu uses the same original navigation DOM.
- No external image, font, JavaScript, dependency, timer, network call or polling was added.
- No labels, routes, order, header structure, TX/RX card, photos, VU, history, APIs, radio data, audio or protocol behavior was changed.

## Production evidence — 2026-12-16

- Host: XLX026 production host `host_c79ebf2fc42c4d3b`.
- Active file: `/var/www/html/xlxd/index.php`.
- Before SHA-256: `b314dc9b2fb2bbcd2dc65456b9ebf1a31d3d667b738241addb6bc3eacf8343e1`.
- After SHA-256: `552b79956cc4550621699412a05865776ee90f649860425765f0db8ebefbd982`.
- PHP 8.2 lint: PASS.
- Public HTML: HTTP 200.
- Navigation contract: 10/10 existing hrefs and labels preserved; 10/10 inline SVG icons; one active link.
- All ten menu routes: HTTP 200.
- Nginx and PHP-FPM: active; MainPID 1025 and 992 respectively at post-deploy verification. Neither service was restarted.
- Visual browser screenshot: not independently captured in this deployment because Browser Use had insufficient credits and Playwright was not installed on the host. Server-rendered HTML and route checks passed; final appearance still needs operator confirmation after a hard refresh.

## Backup and rollback

Root-only backup directory:

```text
/opt/xlx026-backups/NAV_MENU_ICONS_20261216T144718-0300/
```

Backup SHA-256 equals the pre-deploy file hash above. Restore-to-temp comparison and `ROLLBACK.sh --check` both passed before deployment.

To restore the original production file:

```bash
sudo /opt/xlx026-backups/NAV_MENU_ICONS_20261216T144718-0300/ROLLBACK.sh
```

The rollback script verifies the backup hash, restores the original file atomically with owner `root:www-data` and mode `0640`, runs PHP lint and confirms the public Ao Vivo route returns HTTP 200. It does not restart XLXD, Nginx, PHP-FPM or any radio service.

The unified diff is in `nav-icons-v1.patch`. Do not apply it blindly to a different dashboard revision: confirm the source hash and inspect the target file first.
