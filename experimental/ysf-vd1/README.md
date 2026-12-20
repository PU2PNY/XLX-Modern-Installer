# Native YSF VD1 experimental — 2026-12-20

Scope: YSF native VD Mode 1 only, same module, excluding sender/peers/other protocols, no transcoder, independent root-owned opt-in /etc/xlx-modern/ysf-vd1.conf (exact 1 or 1 newline). Default off. Current internal names IsYsfVw/OnVwPacketIn denote native raw transport; actual FICH mode is checked against the opening header to preclude mixed native frames. Existing VW key and routing unchanged. Native VD1 is not DN crossmode.

Base exact production core reproduced by existing WartyWallaby checkout: SHA256 6127375bc3b7d46b4944807c54bcbb6023a4f9cc36333b9118745864cd77144c. Candidate SHA256 786269c7312b51e490f3afc10f196c56493d6ff259497009e6222ffb76f7144f. Apply patch-native-vd1.py to a COPY of the exact baseline src/cysfprotocol.cpp, then build. Do not install from a divergent tree.

ENV test-native-vd1.cpp passed (isolated net and mount namespaces; temporary lab key). Same-module payload bit identity, owner/peer/module isolation, DN and VW mismatched EOT rejection, no transcoder, independent key, TOT180 and five Wires-X command responses. Existing VW UDP fixture and DCS/YSF/DMR TOT180 tests passed. Global burst test first failed because the required XLX_DMR_TX_PAUSE=1 flag was omitted; rerun with that flag and isolated status path passed on all three protocols including RX and module E. HW RF and production candidate activation pending. The current production core and clients were not restarted. Promotion requires a controlled idle maintenance window and rollback plus confirmation that connection-session timers may reset, and post-deploy test. Persistent history must be protected.

DW generic: do not simply admit DT=1 into the native voice path. Wires-X multiplexes control traffic on Data FR, and current IsValidwirexPacket must keep priority. Require representative full generic data/image fixtures, positive Wires-X separation, bounded per-source assembly, rate limits, isolation and negative tests before a separate candidate. No generic DW claimed or activated.

Live DN/VW label: pending exact per-transmission correlation; cumulative mode counters alone are insufficient.

## PROD 2026-12-20
Authorized idle maintenance completed at 17h01 BRT. Candidate active, independent VD1 key ON, VW key unchanged. 13 fixed listeners, unchanged transcoder/normalizer/YSF data monitor PIDs. Health patch `patch-health-vd1.py` applied and validated. Persistent history count did not decrease (43313 before, 43317 after). Backup restore-to-temp and rollback check passed. RF and soak remain pending; sessions may reconnect/reset online duration. Generic DW remains unavailable.
