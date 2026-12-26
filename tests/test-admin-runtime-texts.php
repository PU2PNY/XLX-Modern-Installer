<?php
declare(strict_types=1);

function check(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "[FAIL] $what\n");
        exit(1);
    }
}

$lib = dirname(__DIR__) . '/dashboard/lib';
$all = json_decode((string)file_get_contents("$lib/admin-runtime-texts.json"), true);
check(is_array($all) && array_keys($all) === ['en', 'es', 'fr', 'de', 'it'], 'languages');
foreach ($all as $locale => $map) {
    check(array_keys($map) === array_keys($all['en']), "$locale key parity");
    foreach ($map as $key => $value) {
        preg_match_all('/\{\d+\}/', $key, $a);
        preg_match_all('/\{\d+\}/', $value, $b);
        sort($a[0]);
        sort($b[0]);
        check($a[0] === $b[0], "$locale placeholders: $key");
    }
}
foreach ($all['en'] as $key => $value) {
    check(preg_match('/[ãõçáéíóúâê]|\b(ativo|inativo|falhas?|avisos|ausente|indispon|tentativas|sem|não|ERRO)\b/iu', $value) === 0, "Portuguese left in en: $value");
}

$tmp = sys_get_temp_dir() . '/admin-texts-' . getmypid();
mkdir("$tmp/lib", 0700, true);
mkdir("$tmp/config", 0700, true);
copy("$lib/admin-runtime-texts.php", "$tmp/lib/admin-runtime-texts.php");
copy("$lib/admin-runtime-texts.json", "$tmp/lib/admin-runtime-texts.json");

function run(string $tmp, string $locale, string $text): string
{
    file_put_contents("$tmp/config/site.php", '<?php return ' . var_export(['locale' => ['default' => $locale]], true) . ';');
    $code = 'require $argv[1]; echo admin_text($argv[2]);';
    return (string)shell_exec(escapeshellarg(PHP_BINARY) . ' -r ' . escapeshellarg($code) . ' -- '
        . escapeshellarg("$tmp/lib/admin-runtime-texts.php") . ' ' . escapeshellarg($text));
}

$cases = [
    ['en', 'FALHA', 'FAILURE'],
    ['en', 'pipelines=6; falhas=0; avisos=1', 'pipelines=6; failures=0; warnings=1'],
    ['en', 'DMR: 0 cliente(s), 2 TX/24h; IMRS: 1 cliente(s), 0 TX/24h', 'DMR: 0 client(s), 2 TX/24h; IMRS: 1 client(s), 0 TX/24h'],
    ['en', 'inativo · monitor inativo · xyz', 'inactive · monitor inactive · xyz'],
    ['en', "ERRO: arquivo ausente: /xlxd/a.list\n", 'ERROR: missing file: /xlxd/a.list'],
    ['de', 'monitor ativo; eventos YSF=3; último=2026-01-01', 'Monitor aktiv; YSF-Ereignisse=3; letztes=2026-01-01'],
    ['en', 'unknown text', 'unknown text'],
    ['pt-BR', 'FALHA', 'FALHA'],
];
foreach ($cases as [$locale, $input, $expected]) {
    $got = run($tmp, $locale, $input);
    check($got === $expected, "$locale: $input => $got");
}
array_map('unlink', glob("$tmp/*/*"));
rmdir("$tmp/lib");
rmdir("$tmp/config");
rmdir($tmp);
echo "ADMIN_RUNTIME_TEXTS=OK\n";
