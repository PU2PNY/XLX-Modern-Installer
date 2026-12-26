<?php
declare(strict_types=1);

// Translates the Portuguese runtime texts (health monitor and helpers) that the Admin prints.
function admin_text(string $text): string
{
    static $map = null;
    try {
        if ($map === null) {
            $map = [];
            $file = dirname(__DIR__) . '/config/site.php';
            $site = is_file($file) ? require $file : [];
            $locale = strtolower(substr((string)($site['locale']['default'] ?? 'pt-BR'), 0, 2));
            $all = json_decode((string)@file_get_contents(__DIR__ . '/admin-runtime-texts.json'), true);
            $map = is_array($all[$locale] ?? null) ? $all[$locale] : [];
        }
        return $map === [] ? $text : admin_text_match(trim($text), $map) ?? $text;
    } catch (Throwable $e) {
        return $text;
    }
}

function admin_text_match(string $text, array $map): ?string
{
    if (isset($map[$text])) {
        return $map[$text];
    }
    foreach ($map as $key => $translation) {
        if (!str_contains($key, '{1}')) {
            continue;
        }
        // Values never contain ';', so a placeholder cannot swallow the next item of a list.
        $pattern = preg_replace('/\\\\\{\d+\\\\\}/', '([^;]+?)', preg_quote($key, '~'));
        if (preg_match('~^' . $pattern . '$~u', $text, $found) !== 1) {
            continue;
        }
        preg_match_all('/\{\d+\}/', $key, $names);
        return strtr($translation, array_combine($names[0], array_slice($found, 1)));
    }
    foreach ([' · ', '; '] as $separator) {
        if (!str_contains($text, $separator)) {
            continue;
        }
        $changed = false;
        $parts = [];
        foreach (explode($separator, $text) as $part) {
            $translated = admin_text_match($part, $map);
            $changed = $changed || $translated !== null;
            $parts[] = $translated ?? $part;
        }
        if ($changed) {
            return implode($separator, $parts);
        }
    }
    return null;
}
