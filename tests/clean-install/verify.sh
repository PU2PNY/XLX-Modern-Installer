#!/usr/bin/env bash
# Runs inside the freshly installed container.
set -Eeuo pipefail
lang="$1" certificates="$2" country="$3" password="$4"
site=http://xlx.example.org
fail(){ printf 'FAIL | %s\n' "$*" >&2; exit 1; }
ok(){ printf 'OK | %s\n' "$*"; }
status(){ curl -s -o /dev/null -w '%{http_code}' "$1"; }

for service in xlxd xlxecho nginx php8.2-fpm; do systemctl is-active --quiet "$service" || fail "service $service"; done
ok 'services are active'
for page in ao-vivo modulos conectados ranking refletores certificado aprs-dprs sitemap.xml robots.txt api/status.php api/live.php; do
  [[ "$(status "$site/$page")" == 200 ]] || fail "page $page"
done
ok 'pages and APIs answer 200'

html="$(curl -s "$site/ao-vivo")"
case "$lang" in pt-BR) word='Conectados' ;; en) word='Connected' ;; es) word='Conectados' ;; fr) word='Connectés' ;; de) word='Verbunden' ;; it) word='Connessi' ;; esac
grep -Fq "<html lang=\"$lang\"" <<<"$html" || fail 'page language'
grep -Fq "$word" <<<"$html" || fail "menu text $word"
grep -Fq '{{' <<<"$html" && fail 'unrendered placeholder'
grep -Fq 'https://xlx.example.org/ao-vivo' <(curl -s "$site/sitemap.xml") || fail 'sitemap domain'
ok 'language, menu and sitemap'

campaign="$(curl -s "$site/api/certificado.php?acao=campanha")"
if [[ "$certificates" == yes ]]; then
  grep -Fq '"ok":true' <<<"$campaign" || fail 'certificate API'
  grep -Fq 'href="/certificado"' <<<"$html" || fail 'certificate menu'
else
  grep -Fq 'CERTIFICADOS_DESATIVADOS' <<<"$campaign" || fail 'certificates should be off'
  grep -Fq 'href="/certificado"' <<<"$html" && fail 'certificate menu should be hidden'
fi
grep -Fq "\"country\": \"$country\"" /var/lib/xlx-certificates/settings.json || fail 'certificate calendar'
ok 'optional certificates'

headers="$(curl -sI "$site/ao-vivo"; curl -sI "$site/gerencia/")"
[[ "$(grep -ci '^x-frame-options' <<<"$headers")" -eq 2 ]] || fail 'one frame header per page'
cp /var/www/html/xlxd/index.php /var/www/html/xlxd/index.php.bak.1
[[ "$(status "$site/index.php.bak.1")" == 404 ]] || fail 'backup copy exposed'
rm /var/www/html/xlxd/index.php.bak.1
ok 'web server hardening'

# The session cookie is "secure"; send it by hand because this test has no TLS.
form="$(curl -s -D /tmp/h1 "$site/gerencia/")"; [[ -n "$form" ]] || fail 'Admin page'
login="$(curl -s -D /tmp/h2 -o /dev/null -w '%{http_code}' -H "Cookie: $(sed -n 's/^[Ss]et-[Cc]ookie: \([^;]*\).*/\1/p' /tmp/h1 | tail -1)" \
  --data-urlencode action=login --data-urlencode username=admin --data-urlencode "password=$password" "$site/gerencia/")"
[[ "$login" == 302 ]] || fail "Admin login returned $login"
cookie="$(sed -n 's/^[Ss]et-[Cc]ookie: \([^;]*\).*/\1/p' /tmp/h2 | tail -1)"
admin="$(curl -s -H "Cookie: $cookie" "$site/gerencia/")"
grep -Fq "<html lang=\"$lang\"" <<<"$admin" || fail 'Admin language'
grep -Fq 'id="certificates"' <<<"$admin" || fail 'Admin certificate section'
csrf="$(sed -n 's/.*name="csrf" value="\([a-f0-9]*\)".*/\1/p' <<<"$admin" | head -1)"
curl -s -o /dev/null -H "Cookie: $cookie" --data-urlencode "csrf=$csrf" --data-urlencode action=certificates_save \
  --data-urlencode cert_enabled=yes --data-urlencode cert_country=US --data-urlencode cert_international=yes \
  --data-urlencode "cert_new_date=$(date +%m-%d)" --data-urlencode 'cert_new_title=Clean install day' \
  --data-urlencode "cert_password=$password" "$site/gerencia/"
grep -Fq 'Clean install day' <(curl -s "$site/api/certificado.php?acao=campanha") || fail 'Admin change not live'
ok 'Admin login and certificate change'

installer=/usr/src/XLX-Modern-Installer
[[ "$(sha256sum /xlxd/xlxd | cut -d' ' -f1)" == "$(cat /usr/src/xlxd-protected/xlxd.sha256)" ]] || fail 'protected core not active'
bash "$installer/scripts/xlxd-protected-core.sh" --rollback --ui-lang=en
systemctl is-active --quiet xlxd || fail 'core after rollback'
bash "$installer/scripts/xlxd-protected-core.sh" --install --ui-lang=en
ok 'protected core, rollback and reinstall'

php -r '$f="/var/www/html/xlxd/config/site.php";$c=require $f;$c["radio"]["module_labels"]["A"]="Club room";file_put_contents($f,"<?php\nreturn ".var_export($c,true).";\n");'
(cd "$installer" && bash install.sh --dashboard-only "--lang=$lang" </dev/null >/tmp/update.log 2>&1) || { tail -40 /tmp/update.log; fail 'dashboard update'; }
grep -Fq 'Clean install day' /var/lib/xlx-certificates/settings.json || fail 'update lost the Admin choices'
grep -Fq 'Club room' /var/www/html/xlxd/config/site.php || fail 'update lost a module name'
[[ "$(status "$site/ao-vivo")" == 200 ]] || fail 'dashboard after update'
systemctl is-active --quiet nginx || fail 'Nginx after update'
systemctl is-active --quiet apache2 && fail 'Apache should stay off after update'
ok 'dashboard update keeps the settings'
echo CONFIRMO_ATUALIZACAO_XLX_MODERN | bash "$installer/update.sh" --apply --ui-lang=en >/tmp/update2.log 2>&1 || { tail -40 /tmp/update2.log; fail 'update.sh'; }
grep -Eq 'could not be updated' /tmp/update2.log && { tail -40 /tmp/update2.log; fail 'update.sh left a component behind'; }
[[ "$(status "$site/certificado")" == 200 ]] || fail 'dashboard after update.sh'
grep -Fq 'Clean install day' /var/lib/xlx-certificates/settings.json || fail 'update.sh lost the Admin choices'
bash "$(ls -d /var/backups/xlx-reflector/dashboard-update-*/ROLLBACK.sh | tail -1)" >/dev/null || fail 'update rollback'
[[ "$(status "$site/ao-vivo")" == 200 ]] || fail 'dashboard after rollback'
ok 'update.sh and its rollback'
echo 'CLEAN_INSTALL=PASS'
