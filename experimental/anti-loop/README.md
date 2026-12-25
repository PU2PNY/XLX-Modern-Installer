# XLX026 rapid repeated-TX loop guard — combined G3/NAT LAB candidate

Status: LAB implementation; not promoted to production.

## Evidence and diagnosis

The PROD journal for PY1MBY on module C / DMR contained 46 completed streams in the sampled 19:23–19:28 interval. A representative sequence was 5 s, 3 s, 3 s and 3 s with EOT-to-next-open gaps of 0 s, 0 s and 1 s. A sliding replay identified 13 overlapping four-stream windows. A separate later sequence whose fourth TX lasted 43 s is correctly not classified as four short TX.

The legacy detector only classified streams of approximately 1 s or less and used escalating strikes. It therefore missed the 3–9 s rapid PTT cycles.

## Rule implemented

- Identity: normalized callsign + logical module + protocol.
- Scope: modules A–D; module E and modules outside A–D are exempt.
- Four consecutive completed streams, each duration <=10 s.
- Every EOT-to-next-open gap <=2 s.
- Total time from first open to fourth EOT <=45 s.
- After the fourth qualifying close, suppress only new TX headers for 300 s.
- Keep the reflector connection, keepalive and links online. Do not disconnect or affect other identities.
- Retries do not extend the penalty.
- EOT is captured using the monotonic clock before codec drain.
- The new detector is separate from the existing legacy short-stream strike logic, DMR TX Pause, TOT180 and 7 s Turn Guard. Those protections remain present and independent.
- Late-entry without a matching admitted open, mismatched owner and orphan close reset the sequence; they are not counted as another PTT.

## Manual ADMIN release and control page

The private /controle/?view=loops overlay lists callsign, module, protocol, reason, start time and remaining time. Release requires the existing authenticated admin session, CSRF token, admin password, confirmation and audit event. A root-only helper queues the exact callsign/module/protocol release; XLXD consumes it on that identity's next TX header and clears only that block, without daemon restart.

The public countdown snapshot remains compatible with the existing /api/status.php loop-pause reader. Detailed state is stored in /run/xlxd-tx-pause/loop-active-detail. The C++ test path is compile-time configurable so tests never write to the production runtime directory.

## Source profile and patch

The patch is based on the output of the existing versioned recipe:

    bash experimental/xombe/build-xlxd-g3-nat-v13-combined.sh /tmp/xlxd-g3-nat-v13

That recipe pins IK4NZD/XLXD-2.6.0 at a79a3bf8d883bd35911a34648d71e6980726b4e8 and applies the existing G3/NAT + XOMBE V13, DMR TX Pause, YSF keep-link and TOT180 changes. Its reproduced baseline SHA-256 is 6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f (1,725,632 bytes).

Apply the rapid-loop patch only after the combined recipe:

    git -C /tmp/xlxd-g3-nat-v13 apply experimental/anti-loop/patches/g3-nat-combined-rapid-loop.patch
    make -C /tmp/xlxd-g3-nat-v13/src clean
    make -C /tmp/xlxd-g3-nat-v13/src -j2

The patch applies cleanly to the combined profile and its resulting source files match the LAB worktree.

## Tests completed in isolated LAB

- Combined G3/NAT recipe: reproduced the documented baseline hash 6dd580b50efd47c84f7ca94d29602b3ac799e655e520c01277e17a79ba65283f.
- Combined profile plus rapid-loop patch: full make clean && make -j2 PASS.
- C++ rapid-loop test PASS: 3 TX do not block; fourth eligible TX blocks; module/protocol isolation; gap >2 s resets; TX >10 s resets; module E exemption; manual release consumed on next header; status snapshot removed after release.
- Existing TOT180 protocol regression PASS for DCS, YSF and DMR MMDVM after updating its fixture to move the rapid detector's monotonic open timestamp together with the synthetic stream age.
- Existing DMR TX Pause reflector regression PASS; the fixture compiles the gatekeeper with an isolated state directory.
- PHP lint PASS; admin wrapper bash -n PASS; helper py_compile and isolated status/release/invalid-callsign tests PASS.
- Real PROD journal replay: 46 PY1MBY streams; 13 overlapping windows match the rule.

The combined-profile candidate ELF SHA-256 is cc823bee390ed7a1cf12b3108ce582b6a349b6093a8c77317a83649acfbb73b8 (1,812,320 bytes).

These are SW/LAB results only. No RF audio, live DMR/YSF/D-Star protocol canary, browser visual validation, staging soak, restore test or production activation is claimed.

## Production gate — BLOCKED

The active PROD ELF remains SHA-256 a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8 (1,725,632 bytes; PID 1591068). The reproduced combined baseline (6dd580...) and the new candidate (cc823...) are different from the active PROD ELF. The exact source/build recipe for the Dec 23 production candidate has not been recovered.

Do not install the LAB binary or restart XLXD. Before promotion:
1. Recover/pin the exact source and compiler recipe for active PROD a4058ea0..., or obtain explicit approval for a separately controlled rebuild from the combined profile.
2. Rebase the patch on that exact source; do not replace newer production behavior by reverting to the Dec 8 baseline.
3. Run DMR MMDVM/DMR+, D-STAR DExtra/DPlus/DCS/G3, YSF native/peer, late-entry/SID, multi-TX, keepalive, TOT180, DMR TX Pause and Turn Guard regressions.
4. Validate the admin helper/UI in a disposable environment, including invalid session/CSRF/password, concurrent release and exact-identity behavior.
5. Create backup and verify restore; run ENV soak; canary only in an idle window; validate RF audio and all active protocols.
6. Update release status and changelog only after the relevant gates pass.

No production binary, configuration, panel file or service was changed by the LAB implementation. Temporary test status files created during an early exploratory run were removed; final production verification confirmed the active PID and ELF hash unchanged.
