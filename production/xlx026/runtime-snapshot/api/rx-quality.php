<?php
// Attach only an unambiguous reception sample from this transmission.
function xlx_rx_attach(array &$active, array $samples, float $now): void
{
    $matches = [];
    $uses = [];
    foreach ($active as $module => $tx) {
        $protocol = strtoupper((string)($tx['protocol'] ?? ''));
        $start = (int)($tx['started_at'] ?? 0);
        $sid = (int)($tx['stream_id'] ?? 0);
        $ip = (string)($tx['ip'] ?? '');
        $who = strtoupper(trim((string)($tx['callsign'] ?? '')));
        foreach ($samples as $index => $s) {
            if (!is_array($s) || $start <= 0 || abs($s['start'] - $start) > 2 ||
                $now - $s['seen'] > 3 || $s['seen'] > $now + 1 ||
                ($ip !== '' && $ip !== $s['ip'])) continue;
            $family = $s['family'];
            if ($family === 'YSF') {
                if (!preg_match('/YSF|C4FM/', $protocol) || $who !== $s['who'] || !$who) continue;
            } elseif ($family === 'DMR') {
                if (strpos($protocol,'DMR') === false || !$ip || !$sid || $sid !== $s['sid']) continue;
            } elseif ($family === 'DSTAR') {
                if (!preg_match('/D.?STAR|DSTR|DCS|DPLUS|DEXTRA|TERMINAL|G3/', $protocol) ||
                    !$sid || $sid !== $s['sid'] || !$who || $who !== $s['who']) continue;
            } else continue;
            $matches[$module][] = $index;
            $uses[$index] = ($uses[$index] ?? 0) + 1;
        }
    }
    foreach ($matches as $module => $ids) {
        if (count($ids) !== 1 || $uses[$ids[0]] !== 1) continue;
        $s = $samples[$ids[0]];
        $active[$module]['rx_quality'] = [
            'family' => $s['family'], 'received' => (int)$s['received'],
            'missing' => (int)$s['missing'], 'seen' => $s['seen']
        ];
        if ($s['family'] === 'YSF' && ($s['ysf_mode'] ?? '') === 'VW'
            && !empty($active[$module]['ip']) && isset($s['mode_header'])
            && abs((float)$s['mode_header'] - (int)$active[$module]['started_at']) <= 1.5) {
            $active[$module]['rx_quality']['ysf_mode'] = 'VW';
        }
    }
}

