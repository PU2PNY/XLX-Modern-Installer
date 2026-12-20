<?php
$source=file_get_contents($argv[1]);
$start=strpos($source,'function xlx_presence_visual_calls(');
$end=strpos($source,'function xlx_presence_visual_snapshot(', $start);
if ($start===false || $end===false) throw new RuntimeException('missing functions');
eval(substr($source,$start,$end-$start));
$now=1000.0;
function check($protocol,$age,$expected,$stale=false,$shared=false) {
    global $now;
    $rows=[['protocol'=>$protocol,'ip'=>'192.0.2.1','callsign'=>'TEST1','suffix'=>'']];
    if ($shared) $rows[]=['protocol'=>$protocol,'ip'=>'192.0.2.1','callsign'=>'TEST2','suffix'=>''];
    $snap=['updated_at'=>$now-($stale?3:0),'started_at'=>$now-30,'seen'=>[$protocol.'|192.0.2.1'=>$now-$age]];
    $actual=in_array('TEST1',xlx_presence_visual_calls($rows,$snap,$now),true);
    if ($actual!==$expected) throw new RuntimeException("$protocol age $age failed");
}
check('DMR',10,true);check('DMR',15,true);check('DMR',15.1,false);
foreach(['D-STAR/DExtra','D-STAR/DPlus','D-STAR/DCS','C4FM/YSF','Icom G3','IMRS','XLX Interlink'] as $p) {check($p,8,true);check($p,8.1,false);}
check('DMR',40,true,true);check('DMR',40,true,false,true);check('Unknown',40,true);
echo "PASS: DMR 15s, other 8s, stale/ambiguous/unsupported fallback\n";
