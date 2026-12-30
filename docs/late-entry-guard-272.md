# CORE-006 — XLXD 2.7.2 late-entry regression

Incident: #183. Apply the patch only to the recovered source matching the active binary SHA-256 `9fb6b6625e9ea2638dd0d37443c44f77f203e8eedda56cda1e28bccd1d81e5ed` (base commit `5428e412f15df6c4a3d6504069d94526f66ccd42` plus the reference host's local patches). A pristine upstream checkout is not proof of equivalence. The reference host has a copy of the source and built objects; do not silently replace the existing patch chain. The candidate binary SHA-256 is `f42169ae489ae71ebec6e2aad2a2024c6727d70c2622d2bd3be9544e4599702c`.

## Reproduction

In a disposable copied source/build tree, insert `tests/late-entry-guard-fixture.inc` after the successful `g_Reflector.Start()` in a test-only variant of main.cpp (before DSCP logging); add includes for cdextraclient.h, cdvheaderpacket.h, cpacketstream.h and undefine RUN_AS_DAEMON after includes. Link against baseline versus candidate creflector.o and all the original objects except main.o. Run each in a private network/mount/PID namespace with independent /var/log and /run guard state, isolated configuration and no external network. Never run the fixture on production sockets.

Baseline: collision=1, master=1, legitimate=1, promoted=1, reopened=1. Candidate: collision=0, master=0, legitimate=1, promoted=1, reopened=0. Repeat by replacing CDextraClient with CYsfClient, CDmrmmdvmClient or CG3Client (no fourth constructor argument); module E variant uses DExtra and changes module C to E. All four candidate variants passed. This is ENV verification of shared lifecycle, not an assertion of physical RF, end-to-end codecs or permanent absence of loops. Initial synthetic wire test did not reliably reproduce the incident.

## Rollback

Before any swap, back up the exact binary and configuration outside public Git, verify SHA-256 via restoration to a separate file, preserve mode/ownership, install atomically, restart only XLXD and confirm fixed configured listening ports, live process hash, and services. Do not compare ephemeral outbound UDP ports between restarts. If checks fail, restore the original executable atomically and restart. Keep history, audio gains, transcoder and panel untouched.


## CORE-007 follow-up: DCS duplicate aliases

The 20:02 local incident used two UDP sessions of the same DCS gateway. Packet metadata and in-memory AMBE fingerprints confirmed feedback from one port to the other. Apply `patches/xlxd-2.7.2-dcs-alias-guard.patch` on top of CORE-006, not pristine upstream. Build cdcsprotocol.cpp and cprotocols.cpp after the header change. Candidate SHA-256 `44baff677dfc8590d3cb117ac242e06ca14d2ae54d07d5f307cffdd8630e2bc6`.

Use `tests/dcs-alias-wire-test.py` only in a private network/mount/PID namespace with loopback address matching the isolated lab config, a foreground variant of main, and no external routes. Its synthetic three-client fixture intentionally shares one source address with different UDP ports and two duplicate identities. Baseline result `alias_echo=160 duplicate_egress=1 distinct_gateway=1`; candidate `alias_echo=0 duplicate_egress=0 distinct_gateway=1`. Verify these outputs and the start/close logs. This is a network regression, not HW or acoustic validation. Follow the same backup/restore and fixed-port gates as CORE-006. Production emergency voice filters were removed after deployment.
