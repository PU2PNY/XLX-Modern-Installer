<?php
declare(strict_types=1);
// Certificate calendars, settings and the Admin form, on a disposable copy.
$root = dirname(__DIR__) . '/dashboard';
$tmp = sys_get_temp_dir() . '/xlx-cert-' . bin2hex(random_bytes(5));
mkdir("$tmp/lib", 0700, true);
mkdir("$tmp/config");
copy("$root/certificado-config.php", "$tmp/certificado-config.php");
foreach (glob("$root/lib/certificate-*") as $file) {
    copy($file, "$tmp/lib/" . basename($file));
}
$site = ['timezone' => 'Europe/Berlin', 'locale' => ['default' => 'en'], 'certificates' => ['settings_file' => "$tmp/settings.json"]];
file_put_contents("$tmp/config/site.php", '<?php return ' . var_export($site, true) . ';');
require "$tmp/lib/certificate-admin.php";

$checks = 0;
$ok = static function (bool $condition, string $label) use (&$checks): void {
    $checks++;
    if (!$condition) {
        fwrite(STDERR, "FAIL | $label\n");
        exit(1);
    }
};
$on = static fn(string $day, array $change = []): array =>
    cert_current_campaign(new DateTimeImmutable("$day 12:00", cert_timezone()), $change + cert_settings());

$ok(cert_enabled() && cert_settings()['country'] === 'INTL', 'safe defaults');
$ok(cert_timezone()->getName() === 'Europe/Berlin', 'reflector timezone is used');
$ok(str_contains($on('2027-04-18')['title'], 'World Amateur Radio Day'), 'international date');
$ok(!$on('2027-09-07')['special'], 'Brazilian holiday absent abroad');
$ok(str_contains($on('2027-11-25', ['country' => 'US'])['title'], 'Thanksgiving'), 'fourth Thursday rule');
$ok(str_contains($on('2027-05-31', ['country' => 'US'])['title'], 'Memorial Day'), 'last Monday rule');
$ok(str_contains($on('2027-03-28', ['country' => 'DE'])['title'], 'Easter'), 'Easter rule');
$ok(str_contains($on('2026-12-31', ['anniversary' => '01-02'])['title'], 'Anniversary'), 'window crossing the year');

$locales = ['pt-BR', 'en', 'es', 'fr', 'de', 'it'];
foreach (cert_calendars()['countries'] as $code => $country) {
    $slugs = [];
    foreach (cert_calendar_entries(['country' => $code, 'international' => true]) as $entry) {
        $ok(!isset($slugs[$entry['slug']]), "$code: duplicate slug {$entry['slug']}");
        $slugs[$entry['slug']] = true;
        $ok(cert_rule_date($entry['rule'], 2027) !== null && !empty($entry['title']['en']), "$code: {$entry['slug']}");
        $ok(is_array($entry['subtitle']) || isset(cert_calendars()['subtitles'][$entry['subtitle']]), "$code subtitle {$entry['slug']}");
    }
}
$texts = json_decode((string)file_get_contents("$tmp/lib/certificate-texts.json"), true);
foreach ($locales as $locale) {
    $ok(array_keys($texts[$locale]) === array_keys($texts['en']), "Admin texts: $locale");
}

$hash = password_hash('correct-horse', PASSWORD_DEFAULT);
$all = array_column(cert_calendar_entries(cert_settings()), 'slug');
$form = ['cert_password' => 'correct-horse', 'cert_enabled' => 'yes', 'cert_country' => 'US', 'cert_international' => 'yes', 'cert_dates' => $all];
$ok(cert_admin_save(['cert_password' => 'wrong'] + $form, $hash)[1] && !is_file("$tmp/settings.json"), 'wrong password saves nothing');
$ok(cert_admin_save(['cert_new_date' => '02-30', 'cert_new_title' => 'x'] + $form, $hash)[1], 'impossible date rejected');
$ok(!cert_admin_save(['cert_new_date' => '07-22', 'cert_new_title' => 'Club <script>day'] + $form, $hash)[1], 'valid form saved');
$saved = cert_settings();
$ok($saved['country'] === 'US' && $saved['disabled'] === [] && count($saved['custom']) === 1, 'settings stored');
$ok(!str_contains($saved['custom'][0]['title'], '<') && str_starts_with($on('2027-07-22')['title'], 'Club'), 'custom date active and clean');
ob_start();
cert_admin_render('token', '/admin/');
$html = (string)ob_get_clean();
$ok(str_contains($html, 'value="certificates_save"') && str_contains($html, 'Thanksgiving'), 'Admin form rendered');
$ok(!cert_admin_save(['cert_dates' => array_diff(array_column(cert_calendar_entries($saved), 'slug'), ['us-thanksgiving']), 'cert_remove' => [$saved['custom'][0]['id']]] + $form, $hash)[1], 'second save');
$ok(!$on('2027-11-25')['special'] && cert_settings()['custom'] === [], 'date disabled and custom date removed');
unset($form['cert_enabled']);
cert_admin_save($form, $hash);
$ok(!cert_enabled(), 'certificates switched off');
file_put_contents("$tmp/settings.json", '{broken');
$ok(cert_settings(true)['country'] === 'INTL', 'damaged file falls back to defaults');

foreach ([...glob("$tmp/lib/*"), ...glob("$tmp/config/*"), ...glob("$tmp/*.*")] as $file) {
    unlink($file);
}
array_map('rmdir', ["$tmp/lib", "$tmp/config", $tmp]);
echo "OK | optional certificates: $checks checks\n";
