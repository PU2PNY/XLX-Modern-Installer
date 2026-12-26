# XLX026 rapid repeated-TX loop guard — exact PROD source candidate

Status: LAB implementation; not yet promoted to production.

## PROD evidence and root cause

The PROD journal for PY1MBY on module C / DMR contained 46 completed streams in the sampled 19:23–19:28 interval. A representative sequence was 5 s, 3 s, 3 s and 3 s with EOT-to-next-open gaps of 0 s, 0 s and 1 s. A sliding replay identified 13 overlapping four-stream windows. A later sequence whose fourth TX lasted 43 s is correctly not classified as four short TX.

The legacy detector only classified streams of approximately 1 s or less and used escalating strikes. It therefore missed the 3–9 s rapid PTT cycles.

## Rule implemented

- Identity: normalized callsign + logical module + protocol.
- Scope: modules A–D; module E and modules outside A–D are exempt.
- Four consecutive completed streams, each duration <=10 s.
- Every EOT-to-next-open gap <=2 s.
- Total time from first open to fourth EOT <=45 s.
- After the fourth qualifying close, suppress only new TX headers for 300 s.
- Keep the reflector connection, keepalive and links online. Do not disconnect or affect other identities.
- Explicitly exempt PROTOCOL_XLX interlink peers; interlink traffic is neither counted nor blocked.
- Retries do not extend the penalty.
- EOT is captured using the monotonic clock before codec drain.
- Stream IDs are passed into the detector; duplicate SIDs in the recent sequence are ignored/reset, and a duplicated header for the currently open SID is counted once. Orphan/late-entry closes without a matching admitted open reset the sequence.
- Overlapping streams on the same module reset/skip detector accounting; they are forwarded normally and never counted as sequential PTTs.
- The new detector is a separate layer; it does not replace the legacy short-stream detector, DMR TX Pause, TOT180 or Turn Guard.
- Late-entry without a matching admitted open, mismatched owner and orphan close reset the sequence; they are not counted as another PTT.

## Reproduced active PROD source/build

The versioned recipe first produces the combined G3/NAT + XOMBE V13 + DMR TX Pause + YSF keep-link + TOT180 profile:

    bash experimental/xombe/build-xlxd-g3-nat-v13-combined.sh /tmp/xlxd-g3-nat-v13

That baseline reproduces SHA-256 6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f (1,725,632 bytes).

The active PROD ELF differs only by the YSF→DMR gain literal. ELF comparison found .text, .data, .dynsym, .dynstr and relocations identical; the only .rodata delta is float 1.0 versus 0.0 in CYsfProtocol::IsValidwirexPacket / AdjustAmbeGain. Applying production-profile-gain0.patch changes GAIN_YSF_TO_DMR from 10 to 0 and reproduces the active PROD ELF exactly:

    PATCH_DIR="$PWD/experimental/anti-loop/patches"
    git -C /tmp/xlxd-g3-nat-v13 apply "$PATCH_DIR/production-profile-gain0.patch"
    make -C /tmp/xlxd-g3-nat-v13/src clean
    make -C /tmp/xlxd-g3-nat-v13/src -j2

Verified active PROD SHA-256: a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8 (1,725,632 bytes). This preserves the current YSF→DMR gain of 0 dB.

Apply the rapid-loop patch only after that exact source reproduction:

    git -C /tmp/xlxd-g3-nat-v13 apply "$PATCH_DIR/g3-nat-active-profile-rapid-loop.patch"
    make -C /tmp/xlxd-g3-nat-v13/src clean
    make -C /tmp/xlxd-g3-nat-v13/src -j2

Both patches apply cleanly in sequence, and the resulting source files match the independently prepared candidate worktree.

## Manual ADMIN release and state isolation

The private /controle/?view=loops overlay lists callsign, module, protocol, reason, start time and remaining time. Release requires the existing authenticated admin session, CSRF token, admin password, confirmation and audit event. control-sudoers-loop-actions.patch adds only the two exact www-data sudo commands for status and release; it grants no general root shell. A root-only helper queues the exact callsign/module/protocol release; XLXD consumes it on that identity's next TX header and clears only that block, without daemon restart.

The rapid detector writes only /run/xlxd-tx-pause/rapid-loop-active and rapid-loop-active-detail. It never overwrites the existing loop-active file used by the legacy detector/DMR pause. C++ tests compile the gatekeeper with XLX_LOOP_STATE_DIR set to a temporary directory; test fixtures do not write to production /run.

## Tests completed in isolated LAB

- Combined profile recipe reproduced historical baseline SHA-256 6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f.
- Combined profile + GAIN_YSF_TO_DMR=0 reproduced the active PROD ELF exactly: a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8.
- Both versioned patches apply cleanly and reproduce the candidate source tree.
- Full make clean && make -j2 on exact active source + rapid-loop patch: PASS; candidate SHA-256 630e1ef30071c8612cef8b5b10aafe1d554e753fec4a6f1ca90f6ea107d99dae (1,812,320 bytes).
- C++ rapid-loop test: 3 TX do not block; fourth eligible TX blocks; MayTransmit denies the next DMR header; other module/protocol remain allowed; gap >2 s resets; TX >10 s resets; duplicate SID/duplicate header/late-entry and overlapping streams do not count; module E and PROTOCOL_XLX exemptions; manual release consumed on next header; rapid snapshot removed after release.
- Existing TOT180 protocol regression PASS for DCS, YSF and DMR MMDVM; its fixture synchronizes synthetic stream age with the rapid detector's monotonic open timestamp.
- Existing DMR TX Pause reflector regression PASS; its fixture compiles the gatekeeper with an isolated rapid-state directory.
- PHP lint PASS; minimal control-index patch applies cleanly to the exact PROD page and preserves the existing page; wrapper patch applies cleanly and bash -n PASS; helper py_compile and isolated status/release/invalid-callsign tests PASS.
- Real PROD journal replay: 46 PY1MBY streams; 13 overlapping windows match the rule.

These are SW/LAB results only. No RF audio, live protocol canary, browser visual validation or production activation is claimed.

## Staging compatibility and production gate

The available WartyWallaby staging host is not a drop-in target for this profile: it runs XLX999 with a 923,256-byte older XLXD and legacy AMBEd (not the production XOMBE V13 runtime). Do not replace its core/transcoder merely to force this test.

The exact active PROD source/build has now been recovered, but promotion still requires:
1. Verify final candidate build hash and source chain in the release record.
2. Backup current PROD binary, config, units, panel/helper files and runtime state; verify restore to a separate temporary location.
3. Validate admin helper/UI in a disposable environment, including invalid session/CSRF/password, concurrent release and exact-identity behavior.
4. Perform DMR MMDVM/DMR+, D-STAR DExtra/DPlus/DCS/G3, YSF native/peer, late-entry/SID, multi-TX, keepalive, TOT180, DMR TX Pause and Turn Guard regressions.
5. Use a compatible XOMBE V13 staging instance or a controlled production canary in an idle window; validate RF audio and all active protocols.
6. Roll back immediately if audio, protocol admission, keepalive, link stability or the panel regresses.
7. Update release status and changelog only after the relevant gates pass.

No production binary, configuration, panel file or service has been changed by the LAB implementation. Final PROD verification must continue to confirm the active PID and ELF hash before promotion.
