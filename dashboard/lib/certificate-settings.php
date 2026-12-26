<?php
declare(strict_types=1);

/*
 * Certificate settings, shared by the public page, the API and the Admin.
 * Everything is stored in one JSON file and read on demand; a missing or
 * damaged file falls back to safe defaults and never breaks the dashboard.
 */

function cert_site(): array
{
    static $site = null;
    if ($site === null) {
        $file = dirname(__DIR__) . '/config/site.php';
        $loaded = is_file($file) ? require $file : [];
        $site = is_array($loaded) ? $loaded : [];
    }
    return $site;
}

function cert_settings_file(): string
{
    return (string)(cert_site()['certificates']['settings_file'] ?? '/var/lib/xlx-certificates/settings.json');
}

function cert_calendars(): array
{
    static $data = null;
    if ($data === null) {
        $data = json_decode((string)@file_get_contents(__DIR__ . '/certificate-calendars.json'), true);
        if (!is_array($data) || !isset($data['countries']['INTL'])) {
            throw new RuntimeException('certificate calendars unavailable');
        }
    }
    return $data;
}

function cert_valid_month_day(string $value): bool
{
    return preg_match('/^(\d{2})-(\d{2})$/D', $value, $m) === 1
        && checkdate((int)$m[1], (int)$m[2], 2024);
}

function cert_clean_text(mixed $value, int $max): string
{
    if (!is_string($value) || !mb_check_encoding($value, 'UTF-8')) {
        return '';
    }
    $value = preg_replace('/[\p{C}<>]+/u', ' ', $value) ?? '';
    return mb_substr(trim(preg_replace('/\s+/u', ' ', $value) ?? ''), 0, $max, 'UTF-8');
}

function cert_normalize_settings(array $raw): array
{
    $defaults = cert_site()['certificates'] ?? [];
    $countries = cert_calendars()['countries'];
    $country = strtoupper((string)($raw['country'] ?? $defaults['country'] ?? 'INTL'));
    if (!isset($countries[$country])) {
        $country = 'INTL';
    }
    $anniversary = (string)($raw['anniversary'] ?? $defaults['anniversary'] ?? '');

    $disabled = [];
    foreach ((array)($raw['disabled'] ?? []) as $slug) {
        if (is_string($slug) && preg_match('/^[a-z0-9{}S-]{2,90}$/D', $slug)) {
            $disabled[$slug] = $slug;
        }
    }

    $custom = [];
    foreach ((array)($raw['custom'] ?? []) as $item) {
        if (!is_array($item)) {
            continue;
        }
        $id = (string)($item['id'] ?? '');
        $date = (string)($item['date'] ?? '');
        $title = cert_clean_text($item['title'] ?? '', 80);
        if ($title === '' || !cert_valid_month_day($date) || !preg_match('/^[a-f0-9]{8}$/D', $id)) {
            continue;
        }
        $custom[$id] = [
            'id' => $id,
            'date' => $date,
            'title' => $title,
            'subtitle' => cert_clean_text($item['subtitle'] ?? '', 120),
        ];
        if (count($custom) >= 60) {
            break;
        }
    }

    return [
        'version' => 1,
        'enabled' => (bool)($raw['enabled'] ?? $defaults['enabled'] ?? true),
        'country' => $country,
        'international' => (bool)($raw['international'] ?? true),
        'anniversary' => cert_valid_month_day($anniversary) ? $anniversary : '',
        'disabled' => array_values($disabled),
        'custom' => array_values($custom),
    ];
}

function cert_settings(bool $refresh = false): array
{
    static $settings = null;
    if ($settings === null || $refresh) {
        $file = cert_settings_file();
        $raw = is_file($file) ? json_decode((string)@file_get_contents($file), true) : [];
        $settings = cert_normalize_settings(is_array($raw) ? $raw : []);
    }
    return $settings;
}

function cert_enabled(): bool
{
    return cert_settings()['enabled'];
}

function cert_save_settings(array $settings): bool
{
    $file = cert_settings_file();
    $json = json_encode(
        cert_normalize_settings($settings),
        JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES
    );
    if ($json === false) {
        return false;
    }
    $tmp = @tempnam(dirname($file), '.settings-');
    if ($tmp === false || dirname($tmp) !== dirname($file)) {
        if (is_string($tmp)) {
            @unlink($tmp);
        }
        return false;
    }
    if (@file_put_contents($tmp, $json . "\n") === false || !@chmod($tmp, 0640) || !@rename($tmp, $file)) {
        @unlink($tmp);
        return false;
    }
    cert_settings(true);
    return true;
}

function cert_locale(): string
{
    $locale = (string)(cert_site()['locale']['default'] ?? 'pt-BR');
    return in_array($locale, ['pt-BR', 'en', 'es', 'fr', 'de', 'it'], true) ? $locale : 'en';
}
