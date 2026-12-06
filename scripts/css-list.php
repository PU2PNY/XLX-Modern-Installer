<?php
// Helper for build-css-bundles.sh
// Renders dashboard/index.php for a given page and prints the stylesheet hrefs
// (query string stripped), in load order, one per line. Bundle links are ignored.
// Usage: php scripts/css-list.php <page> <path-to-index.php>
error_reporting(0);
$page  = $argv[1] ?? 'ao-vivo';
$index = $argv[2] ?? (__DIR__ . '/../dashboard/index.php');
$_GET['page'] = $page;
ob_start();
include $index;
$html = ob_get_clean();
$cut  = stripos($html, '</head>');
$head = $cut === false ? $html : substr($html, 0, $cut);
if (preg_match_all('/<link[^>]*rel=["\']?stylesheet["\']?[^>]*href=["\']([^"\']+)["\']/i', $head, $m)) {
    foreach ($m[1] as $u) {
        $u = preg_replace('/\?.*$/', '', $u);
        if (strpos($u, 'assets/bundles/') === 0) continue;
        echo $u, "\n";
    }
}
