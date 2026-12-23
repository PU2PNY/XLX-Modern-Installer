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

## Ranking — atividade de conexões e desconexões (2026-12-22)

O overlay exato implantado no XLX026 está versionado em:

- ranking-v2-view.php — cópia exata da view ativa após o deploy.
- xlx026-ranking-v2.py — cópia exata do coletor ativo em /usr/local/sbin/xlx026-ranking-v2.py.

A view genérica dashboard/ranking-v2-view.php e o coletor dashboard/install/ranking-v2-collector.py continuam sendo a base do instalador. Os arquivos deste diretório preservam a variante de produção, que já possuía personalizações locais; não substituir a view ativa pela cópia genérica sem comparar o overlay.

### Escopo publicado

- Cartão com total de sessões aceitas pelo XLXD ontem.
- Cartão com estações únicas que conectaram/desconectaram e filtros Hoje, Ontem, 7 dias, Este mês e Anual.
- Sessões são contadas por evento; estação única por indicativo+sufixo.
- Desconexões incluem remoção normal e timeout/keepalive.
- Bootstrap automático limitado a 7 dias; mês/ano sinalizados como parciais antes da data inicial.
- Tabela SQLite aditiva connection_events; sem IP/endpoint e sem alteração da tabela tx.
- Reutiliza o timer de 2 minutos e o refresh da página de 60 segundos; nenhum polling adicional.

### Evidência PROD

- PR #167 merged em 2026-12-22; merge commit 9ae99bebfa490756af0b9ef99ba3d39f3ce168a2.
- View ativa SHA-256: e012404ebf8c3c6f05a7780e9e4b69180ea1c88d5cfffa3c03bf0c9aef42ed6b.
- Coletor ativo SHA-256: 5048a3cd3456960dcb6223d1bb93d6539e80dd6b7ddea4d3afe0a49a1b4f722b.
- /ranking e /api/ranking-v2.php: HTTP 200; os IDs dos dois cartões e cinco filtros estão presentes no HTML.
- Coletor oneshot: exit 0; timer, XLXD, Nginx e PHP-FPM: active.
- Snapshot inicial de produção: 10.583 eventos em 7 dias (5.561 conexões e 5.022 desconexões); ontem 772 sessões conectadas, 665 encerradas, 171 estações únicas conectadas e 159 desconectadas.
- Cobertura desde 15/12/2026; mês e ano permanecem parciais e são identificados na interface.
- Screenshot automatizada não foi obtida; confirmação visual final em navegador permanece com o operador.

### Backup e rollback

- Backup root-only: /opt/xlx026-backups/RANKING_CONNECTIONS_20261222T174553-0300/.
- Inclui view, coletor, JSON e snapshot SQLite consistente via Connection.backup().
- Restore-to-temp e verificação de integridade: PASS.
- ROLLBACK.py --check: PASS. Para rollback, executar sudo python3 /opt/xlx026-backups/RANKING_CONNECTIONS_20261222T174553-0300/ROLLBACK.py --apply.
- O rollback restaura somente view e coletor; preserva o SQLite e o JSON atuais, não apaga connection_events e não reinicia serviços.
- XLXD, Nginx e PHP-FPM não foram reiniciados nesta publicação.

## Snapshot exato do runtime de produção — 2026-12-23

O diretório runtime-snapshot/ contém cópias byte a byte dos arquivos-chave ativos do painel XLX026 e do coletor Ranking V2. O manifesto runtime-snapshot/SHA256SUMS registra os hashes completos. Foram incluídos index.php, app.js, app.css, CSS da atividade de conexões, common.php, status.php, live.php, ranking-v2.php, presence.php, rx-quality.php, ranking-v2-view.php e o coletor Python.

Este snapshot é uma referência para revisão e recuperação de proveniência, **não um pacote de deploy**. Ele não deve ser copiado em bloco para o webroot nem substituir templates genéricos. Todos os arquivos-chave comparados divergiam dos templates genéricos no momento da captura; as diferenças do XLX026 são deliberadas ou precisam de revisão individual.

A auditoria de padrões comuns de segredos retornou zero correspondências nos arquivos capturados e no coletor. Isso não substitui revisão antes de qualquer publicação futura.

## XLXD — delta de fonte observado

O arquivo xlxd-source-observed.patch registra as duas modificações locais encontradas no checkout /usr/src/xlxd (commit base a79a3bf8d883bd35911a34648d71e6980726b4e8). O checkout está detached e dirty. O patch não comprova que o binário ativo seja reproduzido por essa fonte. O SHA-256 do executável de produção e o inventário de divergência estão em DRIFT_AUDIT_20261223.md.

Não compilar, substituir ou reiniciar XLXD com base apenas nesse patch. A equivalência do ELF, os testes de protocolos/áudio e o rollback precisam ser demonstrados primeiro.
