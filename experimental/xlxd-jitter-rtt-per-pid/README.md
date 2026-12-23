# XLXD per-PID RTT sampling — laboratory only

**Status: experimental; not approved for production.**

## Finding

The current adaptive jitter implementation correlates AMBEd responses by their echoed 8-bit PID, but measures RTT using one stream-wide `m_StatsTimer`. Phase 3 resets that timer for every outgoing frame; Phase 1 reads it for whichever response arrives next. When multiple requests are in flight or responses arrive out of order, the measured RTT is not necessarily the RTT of the response PID.

This can contaminate the RTT sample window used by `RecomputeJitterTarget()`. It is a confirmed code-level measurement defect; it is **not yet proven to be the sole cause of all production overrun drops**.

## Production observations (read-only, 2026-12-23)

- Seven-day journal sample: 8,002 AMBEd stream summaries.
- 2,271 summaries reported at least one jitter-buffer overrun drop.
- 24,354 frames were counted as overrun drops.
- One short stream reported 120 drops from 167 sent frames, with a peak buffer occupancy of 135.
- These are production observations, not an audio-quality or RF validation.

## Proposed change

- Store the send timestamp by the exact PID immediately before sending the AMBEd UDP request.
- On response, calculate RTT only from the timestamp for the echoed PID.
- Remove the timestamp when the response is matched, when its packet is released/dropped, on late response, and when the stream closes.
- Keep the existing jitter limits, buffer cadence, codec routing, audio gains, protocols and overrun thresholds unchanged.

## Pinned source and laboratory build

- Source: `ik4nzd/XLXD-2.6.0`
- Base commit: `a79a3bf8d883bd35911a34648d71e6980726b4e8`
- Patch: `patches/xlxd-jitter-rtt-per-pid.patch`
- Run `bash build-lab.sh /tmp/xlxd-jitter-rtt-lab` as an unprivileged user on Debian 12. The script clones the pinned source, applies the patch, runs the focused regression test and compiles only. It does not install, start or restart services.

## Evidence and promotion gate

- SW: patch applies cleanly to the pinned commit; full `make -j2` completed successfully in an isolated source copy; focused PID/out-of-order-response model test passed.
- PROD: unchanged.
- HW/RF: not tested.
- The active production executable SHA-256 is `87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea`; its retained backup matches it. A build from the available working source tree produced `0d69b85f...`, and the isolated patched build produced `074e982f...`. The candidate binary retained with the 2026-12-21 integration backup is also different (`9caf0a96...`). Exact source-to-production-binary provenance remains unresolved.

**Do not promote this patch to production until the active binary's exact source/build provenance is reconciled, a separate staging test covers D-STAR/DMR/YSF and concurrent/out-of-order responses, and a verified rollback point is prepared.** This patch is not claimed to eliminate every jitter-buffer drop.


## Follow-up validation (2026-12-23)

- GitHub Actions on PR head `148a9df6db3e1d4c37eea2c27ac8976ac2423473`: 3/3 workflows PASS — Debian 12 runtime gate, XLX Modern Installer CI, Stream identity regression. Compare against `main`: 13 commits ahead, 0 behind.
- Focused host-side SW tests PASS: per-PID/out-of-order/PID-wrap/cleanup regression; softAMBE lab-only contract; TX turn guard; Helix shadow monitor; Helix PCM fallback; Helix PCM total deadline.
- The full repository `tests/run-all.sh` manual run exceeded its 180-second wrapper timeout. It is recorded as TIMEOUT/INCOMPLETE, not as a test failure. CI's regression workflow completed successfully.
- Active binary metadata: SHA-256 `87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea`, ELF Build ID `8756ae36e4420e7b6b4483c993353a75de9f4b13`, GCC 12.2.0. The exact same binary is retained in the 2026-12-21 DMR_AUTH backup.
- The 2026-12-07 source/build record corresponds to a different executable (`0d69b85f...`, Build ID `139c1510...`). The 2026-12-21 DMR_AUTH backup's candidate is also different (`9caf0a96...`, Build ID `5a529964...`). Its backup contains no matching source snapshot or reproducible build manifest. Therefore exact source-to-active-binary provenance remains unresolved.
- Disassembly of the active `CCodecStream::Task()` contains two calls to `CTimePoint::DurationSinceNow()`; the patched laboratory build contains one. This is consistent with the old RTT timer plus the separate timeout timer in the inspected source, but it does not establish the full source revision.
- No production files were changed; XLXD and softAMBE remain active with their original PIDs and executable hash.


### Component provenance reconciliation (2026-12-23)

- Compared the complete demangled disassembly of the active `/xlxd/xlxd` against a clean unpatched build of `ik4nzd/XLXD-2.6.0@a79a3bf8d883bd35911a34648d71e6980726b4e8`.
- All 30 `CCodecStream::*` methods match exactly after normalizing relocation addresses (30/30 identical). In particular, `CCodecStream::Task()` has 997 identical normalized instructions and retains the shared-timer RTT path.
- This reconciles the source basis for the class touched by the patch. It does **not** reconcile the entire XLXD executable: the whole binaries differ in many other protocol, DMR and stream functions, and the active build's complete source/flags remain unavailable.
- Do not replace the complete production executable with the lab build from upstream a79; doing so would risk reverting unrelated DMR/YSF, stream and protocol changes. A production-safe promotion still requires recovering/reconstructing the exact full source/build for the active executable, or a separately reviewed method to integrate the class change without replacing unrelated code.


### Final reproducibility gate (2026-12-23)

- Corrected the patch file's missing final newline; GitHub now stores it with the newline and `git apply --check` accepts it.
- Executed the documented `build-lab.sh` from a fresh clone of the PR branch as an unprivileged user. The script cloned pinned upstream source, checked out the exact commit, applied the patch, ran the focused test, completed the full XLXD build and exited 0.
- Final laboratory binary SHA-256: `074e982f1c380a59aef77e573347614b0ee01c37f51aab7204d00ae53c135080` (1,883,432 bytes).
- Final patch head CI: 3/3 PASS — Debian 12 runtime gate, XLX Modern Installer CI, Stream identity regression.
- The earlier manual `tests/run-all.sh` timeout remains INCOMPLETE; it is not converted into PASS or FAIL.
- This remains a laboratory artifact only. No service, production executable, configuration or live protocol was changed.


### Source provenance follow-up (2026-12-23)

- The active production ELF SHA-256 `87b46acb678fa9c7c314d72ffa046782c8fe624cc569ec6bd4877975e52329ea` is byte-for-byte the retained DMR_TA_TX candidate. Compared with its preserved baseline ELF `786269c7312b51e490f3afc10f196c56493d6ff259497009e6222ffb76f7144f`, normalized disassembly shows 5 changed functions only; 5,688 function bodies match. All five changes are the documented DMR MMDVM Talker Alias implementation (`HandleQueue`, `EncodeEmbeddedLC`, stream-cache constructor and associated encode/helper symbols). This identifies the production binary's final delta over that preserved baseline.
- The available `/usr/src/xlxd` checkout is detached at `ik4nzd/XLXD-2.6.0@a79a3bf8d883bd35911a34648d71e6980726b4e8`, with only local modifications in `src/cgatekeeper.cpp` and `src/main.h`. A clean lab rebuild of this tree plus the RTT patch produced SHA-256 `eed091c37960f1701d906e4a99bc574c58e6f185d4d5b096be27492da139edfc`, not the production ELF. It is not a safe replacement.
- The preserved baseline ELF `786269...` also differs materially from a clean a79 build (157 shared function bodies differ; 537 symbols are baseline-only and 594 upstream-only). Therefore a79 is not a complete source reconstruction of the production baseline. The exact source tree/build recipe that generated baseline `786269...` remains unresolved.
- The manually launched full `tests/run-all.sh` run was stopped after 224.33 s to avoid sustained CPU contention with the isolated rebuild on the live VPS. All output before termination was successful, but the full suite is INCOMPLETE, not PASS or FAIL. Final GitHub Actions for the prior PR head completed 3/3 PASS.
- PROD remains unchanged: `xlxd.service` PID 667317 and `xlx-softambe.service` PID 2356478 remain active with `NRestarts=0`; active ELF SHA remains `87b46acb...`. No installation, service restart or live protocol test occurred.
- Promotion remains blocked until the exact source/build recipe for baseline `786269...` is recovered, the RTT patch is integrated without losing any existing features, and independent staging protocol/soak/rollback gates pass.
