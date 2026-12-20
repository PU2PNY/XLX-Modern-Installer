#!/usr/bin/env python3
"""Prepare XLX026's VW TX indicator overlay. No production files are written.

Requires the already deployed RX-quality collector and Rust Live Core V2.
Use a private staging directory, review diffs, build and test before promotion.
"""
import argparse
import hashlib
import pathlib

CHANGES = {
  "/opt/xlx-modern-transmission-analyzer/rx_quality.py": [
    [
      "import socket\n",
      "import socket\nimport select\nimport subprocess\n"
    ],
    [
      "def packet(port, p, ip, sport):",
      "class YsfModeDecoder:\n    \"\"\"Decode only FICH metadata via the existing local decoder; fail closed.\"\"\"\n    def __init__(self):\n        self.proc = None\n        self.retry_at = 0\n\n    def read(self, payload):\n        if time.monotonic() < self.retry_at:\n            return None\n        try:\n            if self.proc is None:\n                self.proc = subprocess.Popen(\n                    [\"/opt/xlx-ysf-data-monitor/ysf_decode\"],\n                    stdin=subprocess.PIPE, stdout=subprocess.PIPE,\n                    stderr=subprocess.DEVNULL, bufsize=0)\n            self.proc.stdin.write(payload.hex().encode() + b\"\\n\")\n            if not select.select([self.proc.stdout], [], [], .025)[0]:\n                raise TimeoutError(\"FICH decoder\")\n            line = self.proc.stdout.readline().decode(\"ascii\", \"ignore\")\n            if not line:\n                raise OSError(\"FICH decoder exited\")\n            if not line.startswith(\"OK \"):\n                return None\n            fields = dict(token.split(\"=\", 1) for token in line.split()[1:] if \"=\" in token)\n            return int(fields[\"FI\"]), int(fields[\"DT\"])\n        except (OSError, ValueError, KeyError):\n            if self.proc is not None:\n                self.proc.kill()\n                self.proc.wait()\n            self.proc = None\n            self.retry_at = time.monotonic() + 30\n            return None\n\n\ndef packet(port, p, ip, sport):"
    ],
    [
      "def __init__(self):\n        self.flows = {}",
      "def __init__(self, decoder=None):\n        self.flows = {}\n        self.decoder = decoder"
    ],
    [
      "        if kind == \"header\" or seq >= mod:\n",
      "        if family == \"YSF\" and self.decoder is not None:\n            mode = self.decoder.read(payload)\n            if mode:\n                fi, dt = mode\n                if fi == 0:\n                    flow.pop(\"mode_header\", None)\n                    if dt == 3:\n                        flow[\"mode_header\"] = now\n                    flow.pop(\"ysf_mode\", None)\n                elif fi == 1:\n                    if dt == 3 and \"mode_header\" in flow:\n                        flow[\"ysf_mode\"] = \"VW\"\n                    else:\n                        flow.pop(\"ysf_mode\", None)\n                elif fi == 2:\n                    flow.pop(\"ysf_mode\", None)\n                    flow.pop(\"mode_header\", None)\n            else:\n                flow.pop(\"ysf_mode\", None)\n        if kind == \"header\" or seq >= mod:\n"
    ],
    [
      "    receiver = Receiver()\n",
      "    receiver = Receiver(YsfModeDecoder())\n"
    ]
  ],
  "/opt/xlx026-live-core-v2/src/rx_quality.rs": [
    [
      "    seen: f64,\n",
      "    seen: f64,\n    #[serde(default, skip_serializing_if = \"Option::is_none\")]\n    ysf_mode: Option<String>,\n"
    ],
    [
      "    start: f64,\n",
      "    start: f64,\n    #[serde(default)]\n    mode_header: Option<f64>,\n"
    ],
    [
      "        let next=matches.get(module).filter(|i| uses[**i]==1).map(|i| samples[*i].quality.clone());",
      "        let next=matches.get(module).filter(|i| uses[**i]==1).map(|i| {\n            let sample = &samples[*i];\n            let mut q = sample.quality.clone();\n            if q.family != \"YSF\" || q.ysf_mode.as_deref() != Some(\"VW\")\n                || tx.ip.is_empty() || sample.mode_header.map_or(true, |t| (t - tx.started_at as f64).abs() > 1.5) {\n                q.ysf_mode = None;\n            }\n            q\n        });"
    ],
    [
      "missing:0,seen:100.0},",
      "missing:0,seen:100.0,ysf_mode:None},"
    ],
    [
      "start:90.2,ip:tx.ip.clone(),sid:7,who:\"TEST\".into()};",
      "start:90.2,ip:tx.ip.clone(),sid:7,who:\"TEST\".into(),mode_header:None};"
    ],
    [
      "    #[test]\n    fn reception_is_current_unique_and_protocol_specific()",
      "    #[test]\n    fn vw_is_current_and_exactly_correlated() {\n        let tx=Tx{started_at:90,stream_id:7,callsign:\"TEST\".into(),protocol:\"C4FM/DMR\".into(),\n            ip:\"192.0.2.1\".into(),..Default::default()};\n        let mut sample=Sample{quality:Quality{family:\"YSF\".into(),received:12,missing:0,seen:91.0,\n            ysf_mode:Some(\"VW\".into())}, start:90.2,ip:tx.ip.clone(),sid:0,who:\"TEST\".into(),mode_header:Some(90.2)};\n        let mut active=HashMap::from([(\"C\".into(),tx)]);\n        attach(&mut active,std::slice::from_ref(&sample),91.0);\n        assert_eq!(active[\"C\"].rx_quality.as_ref().unwrap().ysf_mode.as_deref(),Some(\"VW\"));\n        sample.mode_header=Some(85.0);\n        attach(&mut active,&[sample],91.0);\n        assert!(active[\"C\"].rx_quality.as_ref().unwrap().ysf_mode.is_none());\n    }\n    #[test]\n    fn reception_is_current_unique_and_protocol_specific()"
    ]
  ],
  "/var/www/html/xlxd/api/rx-quality.php": [
    [
      "        ];\n    }\n}",
      "        ];\n        if ($s['family'] === 'YSF' && ($s['ysf_mode'] ?? '') === 'VW'\n            && !empty($active[$module]['ip']) && isset($s['mode_header'])\n            && abs((float)$s['mode_header'] - (int)$active[$module]['started_at']) <= 1.5) {\n            $active[$module]['rx_quality']['ysf_mode'] = 'VW';\n        }\n    }\n}"
    ]
  ],
  "/var/www/html/xlxd/assets/app.js": [
    [
      "<span class=\"module-badge\">MÓDULO ${esc(m.module)} • ${esc(tx.protocol)}</span>",
      "<span class=\"module-badge\">MÓDULO ${esc(m.module)} • ${tx.rx_quality?.ysf_mode==='VW'?'C4FM/YSF · VW':esc(tx.protocol)}</span>"
    ],
    [
      "<span class=\"tx-v30-protocol-value tx-v30-protocol-value-v2\">${esc(tx.protocol)}</span>",
      "<span class=\"tx-v30-protocol-value tx-v30-protocol-value-v2\">${tx.rx_quality?.ysf_mode==='VW'?'C4FM/YSF · VW':esc(tx.protocol)}</span>"
    ],
    [
      "      tx.protocol||'',\n      tx.qrz||'',",
      "      tx.protocol||'',\n      tx.rx_quality?.ysf_mode||'',\n      tx.qrz||'',"
    ]
  ]
}
BASELINE = {
  "/opt/xlx026-live-core-v2/src/rx_quality.rs": "eaa9b3f44a9ce67bf623462bb393913148b06f968282da5afa5c64113a828951",
  "/var/www/html/xlxd/api/rx-quality.php": "3582696966411df916696c22da0815c5245166838cc9d53e488e570f71b17c83",
  "/var/www/html/xlxd/assets/app.js": "f5195132e9f17dd26849ed1ec00aadfbb442ba447b7569e1ab36b2a158f7133f",
  "/opt/xlx-modern-transmission-analyzer/rx_quality.py": "043160427d8e8ecdb9c0ca3794d4ec523c174f3603175248f5bcda8639731dfb"
}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage", type=pathlib.Path)
    args = parser.parse_args()
    prepared = {}
    for file, edits in CHANGES.items():
        p = pathlib.Path(file)
        data = p.read_bytes()
        if hashlib.sha256(data).hexdigest() != BASELINE[file]:
            raise SystemExit(f"Baseline drift: {file}")
        text = data.decode("utf-8")
        for before, after in edits:
            if text.count(before) != 1:
                raise SystemExit(f"Missing or repeated anchor: {file}")
            text = text.replace(before, after, 1)
        prepared[p.name] = text
    args.stage.mkdir(mode=0o700, parents=False, exist_ok=False)
    for name, text in prepared.items():
        (args.stage / name).write_text(text, encoding="utf-8")
    print("Prepared only:", args.stage)

if __name__ == "__main__":
    main()
