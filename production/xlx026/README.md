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

## Ranking — filtro Ontem e estatística compacta (2026-12-23)

O overlay exato implantado no XLX026 está versionado neste diretório:

- ranking-v2-view.php — cópia exata da view ativa.
- xlx026-ranking-v2.py — cópia exata do coletor ativo em /usr/local/sbin/xlx026-ranking-v2.py.

A view genérica dashboard/ranking-v2-view.php e o coletor dashboard/install/ranking-v2-collector.py continuam sendo a base do instalador. Os arquivos deste diretório preservam a variante customizada de produção; não substituir a view ativa pela cópia genérica sem comparar o overlay.

### Layout publicado

- Uma única faixa de filtros: HOJE, ONTEM, 7 DIAS, ESTE MÊS, ANUAL.
- ONTEM atualiza todas as métricas TX para o dia civil anterior no fuso local, usando [início de ontem, início de hoje).
- Quatro caixas no padrão visual já existente: Transmissões, Tempo total falando, Indicativos participantes e Estações que conectaram.
- A quarta caixa mostra estações únicas por indicativo+sufixo para o período selecionado; valor parcial recebe prefixo aproximado.
- Não há cartões separados nem contadores de desconexão visíveis. Eventos de desconexão permanecem no backend.
- Reutiliza o JSON e o refresh de 60 segundos existentes; sem polling adicional.

### Evidência PROD — 2026-12-23

- Main de base: 01fdf847750361631f42cf4345eb53273a9d3f2c; versão declarada 1.4.6.
- Backup root-only: /opt/xlx026-backups/RANKING_YESTERDAY_UI_20261223T084013-0300/.
- View ativa SHA-256: dc319718ee7a70342d3fca8882b4335e6770394328689ba53b775ee933d63988.
- Coletor ativo SHA-256: 37e778cc77f2330540756dda9c6612d41e15a454b77244dbabcc69be556642ef.
- PHP lint e Node syntax: PASS. Coletor oneshot: exit 0.
- /ranking e /api/ranking-v2.php: HTTP 200. HTML contém cinco filtros e quatro caixas; não contém os antigos cartões separados de conexões/desconexões.
- Ontem no snapshot: 1.017 transmissões, 14.941 segundos de áudio (04:09:01), 62 indicativos e 157 estações únicas que conectaram.
- Hoje no snapshot: 112 transmissões, 477 segundos de áudio, 26 indicativos e 89 estações conectadas.
- A consulta SQL independente no banco de teste confirmou exatamente 1.017 TX, 14.941 segundos e 62 indicativos para ontem.
- Backup SQLite consistente por Connection.backup(); 160.926 IDs TX preservados na cópia de teste. Restore-to-temp PASS.
- ROLLBACK.py --check PASS; restaura apenas view/coletor, preserva SQLite/JSON e não reinicia serviços.
- XLXD, Nginx, PHP-FPM e timer Ranking permaneceram active; nenhum serviço foi reiniciado.
- Browser Use não pôde iniciar por insuficiência de créditos. Screenshot e confirmação visual desktop/mobile permanecem pendentes.
