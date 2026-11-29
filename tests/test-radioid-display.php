<?php
declare(strict_types=1);
require_once __DIR__ . '/../dashboard/api/user-directory.php';

$aliases = ['AA1OLD' => ['id' => '1234567', 'callsign' => 'AB1NEW']];
$station = ['protocol' => 'DMR', 'callsign' => 'AA1OLD', 'gateway' => 'XX1RPT', 'name' => 'Local'];
$updated = xlx_radioid_display($station, $aliases);
if ($updated['callsign'] !== 'AB1NEW' || $updated['network_callsign'] !== 'AA1OLD' ||
    $updated['gateway'] !== 'XX1RPT' || $updated['name'] !== 'Local') exit(1);
foreach ([['protocol' => 'D-STAR'], ['dmrid' => 7654321], ['callsign' => 'XX1ABC']] as $change) {
    $record = array_replace($station, $change);
    if (xlx_radioid_display($record, $aliases) !== $record) exit(2);
}
if (xlx_radioid_display($station, []) !== $station) exit(3);
echo "RadioID DMR display PASS\n";
