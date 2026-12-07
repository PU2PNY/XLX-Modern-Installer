# XOMBE V13 handshake repair — 2026-12-07

## Incident
A rebuild of XLXD for the YSF pause change used the pinned upstream base `ik4nzd/XLXD-2.6.0@a79a3bf8d883bd35911a34648d71e6980726b4e8` without reapplying the XLX026 G3-NAT/XOMBE V13 profile patch and DMR TX pause patch. The resulting binary used the 10-module/12-protocol upstream profile and emitted a 19-byte `AMBEDOS` open request. The installed XOMBE V13 endpoint expects the legacy 17-byte request, so XLXD logged `ambed openstream timeout` and fell back to same-mode-only operation.

## Repair
Rebuilt XLXD from the pinned base with the following ordered patches:
1. `experimental/xombe/xlxd-g3-nat-xombe-v13.patch`
2. `experimental/dmr-tx-pause/core.patch` and `txpause.h`
3. `experimental/xombe/ysf-loop-pause-keep-link.patch`

The resulting profile retains five modules and nine registered protocols; M17/NXDN/P25 remain disabled. The DMR five-minute pause and YSF keep-link pause remain present. XOMBE itself was not rebuilt, replaced or restarted.

## Evidence
- SW: candidate XLXD SHA-256 `35a80151e14bf1d38dfdf1b783a4ff352c7c7340ac4ebe5b560d191cc9637cc6`.
- SW: direct C++ test asserts 17-byte legacy AMBEDOS request and conditional 19-byte multi-codec request; PASS.
- SW: DMR reflector admission/pause regression test; PASS.
- PROD: XLXD PID changed `372854 → 455636`; binary hash matches candidate.
- PROD: 13/13 expected UDP ports; `Transcoder connected at 127.0.0.1`.
- PROD: real AMBED streams opened for YSF and DMR on dynamic ports 10188–10195; no post-deploy `ambed openstream timeout` observed in the inspected window.
- PROD: post-reconnect API snapshot 101 stations (51 DMR, 31 C4FM/YSF, 18 D-STAR/DCS, 1 DP).
- PROD: XOMBE PID `2356478` and SHA-256 `5675b6c11264b9c1edc5c58097f88acce2c8935f0e956ae4a302a060e2975f48` unchanged.
- HW: radio speaker/audio quality across protocols remains pending operator listening validation.

A root-only backup and a V13+DMR-pause fallback were retained on the production host. Private backups, raw logs and credentials are not included here.


## Versionamento
Branch `fix/xombe-v13-handshake-20261207`; PR #129 aberto e não mesclado. O branch `main` permaneceu inalterado.
