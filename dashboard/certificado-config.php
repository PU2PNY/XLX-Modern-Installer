<?php
declare(strict_types=1);

/*
 * {{REFLECTOR_NAME}} — certificate campaign engine.
 *
 * The server decides which certificate is valid from the local date. Dates and
 * titles live in lib/certificate-calendars.json; the operator's choices live in
 * the settings file edited from the private Admin.
 */

require_once __DIR__ . '/lib/certificate-settings.php';

const CERT_REFLECTOR = '{{REFLECTOR_NAME}}';
const CERT_SLUG_TAG = 'xlx-modern';

function cert_timezone(): DateTimeZone
{
    static $tz = null;
    if ($tz === null) {
        try {
            $tz = new DateTimeZone((string)(cert_site()['timezone'] ?? date_default_timezone_get()));
        } catch (Throwable) {
            $tz = new DateTimeZone('UTC');
        }
    }
    return $tz;
}

function cert_easter_sunday(int $year): DateTimeImmutable
{
    // Gregorian Meeus/Jones/Butcher algorithm; avoids the PHP calendar extension.
    $a = $year % 19;
    $b = intdiv($year, 100);
    $c = $year % 100;
    $h = (19 * $a + $b - intdiv($b, 4) - intdiv($b - intdiv($b + 8, 25) + 1, 3) + 15) % 30;
    $l = (32 + 2 * ($b % 4) + 2 * intdiv($c, 4) - $h - $c % 4) % 7;
    $m = intdiv($a + 11 * $h + 22 * $l, 451);
    $n = $h + $l - 7 * $m + 114;
    return new DateTimeImmutable(
        sprintf('%04d-%02d-%02d 00:00:00', $year, intdiv($n, 31), $n % 31 + 1),
        cert_timezone()
    );
}

/** Rules: "MM-DD", "easter+N", "easter-N", "nth:month:isoWeekday:n" (n=-1 is the last one). */
function cert_rule_date(string $rule, int $year): ?DateTimeImmutable
{
    if (preg_match('/^(\d{2})-(\d{2})$/D', $rule, $m)) {
        return checkdate((int)$m[1], (int)$m[2], $year)
            ? new DateTimeImmutable("$year-$rule 00:00:00", cert_timezone())
            : null; // 29 February outside leap years
    }
    if (preg_match('/^easter([+-]\d{1,3})$/D', $rule, $m)) {
        return cert_easter_sunday($year)->modify($m[1] . ' days');
    }
    if (preg_match('/^nth:(\d{1,2}):([1-7]):(-1|[1-5])$/D', $rule, $m)) {
        $first = new DateTimeImmutable(sprintf('%04d-%02d-01 00:00:00', $year, (int)$m[1]), cert_timezone());
        if ((int)$m[3] === -1) {
            $last = $first->modify('last day of this month');
            return $last->modify('-' . (((int)$last->format('N') - (int)$m[2] + 7) % 7) . ' days');
        }
        $offset = ((int)$m[2] - (int)$first->format('N') + 7) % 7 + ((int)$m[3] - 1) * 7;
        $date = $first->modify("+$offset days");
        return $date->format('n') === $first->format('n') ? $date : null;
    }
    throw new InvalidArgumentException('Invalid certificate calendar rule: ' . $rule);
}

function cert_text(string|array $text, array $vars = []): string
{
    if (is_string($text)) {
        $text = cert_calendars()['subtitles'][$text] ?? ['en' => $text];
    }
    $value = (string)($text[cert_locale()] ?? $text['en'] ?? reset($text));
    return strtr($value, ['{R}' => CERT_REFLECTOR] + $vars);
}

function cert_format_date(DateTimeImmutable $date, bool $year = true): string
{
    return $date->format(match (cert_locale()) {
        'en' => $year ? 'j M Y' : 'j M',
        'de' => $year ? 'd.m.Y' : 'd.m.',
        default => $year ? 'd/m/Y' : 'd/m',
    });
}

/** Every date the operator can switch on or off, before the per-date choice is applied. */
function cert_calendar_entries(array $settings): array
{
    $data = cert_calendars();
    $entries = $settings['international'] ? $data['international'] : [];
    array_push($entries, ...$data['countries'][$settings['country']]['dates']);
    return $entries;
}

function cert_build_campaign(array $entry, int $year): ?array
{
    $date = cert_rule_date((string)$entry['rule'], $year);
    if ($date === null) {
        return null;
    }
    $start = $date->modify('-' . (int)($entry['before'] ?? 0) . ' days');
    $end = $date->modify('+' . (int)($entry['after'] ?? 0) . ' days')->setTime(23, 59, 59);
    return [
        'slug' => str_replace('{S}', CERT_SLUG_TAG, (string)$entry['slug']) . '-' . $year,
        'title' => cert_text($entry['title']) . ' ' . $year,
        'subtitle' => cert_text($entry['subtitle'], ['{D}' => cert_format_date($date, false)]),
        'start' => $start,
        'end' => $end,
        'theme' => (string)$entry['theme'],
        'priority' => (int)$entry['priority'],
        'special' => true,
    ];
}

function cert_campaigns(DateTimeImmutable $now, ?array $settings = null): array
{
    $settings ??= cert_settings();
    $entries = array_filter(
        cert_calendar_entries($settings),
        static fn(array $entry): bool => !in_array($entry['slug'], $settings['disabled'], true)
    );
    if ($settings['anniversary'] !== '') {
        $entries[] = ['rule' => $settings['anniversary']] + cert_calendars()['anniversary'];
    }
    foreach ($settings['custom'] as $item) {
        $entries[] = [
            'slug' => 'custom-' . $item['id'],
            'rule' => $item['date'],
            'theme' => 'personalizada',
            'priority' => 175,
            'title' => ['en' => $item['title']],
            'subtitle' => $item['subtitle'] !== '' ? ['en' => $item['subtitle']] : 'special',
        ];
    }

    // The neighbouring years cover campaigns whose window crosses 31 December.
    $campaigns = [];
    $year = (int)$now->setTimezone(cert_timezone())->format('Y');
    foreach ([$year, $year - 1, $year + 1] as $candidate) {
        foreach ($entries as $entry) {
            $campaign = cert_build_campaign($entry, $candidate);
            if ($campaign !== null) {
                $campaigns[] = $campaign;
            }
        }
    }
    return $campaigns;
}

function cert_default_campaign(DateTimeImmutable $now): array
{
    $standard = cert_calendars()['standard'];
    return [
        'slug' => 'participacao-' . $now->format('Y-m-d'),
        'title' => cert_text($standard['title']),
        'subtitle' => cert_text($standard['subtitle']),
        'start' => $now->setTime(0, 0, 0),
        'end' => $now->setTime(23, 59, 59),
        'theme' => 'padrao',
        'priority' => 0,
        'special' => false,
    ];
}

function cert_current_campaign(?DateTimeImmutable $now = null, ?array $settings = null): array
{
    $now = ($now ?? new DateTimeImmutable('now'))->setTimezone(cert_timezone());
    $best = null;
    foreach (cert_campaigns($now, $settings) as $campaign) {
        if ($now < $campaign['start'] || $now->getTimestamp() > $campaign['end']->getTimestamp()) {
            continue;
        }
        if ($best === null || $campaign['priority'] > $best['priority']) {
            $best = $campaign;
        }
    }
    return $best ?? cert_default_campaign($now);
}

function cert_public_campaign(array $campaign): array
{
    $from = cert_format_date($campaign['start']);
    $to = cert_format_date($campaign['end']);
    return [
        'id' => $campaign['slug'],
        'title' => $campaign['title'],
        'subtitle' => $campaign['subtitle'],
        'theme' => $campaign['theme'],
        'special' => $campaign['special'],
        'start' => $campaign['start']->format(DateTimeInterface::ATOM),
        'end' => $campaign['end']->format(DateTimeInterface::ATOM),
        'period_label' => $from === $to ? $from : $from . (cert_locale() === 'pt-BR' ? ' a ' : ' – ') . $to,
    ];
}
