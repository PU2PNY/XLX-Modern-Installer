#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/dashboard/assets/app.js"

fail(){ printf '[FAIL] %s\n' "$*" >&2; exit 1; }

if command -v node >/dev/null 2>&1; then
  node --check "$APP" || fail "dashboard/assets/app.js has invalid JavaScript"

  node - "$APP" <<'NODE'
const fs = require('fs');
const vm = require('vm');
const assert = require('assert');
const source = fs.readFileSync(process.argv[2], 'utf8');

function extractFunction(name) {
  const marker = 'function ' + name + '(';
  const start = source.indexOf(marker);
  assert.notStrictEqual(start, -1, name + ' is missing');
  const brace = source.indexOf('{', start);
  assert.notStrictEqual(brace, -1, name + ' has no body');
  let depth = 0;
  for (let i = brace; i < source.length; i++) {
    if (source[i] === '{') depth++;
    else if (source[i] === '}') {
      depth--;
      if (depth === 0) return source.slice(start, i + 1);
    }
  }
  throw new Error(name + ' has unbalanced braces');
}

const sandbox = {};
vm.runInNewContext(
  extractFunction('xlxVuQualityFromSegments') +
  '\nthis.classify = xlxVuQualityFromSegments;' +
  extractFunction('xlxVuShouldAlert') +
  '\nthis.shouldAlert = xlxVuShouldAlert;',
  sandbox
);

const cases = [
  [0, 'very-low', 'MUITO BAIXO', 'MUITO BAIXO · AUMENTE'],
  [4, 'very-low', 'MUITO BAIXO', 'MUITO BAIXO · AUMENTE'],
  [5, 'good', 'BOM NÍVEL', 'BOM NÍVEL'],
  [6, 'good', 'BOM NÍVEL', 'BOM NÍVEL'],
  [7, 'optimal', 'ÓTIMO', 'ÓTIMO'],
  [13, 'optimal', 'ÓTIMO', 'ÓTIMO'],
  [14, 'poor', 'RUIM', 'RUIM'],
  [16, 'poor', 'RUIM', 'RUIM'],
  [17, 'critical', 'PÉSSIMO', 'PÉSSIMO'],
  [18, 'critical', 'PÉSSIMO', 'PÉSSIMO']
];

for (const [segments, state, label, text] of cases) {
  const actual = sandbox.classify(segments);
  assert.strictEqual(actual.state, state, 'segmentos=' + segments + ' state');
  assert.strictEqual(actual.label, label, 'segmentos=' + segments + ' label');
  assert.strictEqual(actual.text, text, 'segmentos=' + segments + ' text');
}

assert.strictEqual(sandbox.shouldAlert(16), false, 'yellow must not trigger the critical alert');
assert.strictEqual(sandbox.shouldAlert(17), true, 'first red segment must trigger the critical alert');
assert.strictEqual(sandbox.shouldAlert(18), true, 'second red segment must trigger the critical alert');

const duration = source.match(/const XLX_VU_ALERT_DURATION_MS\s*=\s*(\d+)\s*;/);
assert(duration, '7-second alert duration constant is missing');
assert.strictEqual(Number(duration[1]), 7000, 'alert duration must be exactly 7 seconds');
assert(source.includes('setTimeout('), 'alert must use a finite timeout');
assert(source.includes('xlxVuTrackStream(module,activeTx)'), 'TX lifecycle must be tracked');
assert(source.includes('xlxVuClearCriticalAlert(previous)'), 'TX end must clear its alert immediately');
assert(source.includes('if(!active[module])'), 'removed TX cards must also clear alerts immediately');
assert(source.includes('xlxVuShowCriticalAlert(module,activeTx,alertKey)'), 'red VU must trigger a station-specific alert');
assert(source.includes('xlx-vu-critical-alert-overlay'), 'center alert overlay CSS is missing');
assert(source.includes('position:fixed'), 'alert must be viewport-centered');
assert(source.includes('position:static!important'), 'VU quality label must follow the final segment inline');
assert(source.includes('display:inline-flex!important'), 'VU quality label must remain in the meter row');
assert(source.includes('@media(max-width:720px)'), 'responsive mobile styles are missing');
assert(source.includes('@media(prefers-reduced-motion:reduce)'), 'reduced-motion support is missing');
assert(source.includes('nth-of-type(n+17)'), 'red VU segment range is missing');
assert(source.includes('nth-of-type(-n+13)'), 'green VU segment end is missing');
assert(source.includes('nth-of-type(-n+16)'), 'yellow VU segment end is missing');
assert(source.includes('readout.textContent=quality.text'), 'quality text must be shown beside the VU');

console.log('VU thresholds: 10/10 PASS');
console.log('Critical alert boundaries: 3/3 PASS');
console.log('7-second timeout, TX-end dismissal and responsive overlay: PASS');
NODE
else
  grep -Fq 'function xlxVuQualityFromSegments(lit)' "$APP" || fail "VU quality classifier is missing"
  grep -Fq 'XLX_VU_ALERT_DURATION_MS = 7000' "$APP" || fail "7-second alert duration is missing"
  grep -Fq 'xlxVuShowCriticalAlert(module,activeTx,alertKey)' "$APP" || fail "critical alert trigger is missing"
  grep -Fq 'xlxVuClearCriticalAlert(previous)' "$APP" || fail "TX-end alert dismissal is missing"
  grep -Fq 'xlx-vu-critical-alert-overlay' "$APP" || fail "center alert overlay is missing"
  grep -Fq 'readout.textContent=quality.text' "$APP" || fail "quality readout is missing"
  echo "[SKIP] Node unavailable; static VU contract checks passed."
fi
