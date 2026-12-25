# XLX026 rapid repeated-TX loop guard — LAB candidate

Status: LAB implementation; not promoted to production.

## Evidence and diagnosis

Production journal analysis for PY1MBY on module C / DMR found 46 completed streams in the sampled interval. A representative sequence contained 5 s, 3 s, 3 s and 3 s transmissions with EOT-to-next-open gaps of 0 s, 0 s and 1 s. Across the full replay, the proposed sliding rule identified 13 overlapping four-stream windows. A later sample with a 43 s fourth TX is not classified as a four-short-TX loop.

The old XLXD detector only counted streams under approximately 1 s (LOOP_DETECT_SHORT_FRAMES=50) and required repeated strikes before the 300 s penalty. It therefore missed 3–9 s PTT cycles.

## Rule in this candidate

- Identity: normalized callsign + logical module + protocol.
- Scope: modules A–D; module E and modules outside A–D are exempt.
- Four consecutive completed streams, each duration <=10 s.
- Every EOT-to-next-open gap <=2 s.
- Entire sequence from first open to fourth EOT <=45 s.
- On the fourth qualifying close: suppress new TX headers for 300 s.
- Keep the reflector session/keepalive/link online; do not disconnect.
- Retries do not extend the penalty.
- The EOT timestamp is captured before codec drain, so audio queue draining does not inflate TX duration.
- Existing TOT180 and 7 s Turn Guard remain separate.

## Manual release prototype

The private /controle/?view=loops overlay lists active callsign/module/protocol blocks. Release requires the existing authenticated admin session, CSRF token, admin password, confirmation checkbox and audit event. The helper writes a root-only release request. XLXD consumes the exact request at the station's next header, clears only that callsign/module/protocol block and republishes the status files without a daemon restart.

The public countdown snapshot remains compatible with the existing /api/status.php loop-pause reader. Detailed status is kept in /run/xlxd-tx-pause/loop-active-detail.

## Source base and patch

- Upstream source base: IK4NZD/XLXD-2.6.0 commit a79a3bf8d883bd35911a34648d71e6980726b4e8.
- The patch includes the local gatekeeper adjustments needed to keep the link online and exempt module E.
- src/main.h was intentionally excluded because the local working tree contains unrelated production customizations.
- The patch is an experimental source patch, not a claim that the active production ELF was reproduced.

Apply only to a clean checkout at the exact source base. Review every hunk before use.

Apply the core patch in a disposable checkout only:

```bash
git checkout a79a3bf8d883bd35911a34648d71e6980726b4e8
git apply experimental/anti-loop/patches/ik4nzd-xlxd-a79a3bf8-rapid-loop.patch
cd src
make clean
make -j2
```

The C++ test expects an isolated writable state directory and the macro XLX_LOOP_TEST_STATE_DIR:

```bash
mkdir -p /tmp/xlx-loop-test
g++ -std=c++11 -pthread -I src -D'XLX_LOOP_TEST_STATE_DIR="/tmp/xlx-loop-test"' \
  experimental/anti-loop/tests/anti_loop_cpp_test.cpp \
  $(find src -maxdepth 1 -name '*.o' ! -name 'main.o' -print) \
  -o /tmp/anti_loop_cpp_test
/tmp/anti_loop_cpp_test
python3 experimental/anti-loop/tests/test_loop_helper.py
```

The admin overlays are separate: review/apply control-index-loop-ui.patch to the private control page, control-helper-loop-actions.patch to the restricted helper, and install the helper script as root-owned mode 0755 at /usr/local/sbin/xlx026-loop-block-helper.py. These are not part of the XLXD source patch and must be tested in a disposable admin environment first.


## Tests completed in isolated LAB

- Full make clean && make -j2: PASS after EOT-time refinement.
- C++ state test: PASS for 3 TX not blocked; 4th qualifying TX blocked; module/protocol isolation; gap >2 s resets; TX >10 s resets; module E exemption; manual release consumed on next header; status snapshot removed after release.
- PHP php -l: PASS.
- Admin wrapper bash -n: PASS.
- Helper python3 -m py_compile: PASS.
- Helper isolated status/release/invalid-callsign tests: PASS.
- Journal replay: 46 PY1MBY streams; 13 overlapping windows match the rule.

These are SW/LAB results only. No RF audio, DMR/YSF/D-Star live protocol test, staging soak, browser visual test, restore test, or production canary is claimed.

## Production gate — BLOCKED

The active production ELF is SHA-256 a4058ea0d87bff59f680d6b527a7e4b10edce17e5cb768537a024dac772a4cc8, size 1,725,632 bytes. The final LAB build is a different artifact (recorded in the issue/Release Status); the available source tree is commit a79a3bf8... plus local modifications and does not reproduce the active ELF. Do not install the LAB binary or restart XLXD on this basis.

Required before promotion:
1. Recover/pin the exact source/build recipe for the active ELF, or explicitly approve a separately controlled core rebuild.
2. Rebase/review the patch against that exact source.
3. Add integration tests for DMR MMDVM/DMR+, D-STAR DExtra/DPlus/DCS/G3 and YSF native/peer paths; late-entry/SID deduplication; multi-TX; protocol/module isolation; TOT180; Turn Guard; keepalive; and no disconnect.
4. Validate the admin helper/UI in a disposable environment, including CSRF/session/password failures, duplicate requests and concurrent release.
5. Backup and verify restore; canary only in an idle window; validate actual RF/audio and all protocols.
6. Update release status and changelog only after the corresponding gates pass.

No production files or services were changed by this LAB work.
