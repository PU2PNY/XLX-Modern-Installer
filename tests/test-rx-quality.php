<?php
require __DIR__.'/../dashboard/api/rx-quality.php';
$ts = microtime(true);
foreach (['YSF','DMR','DSTAR'] as $family) {
    $tx = ['protocol'=>$family,'started_at'=>(int)$ts,'callsign'=>'TEST','ip'=>'192.0.2.1','stream_id'=>7];
    $row = ['family'=>$family,'start'=>$ts,'seen'=>$ts,'received'=>10,'missing'=>1,
            'ip'=>$tx['ip'],'who'=>'TEST','sid'=>7];
    $active=['A'=>$tx]; xlx_rx_attach($active,[$row],$ts);
    assert($active['A']['rx_quality']['received'] === 10);
    $active=['A'=>$tx,'C'=>$tx]; xlx_rx_attach($active,[$row],$ts);
    assert(!isset($active['A']['rx_quality'],$active['C']['rx_quality']));
    $active=['A'=>$tx]; xlx_rx_attach($active,[$row,$row],$ts);
    assert(!isset($active['A']['rx_quality']));
    xlx_rx_attach($active,[$row],$ts+10); assert(!isset($active['A']['rx_quality']));
}
echo "OK matching, concurrent streams, ambiguous and stale samples\n";

