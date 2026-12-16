#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CSS="$ROOT/dashboard/assets/ao-vivo-tx-speaking-bg-v1.css"
INDEX="$ROOT/dashboard/index.php"
GIF="$ROOT/dashboard/assets/talking-radio.gif"

fail(){ echo "[FAIL] $1" >&2; exit 1; }

test -s "$GIF" || fail "existing talking-radio.gif asset is missing"
grep -Fq '.tx-card.live.tx-v30::after' "$CSS" || fail "animated background is not scoped to active TX cards"
grep -Fq 'url("talking-radio.gif")' "$CSS" || fail "existing talking-radio GIF is not reused"
grep -Fq '100% 100%' "$CSS" || fail "background must fill each card at every responsive size"
grep -Fq 'z-index:0' "$CSS" || fail "background layer must remain behind card content"
grep -Fq 'z-index:1' "$CSS" || fail "TX information must remain above the animation"
grep -Fq 'prefers-reduced-motion: reduce' "$CSS" || fail "reduced-motion preference is not respected"
grep -Fq 'assets/ao-vivo-tx-speaking-bg-v1.css?v=20261216-ui027' "$INDEX" || fail "TX animation stylesheet is not loaded"

echo "[PASS] UI-027 animated background contract: active TX cards, responsive fill, content layering and reduced motion"
