<?php
// Exercise the actual candidate guard, isolated from live.php side effects.
$source = file_get_contents($argv[1] ?? __DIR__ . '/../dashboard/api/live.php');
$start = strpos($source, '        $vuStartSecond = (int)($vuTx');
if ($start === false) throw new RuntimeException('Missing current-TX VU guard');
$end = strpos($source, "\n\n        if (", $start);
if ($end === false) throw new RuntimeException('Missing guard end');
$guard = substr($source, $start, $end - $start);
eval('function acceptsVu($vuTx, $candidateData) { foreach ([1] as $unused) {' . $guard . ' return true; } return false; }');
$cases = [[100,99999,false],[100,100000,false],[100,100999,false],[100,101000,true],[100,101001,true],[0,101001,false]];
foreach ($cases as [$startSecond,$ts,$expected]) {
    if (acceptsVu(['started_at'=>$startSecond], ['ts_ms'=>$ts]) !== $expected) {
        throw new RuntimeException("Unexpected VU attribution: $startSecond / $ts");
    }
}
if (acceptsVu(['started_at'=>100], null)) throw new RuntimeException('Missing sample accepted');
echo "Current TX VU sample attribution: 7/7 PASS\n";
