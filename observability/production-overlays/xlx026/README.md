# XLX026 production overlays

These files are XLX026-specific runtime overlays, separate from generic Debian 12 installer defaults.

## Identity health monitor

health-monitor-identity.patch applies only to the production-specific /opt/xlx026_health_monitor/health_monitor.py tree. A gateway mismatch remains unsafe unless either the source is an XLXD STATION record, or the API carries both origin_match=exata and identity_evidence=xlxd-log+xml-connection.

The patch changes only the health monitor proof classification. It does not change public identity selection or the dashboard API.

## Production regression self-test

regression-self-test probes the deployed XLX026 units, including xlx-softambe.service and the deployed DMR/YSF monitors. It does not probe the intentionally disabled legacy xlx-unified-voice.service.

It does not start, stop, or restart radio services. SoftAMBE remains an optional check and reports WARN only if inactive.

## Deployment boundary

Deploy only after backing up exact target files, verifying hashes, linting and comparing against this overlay. The health monitor may be restarted to load its updated Python code; no XLXD, protocol, audio, transcoder or web-stack restart is required.
