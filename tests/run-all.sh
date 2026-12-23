#!/usr/bin/env bash
set -Eeuo pipefail
export PYTHONDONTWRITEBYTECODE=1
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
failures=0
echo "[bash syntax]"
while IFS= read -r file; do bash -n "$file" && echo "OK | ${file#"$ROOT/"}" || { echo "FAIL | ${file#"$ROOT/"}"; failures=$((failures+1)); }; done < <(find "$ROOT" -type f -name '*.sh' | sort)
echo "[locales]"
grep -F 'Bem-vindo ao XLX Modern Installer' "$ROOT/locales/pt_BR.sh" >/dev/null || failures=$((failures+1))
grep -F 'Welcome to XLX Modern Installer' "$ROOT/locales/en_US.sh" >/dev/null || failures=$((failures+1))
echo "locales_checked=YES"
echo "[installer language contract]"
bash "$ROOT/tests/test-installer-language-contract.sh" || failures=$((failures+1))

echo "[dashboard locale key parity]"
php "$ROOT/tests/test-dashboard-locale-key-parity.php" || failures=$((failures+1))

echo "[installation flow]"
bash "$ROOT/tests/test-install-flow.sh" || failures=$((failures+1))
echo "[web edge handoff]"
bash "$ROOT/tests/test-web-edge-handoff.sh" || failures=$((failures+1))
echo "[dashboard i18n]"
bash "$ROOT/tests/test-dashboard-i18n.sh" || failures=$((failures+1))
echo "[dashboard core i18n]"
bash "$ROOT/tests/test-dashboard-core-i18n.sh" || failures=$((failures+1))
echo "[dashboard long-text i18n]"
bash "$ROOT/tests/test-dashboard-long-texts-i18n.sh" || failures=$((failures+1))
echo "[live multi-TX layout]"
bash "$ROOT/tests/test-live-multi-tx-layout.sh" || failures=$((failures+1))
echo "[live gateway identity and visitor distance]"
bash "$ROOT/tests/test-live-gateway-weather-distance.sh" || failures=$((failures+1))
echo "[UI-032 RX local weather and geocoding]"
bash "$ROOT/tests/test-ui032-rx-weather-geocoding.sh" || failures=$((failures+1))
echo "[live TX audio quality]"
bash "$ROOT/tests/test-tx-audio-quality.sh" || failures=$((failures+1))
echo "[generic replica labels/layout]"
bash "$ROOT/tests/test-generic-replica-labels.sh" || failures=$((failures+1))
echo "[admin i18n]"
bash "$ROOT/tests/test-admin-i18n.sh" || failures=$((failures+1))
echo "[admin slug contract]"
bash "$ROOT/tests/test-admin-slug-contract.sh" || failures=$((failures+1))
echo "[admin route readiness]"
bash "$ROOT/tests/test-admin-route-readiness.sh" || failures=$((failures+1))
echo "[admin password storage contract]"
bash "$ROOT/tests/test-admin-password-storage-contract.sh" || failures=$((failures+1))
echo "[canonical navigation]"
bash "$ROOT/tests/test-canonical-navigation.sh" || failures=$((failures+1))
echo "[XLX026 production menu icons overlay]"
bash "$ROOT/tests/test-xlx026-nav-icons-patch.sh" || failures=$((failures+1))
echo "[vendored installer]"
bash "$ROOT/tests/test-vendored-installer.sh" || failures=$((failures+1))
echo "[native i18n]"
php "$ROOT/tests/test-native-i18n.php" || failures=$((failures+1))
echo "[route i18n]"
php "$ROOT/tests/test-route-i18n.php" || failures=$((failures+1))
echo "[https rate limit]"
bash "$ROOT/tests/test-https-rate-limit.sh" || failures=$((failures+1))
echo "[callinghome contract]"
bash "$ROOT/tests/test-callinghome-contract.sh" || failures=$((failures+1))
echo "[control functional sandbox]"
bash "$ROOT/tests/test-control-functional.sh" || failures=$((failures+1))
echo "[current panel runtime parity]"
bash "$ROOT/tests/test-current-panel-runtime-parity.sh" || failures=$((failures+1))
echo "[connected station dedupe]"
bash "$ROOT/tests/test-connected-dedupe.sh" || failures=$((failures+1))
echo "[complete XML snapshots]"
python3 "$ROOT/tests/test-xml-snapshot.py" || failures=$((failures+1))
echo "[ranking rollover]"
bash "$ROOT/tests/test-ranking-rollover.sh" || failures=$((failures+1))
echo "[ranking connection activity]"
bash "$ROOT/tests/test-ranking-connections.sh" || failures=$((failures+1))
echo "[transmission analyzer]"
bash "$ROOT/tests/test-transmission-analyzer.sh" || failures=$((failures+1))
echo "[helix pcm fallback]"
bash "$ROOT/tests/test-helix-pcm-fallback.sh" || failures=$((failures+1))
echo "[helix total deadline]"
bash "$ROOT/tests/test-helix-pcm-deadline.sh" || failures=$((failures+1))
echo "[helix shadow monitor]"
bash "$ROOT/tests/test-helix-shadow-monitor.sh" || failures=$((failures+1))
echo "[stereotool lab foundation]"
bash "$ROOT/tests/test-stereotool-foundation.sh" || failures=$((failures+1))
echo "[tx turn guard]"
bash "$ROOT/tests/test-tx-turn-guard.sh" || failures=$((failures+1))
echo "[softambe lab-only contract]"
bash "$ROOT/tests/test-softambe-lab-only.sh" || failures=$((failures+1))
echo "[project governance]"
bash "$ROOT/tests/test-project-governance.sh" || failures=$((failures+1))
echo "[identity health evidence]"
python3 "$ROOT/tests/test-identity-health-evidence.py" || failures=$((failures+1))
echo "[XLX026 production overlays]"
bash "$ROOT/tests/test-xlx026-production-overlays.sh" || failures=$((failures+1))
echo "[XLX026 runtime snapshot]"
bash "$ROOT/tests/test-xlx026-runtime-snapshot.sh" || failures=$((failures+1))
echo "[release hardening]"
bash "$ROOT/tests/test-release-hardening.sh" || failures=$((failures+1))
echo "[forbidden permissions]"
if grep -RniE --include='*.sh' --exclude='run-all.sh' 'chmod[[:space:]]+(-R[[:space:]]+)?777|chmod[[:space:]]+(-R[[:space:]]+)?666' "$ROOT"; then failures=$((failures+1)); else echo "forbidden_permissions=NONE"; fi
echo "[destructive operations]"
if grep -RniE --include='*.sh' --exclude='run-all.sh' 'rm[[:space:]]+-rf[[:space:]]+/(|[[:space:]])|mkfs|dd[[:space:]].*of=/dev/' "$ROOT"; then failures=$((failures+1)); else echo "critical_destructive_patterns=NONE"; fi
echo "failures=$failures"
exit "$failures"
