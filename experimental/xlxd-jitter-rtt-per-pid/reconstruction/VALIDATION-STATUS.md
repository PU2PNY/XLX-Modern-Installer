# CORE-007 reconstruction validation status — 2026-12-23

## Confirmed
- Production active ELF: `87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea`.
- Preserved pre-Talker-Alias baseline: `786269c7312b51e490f3afc10f196c56493d6ff259497009e6222ffb76f7144f`.
- Baseline-to-active disassembly: five DMR MMDVM Talker Alias functions changed; 5,688 function bodies match.
- The G3/NAT + XOMBE, DMR pause, YSF keep-link, TOT180 and DMR/global burst source stack builds in Debian 12 and passes its DMR, burst, TOT180 and Wires-X regression tests.
- With the experimental G3/TOT YSF VW port, 198/202 production-specific function fingerprints matched. Four YSF VW functions differed from production.

## Current reconstruction adjustment
The four YSF VW differences point to the original native implementation in `feature/ysf-vw-native-lab-20261023`, not the later G3/TOT port candidate. The reconstruction script now applies the native patch after TOT180 and before the DMR/global burst patches, and runs the native VW transport test.

The native VW patch targets the PP5PK source revision and still does not apply to the a79-based G3/TOT source profile after formatting normalization. The G3/TOT port candidate is therefore used for the laboratory build only; it is not production-equivalent. The DMR Talker Alias patch copy had its malformed trailing blank line normalized and now applies/builds, but one production-specific DMR constructor still differs.

## Required next CI result
The Debian 12 workflow must demonstrate, in order:
1. Native YSF VW patch applies.
2. Baseline hash reproduces `786269...`.
3. DMR Talker Alias patch applies and active hash reproduces `87b46...`.
4. RTT patch applies, compiles and passes out-of-order/PID-wrap/cleanup tests.

Any mismatch remains a laboratory failure and blocks merge/deployment.

## Production boundary
No production file, configuration, service, PID or live protocol was changed. No RF/audio or soak validation has been claimed. Do not use WartyWallaby as staging without explicit confirmation; it is an active public XLXD host. The only safe next step is isolated CI/source reconstruction.


## Latest CI result (2026-12-23)

- G3/NAT + XOMBE, DMR pause, DMR/global burst, TOT180, Wires-X and VW synthetic transport tests: PASS.
- Baseline candidate SHA-256 `113cc5e91a513ce044eb8570b265c0479c531e9c8f4f4789c14fe174593261cf`; expected `786269c7...`: mismatch.
- Baseline production-specific function fingerprints: 198/202 identical; four YSF VW methods differ.
- DMR Talker Alias candidate SHA-256 `8f68959a5c78421d92803f264f5efda1f187511c2c64e8d5abb07878e1435601`; expected active `87b46acb...`: mismatch.
- Active production-specific function fingerprints: 198/203 identical; four YSF VW methods plus `CDmrmmdvmStreamCacheItem::CDmrmmdvmStreamCacheItem()` differ.
- RTT candidate SHA-256 `425ec0a3d6b9bfd0e2c92f0217be8a680e68ce0f69977480457ab2ebcb4098c1`; compile and focused PID/out-of-order/PID-wrap/cleanup test PASS.
- Source reconstruction gate remains INCOMPLETE. No production file/service was changed; no RF/audio or soak test was performed.
