use super::{broadcast_state, AppState, Tx};
use serde::{Deserialize, Serialize};
use std::{collections::HashMap, time::{Duration, SystemTime, UNIX_EPOCH}};

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
pub(super) struct Quality {
    family: String,
    received: u64,
    missing: u64,
    seen: f64,
}

#[derive(Deserialize)]
struct Sample {
    #[serde(flatten)]
    quality: Quality,
    who: String,
    ip: String,
    sid: u64,
    start: f64,
}

impl Sample {
    fn matches(&self, tx: &Tx, now: f64) -> bool {
        let q = &self.quality;
        if tx.started_at <= 0 || (self.start - tx.started_at as f64).abs() > 2.0
            || !(-1.0..=3.0).contains(&(now - q.seen)) || q.received == 0
            || (!tx.ip.is_empty() && tx.ip != self.ip) { return false; }
        let proto = tx.protocol.to_uppercase();
        let call = !self.who.is_empty() && tx.callsign.eq_ignore_ascii_case(&self.who);
        let sid = self.sid != 0 && self.sid == tx.stream_id;
        match q.family.as_str() {
            "YSF" => call && (proto.contains("YSF") || proto.contains("C4FM")),
            "DMR" => sid && !tx.ip.is_empty() && proto.contains("DMR"),
            "DSTAR" => sid && call && ["D-STAR","DSTAR","DSTR","DCS","DPLUS","DEXTRA","TERMINAL","G3"]
                .iter().any(|p| proto.contains(p)),
            _ => false,
        }
    }
}

fn attach(active: &mut HashMap<String,Tx>, samples: &[Sample], now: f64) -> bool {
    let mut uses = vec![0; samples.len()];
    let mut matches = HashMap::new();
    for (module, tx) in active.iter() {
        let ids: Vec<_> = samples.iter().enumerate().filter(|(_,s)| s.matches(tx,now))
            .map(|(i,_)| {uses[i]+=1; i}).collect();
        if ids.len()==1 { matches.insert(module.clone(),ids[0]); }
    }
    let mut changed=false;
    for (module,tx) in active.iter_mut() {
        let next=matches.get(module).filter(|i| uses[**i]==1).map(|i| samples[*i].quality.clone());
        if tx.rx_quality != next {tx.rx_quality=next;changed=true;}
    }
    changed
}

pub(super) async fn watch(state: AppState) {
    loop {
        tokio::time::sleep(Duration::from_millis(250)).await;
        if state.snapshot.read().await.active.is_empty() {continue;}
        let rows: Vec<Sample> = std::fs::read("/run/xlx-rx-quality/active.json").ok()
            .and_then(|bytes| serde_json::from_slice(&bytes).ok()).unwrap_or_default();
        let now=SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default().as_secs_f64();
        let changed={let mut snap=state.snapshot.write().await;attach(&mut snap.active,&rows,now)};
        if changed {broadcast_state(&state).await;}
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn reception_is_current_unique_and_protocol_specific() {
        for (family,protocol) in [("YSF","C4FM/YSF"),("DMR","DMR"),("DSTAR","D-STAR/DCS")] {
            let tx=Tx{started_at:90,stream_id:7,callsign:"TEST".into(),protocol:protocol.into(),
                ip:"192.0.2.1".into(),..Default::default()};
            let s=Sample{quality:Quality{family:family.into(),received:12,missing:0,seen:100.0},
                start:90.2,ip:tx.ip.clone(),sid:7,who:"TEST".into()};
            let rows=[s]; let mut active=HashMap::from([("C".into(),tx.clone())]);
            assert!(attach(&mut active,&rows,100.0));assert!(!attach(&mut active,&rows,100.0));
            assert_eq!(active["C"].rx_quality.as_ref().unwrap().received,12);
            active.insert("D".into(),tx);assert!(attach(&mut active,&rows,100.0));
            assert!(active.values().all(|tx|tx.rx_quality.is_none()));
            active.remove("D");assert!(!attach(&mut active,&rows,105.0));
        }
    }
}

