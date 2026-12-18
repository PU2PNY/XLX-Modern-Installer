<?php
declare(strict_types=1);
require_once __DIR__ . '/../dashboard/api/common.php';

function expect_true(bool $condition, string $message): void {
    if (!$condition) {
        fwrite(STDERR, "[FAIL] ".$message."\n");
        exit(1);
    }
}

$ts = 1766087422;
$gatewayIndex = [
    'PY4RWC|C' => [
        ['callsign'=>'PY1RCM','gateway'=>'PY4RWC','gateway_suffix'=>'B','module'=>'C','heard_at'=>$ts,'radio_suffix'=>'YSF'],
        ['callsign'=>'PY2AAA','gateway'=>'PY4RWC','gateway_suffix'=>'B','module'=>'C','heard_at'=>$ts,'radio_suffix'=>'YSF'],
    ],
    'PU1MAV|C' => [
        ['callsign'=>'PU1MAV','gateway'=>'PU1MAV','gateway_suffix'=>'','module'=>'C','heard_at'=>$ts,'radio_suffix'=>'DMR'],
    ],
];

$operatorIndex = xlxmodern_station_operator_index($gatewayIndex);
$match = xlxmodern_find_stream_station_by_operator($operatorIndex, 'PY1RCM', 'C', $ts, 'C4FM/YSF', 'PY4RWC', 'B');
expect_true(is_array($match), 'operator PY1RCM must resolve to its unique STATION record');
expect_true(($match['gateway'] ?? '') === 'PY4RWC', 'gateway must remain PY4RWC, not operator PY1RCM');
expect_true(($match['gateway_suffix'] ?? '') === 'B', 'gateway suffix B must be preserved');
expect_true(($match['radio_suffix'] ?? '') === 'YSF', 'protocol suffix YSF must be preserved');
expect_true(
    xlxmodern_find_stream_station_by_operator($operatorIndex, 'PY1RCM', 'C', $ts, 'C4FM/YSF', 'PY8RWC', 'A') === null,
    'observed Via gateway mismatch must not match another STATION record'
);
expect_true(
    xlxmodern_find_stream_station_by_operator($operatorIndex, 'PY1RCM', 'C', $ts, 'C4FM/YSF', 'PY4RWC', 'A') === null,
    'observed Via suffix mismatch must not match'
);

$sameGateway = xlxmodern_find_stream_station_by_operator($operatorIndex, 'PU1MAV', 'C', $ts, 'DMR');
expect_true(is_array($sameGateway) && ($sameGateway['gateway'] ?? '') === 'PU1MAV', 'same-call repeater/operator identity must remain valid');
expect_true(
    xlxmodern_find_stream_station_by_operator($operatorIndex, 'PY1RCM', 'D', $ts, 'C4FM/YSF') === null,
    'wrong module must not match'
);
expect_true(
    xlxmodern_find_stream_station_by_operator($operatorIndex, 'PY1RCM', 'C', $ts, 'DMR') === null,
    'protocol suffix mismatch must not match'
);
expect_true(
    xlxmodern_find_stream_station_by_operator($operatorIndex, 'PY1RCM', 'C', $ts + 3, 'C4FM/YSF') === null,
    'STATION record outside the two-second window must not match'
);
expect_true(
    xlxmodern_find_stream_station_by_operator($operatorIndex, 'PY9XXX', 'C', $ts, 'C4FM/YSF') === null,
    'unknown operator must not inherit another station gateway'
);

$ambiguousGatewayIndex = $gatewayIndex;
$ambiguousGatewayIndex['PY8RWC|C'][] = [
    'callsign'=>'PY1RCM','gateway'=>'PY8RWC','gateway_suffix'=>'A',
    'module'=>'C','heard_at'=>$ts,'radio_suffix'=>'YSF'
];
$ambiguousIndex = xlxmodern_station_operator_index($ambiguousGatewayIndex);
expect_true(
    xlxmodern_find_stream_station_by_operator($ambiguousIndex, 'PY1RCM', 'C', $ts, 'C4FM/YSF') === null,
    'two equally fresh gateways for the same operator must be rejected as ambiguous'
);

echo "[PASS] LIVE-028 operator/gateway matching: exact call, module, protocol, time window, suffix and ambiguity\n";
