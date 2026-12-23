# CORE-007 reconstruction validation status — 2026-12-23

## Confirmed
- Production active ELF: `87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea`.
- Preserved pre-Talker-Alias baseline: `786269c7312b51e490f3afc10f196c56493d6ff259497009e6222ffb76f7144f`.
- Baseline-to-active disassembly: five DMR MMDVM Talker Alias functions changed; 5,688 function bodies match.
- The G3/NAT + XOMBE, DMR pause, YSF keep-link, TOT180 and DMR/global burst source stack builds in Debian 12 and passes its DMR, burst, TOT180 and Wires-X regression tests.
- With the experimental G3/TOT YSF VW port, 198/202 production-specific function fingerprints matched. Four YSF VW functions differed from production.

## Current reconstruction adjustment
The four YSF VW differences point to the original native implementation in `feature/ysf-vw-native-lab-20261023`, not the later G3/TOT port candidate. The reconstruction script now applies the native patch after TOT180 and before the DMR/global burst patches, and runs the native VW transport test.

The first copy of the native patch had unprefixed blank lines and was rejected as malformed at line 27. The reconstruction copy has had those empty lines removed while preserving context lines. The DMR Talker Alias patch copy was similarly normalized after a malformed trailing blank line was found.

## Required next CI result
The Debian 12 workflow must demonstrate, in order:
1. Native YSF VW patch applies.
2. Baseline hash reproduces `786269...`.
3. DMR Talker Alias patch applies and active hash reproduces `87b46...`.
4. RTT patch applies, compiles and passes out-of-order/PID-wrap/cleanup tests.

Any mismatch remains a laboratory failure and blocks merge/deployment.

## Production boundary
No production file, configuration, service, PID or live protocol was changed. No RF/audio or soak validation has been claimed. Do not use WartyWallaby as staging without explicit confirmation; it is an active public XLXD host. The only safe next step is isolated CI/source reconstruction.
