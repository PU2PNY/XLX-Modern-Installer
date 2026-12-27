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

let alertRenderCount = 0;
let nextTimerId = 0;
const fakeTimers = new Map();
const sandbox = {
  xlxVuActiveStreams: new Map(),
  xlxVuAlertedStreams: new Set(),
  xlxVuAlertEntries: new Map(),
  xlxVuAlertTimers: new Map(),
  xlxVuAlertLastPeak: new Map(),
  xlxVuRenderCriticalAlert: () => { alertRenderCount++; },
  setTimeout: (callback, delay) => {
    const id = ++nextTimerId;
    fakeTimers.set(id, {callback, delay});
    return id;
  },
  clearTimeout: id => { fakeTimers.delete(id); }
};
vm.runInNewContext(
  'const XLX_VU_POOR_HOLD_MS = 3000;' +
  'const XLX_VU_ALERT_DURATION_MS = 3000;' +
  extractFunction('xlxVuQualityFromSegments') +
  '\nthis.classify = xlxVuQualityFromSegments;' +
  extractFunction('xlxVuShouldAlert') +
  '\nthis.shouldAlert = xlxVuShouldAlert;' +
  extractFunction('xlxVuApplyPoorHold') +
  '\nthis.applyPoorHold = xlxVuApplyPoorHold;' +
  extractFunction('xlxVuClearCriticalAlert') +
  '\nthis.clearCriticalAlert = xlxVuClearCriticalAlert;' +
  extractFunction('xlxVuTrackStream') +
  '\nthis.trackStream = xlxVuTrackStream;' +
  extractFunction('xlxVuShowCriticalAlert') +
  '\nthis.showCriticalAlert = xlxVuShowCriticalAlert;',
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

assert(source.includes('const XLX_VU_ALERT_DURATION_MS = 3000;'), 'critical popup must use a 3-second inactivity window');
assert(source.includes('const xlxVuAlertTimers = new Map();'), 'critical popup must keep one timer per stream');
assert(source.includes('const xlxVuAlertLastPeak = new Map();'), 'critical popup must deduplicate repeated sample timestamps');
const showAlertFunction = extractFunction('xlxVuShowCriticalAlert');
assert(showAlertFunction.includes('setTimeout('), 'critical popup must have a sliding expiry timer');
assert(showAlertFunction.includes('sample<=(xlxVuAlertLastPeak.get(key)||0)'), 'same VU sample must not reset the timer');
assert(source.includes("note.textContent='O aviso some 3 segundos após o último pico vermelho ou imediatamente quando a transmissão termina.'"), 'popup note must explain sliding expiry and TX-end dismissal');
assert(source.includes('xlxVuShowCriticalAlert(module,activeTx,alertKey,ts,lit)'), 'critical popup must use the fresh audio sample timestamp');
assert(source.includes('xlxVuTrackStream(module,activeTx)'), 'TX lifecycle must be tracked');
assert(source.includes('xlxVuClearCriticalAlert(previous)'), 'TX end must clear its alert immediately');
assert(source.includes('if(!active[module])'), 'removed TX cards must also clear alerts immediately');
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

const yellow = sandbox.classify(14);
const green = sandbox.classify(13);
const blue = sandbox.classify(6);
let hold = sandbox.applyPoorHold(yellow, 'optimal', 0, 1000);
assert.strictEqual(hold.quality.state, 'poor', 'yellow must display RUIM');
assert.strictEqual(hold.holdUntil, 0, 'yellow state itself does not start the post-yellow hold');
hold = sandbox.applyPoorHold(green, 'poor', 0, 2000);
assert.strictEqual(hold.quality.state, 'poor', 'RUIM must remain after yellow clears');
assert.strictEqual(hold.holdUntil, 5000, 'hold must start at the yellow-to-green transition');
hold = sandbox.applyPoorHold(blue, 'optimal', hold.holdUntil, 4999);
assert.strictEqual(hold.quality.state, 'poor', 'RUIM must remain until the 3000 ms deadline');
hold = sandbox.applyPoorHold(green, 'very-low', hold.holdUntil, 5000);
assert.strictEqual(hold.quality.state, 'optimal', 'green classification must return at the deadline');
assert.strictEqual(hold.holdUntil, 0, 'expired hold must clear');
hold = sandbox.applyPoorHold(yellow, 'optimal', 0, 6000);
assert.strictEqual(hold.quality.state, 'poor', 'a new yellow event must display RUIM');
hold = sandbox.applyPoorHold(green, 'poor', 0, 6100);
assert.strictEqual(hold.holdUntil, 9100, 'a repeated yellow event must start a fresh 3000 ms hold');
hold = sandbox.applyPoorHold(sandbox.classify(17), 'poor', 9100, 6200);
assert.strictEqual(hold.quality.state, 'critical', 'red critical state must override yellow hold');
assert.strictEqual(hold.holdUntil, 0, 'red critical state must clear yellow hold');

assert(source.includes('const XLX_VU_POOR_HOLD_MS = 3000;'), '3-second yellow hold constant is missing');
assert(source.includes('xlxVuSchedulePoorHoldRefresh(vu,streamKey,poorHold.holdUntil'), 'yellow hold expiry refresh is missing');
assert(source.includes('xlxVuClearPoorHoldTimer(vu)'), 'yellow hold timer cleanup is missing');
assert(source.includes('overflow:visible!important;font-size:9px!important;font-weight:950!important'), 'desktop VU label font must be 9px');
assert(source.includes('margin-left:6px!important;font-size:8px!important'), 'mobile VU label font must be 8px');

const txA = {callsign:'PU2PNY', protocol:'YSF', stream_id:'A1'};
const keyA = sandbox.trackStream('C', txA);
sandbox.showCriticalAlert('C', txA, keyA, 999, 16);
assert.strictEqual(sandbox.xlxVuAlertEntries.size, 0, 'yellow must not open popup');
sandbox.showCriticalAlert('C', txA, keyA, 1000, 17);
assert.strictEqual(sandbox.xlxVuAlertEntries.size, 1, 'only one visible alert per stream');
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyA), true, 'red RMS sample must show the alert');
let timerA1 = sandbox.xlxVuAlertTimers.get(keyA);
assert.strictEqual(fakeTimers.get(timerA1).delay, 3000, 'first red sample must start 3000 ms');
sandbox.showCriticalAlert('C', txA, keyA, 1000, 17);
assert.strictEqual(sandbox.xlxVuAlertTimers.get(keyA), timerA1, 're-reading the same timestamp must not reset the timer');
sandbox.showCriticalAlert('C', txA, keyA, 1250, 17);
let timerA2 = sandbox.xlxVuAlertTimers.get(keyA);
assert.notStrictEqual(timerA2, timerA1, 'a new red sample must reset the timer');
assert.strictEqual(fakeTimers.has(timerA1), false, 'the previous timer must be cancelled');
assert.strictEqual(fakeTimers.get(timerA2).delay, 3000, 'the refreshed timer must still be 3000 ms');
assert.strictEqual(sandbox.xlxVuAlertEntries.size, 1, 'new red peaks must not duplicate the station row');

const txB = {callsign:'PY2ABC', protocol:'DMR', stream_id:'B1'};
const keyB = sandbox.trackStream('D', txB);
sandbox.showCriticalAlert('D', txB, keyB, 2000, 17);
const timerB = sandbox.xlxVuAlertTimers.get(keyB);
sandbox.showCriticalAlert('C', txA, keyA, 2250, 17);
assert.strictEqual(sandbox.xlxVuAlertTimers.get(keyB), timerB, 'station A peak must not reset station B timer');
assert.strictEqual(sandbox.xlxVuAlertEntries.size, 2, 'simultaneous alerts must be aggregated');

const expireB = fakeTimers.get(timerB).callback;
fakeTimers.delete(timerB);
expireB();
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyB), false, 'station B must expire after 3 seconds without a new red sample');
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyA), true, 'station B expiry must leave station A visible');
sandbox.showCriticalAlert('D', txB, keyB, 2000, 17);
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyB), false, 'expired timestamp must not reopen alert');
sandbox.showCriticalAlert('D', txB, keyB, 1999, 18);
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyB), false, 'out-of-order sample must not reopen alert');
sandbox.showCriticalAlert('D', txB, keyB, 2249, 16);
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyB), false, 'normal sample must not reopen alert');
sandbox.showCriticalAlert('D', txB, keyB, 2250, 17);
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyB), true, 'a new red peak must reopen the alert for the same active stream after expiry');
const timerBReopened = sandbox.xlxVuAlertTimers.get(keyB);
assert.strictEqual(fakeTimers.get(timerBReopened).delay, 3000, 'reopened alert must start a fresh 3000 ms window');

const txB2 = {callsign:'PY2ABC', protocol:'DMR', stream_id:'B2'};
const keyB2 = sandbox.trackStream('D', txB2);
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyB), false, 'new stream must clear previous stream alert');
assert.strictEqual(sandbox.xlxVuAlertTimers.has(keyB), false, 'stream replacement must cancel the previous stream timer');
assert.strictEqual(fakeTimers.has(timerBReopened), false, 'stream replacement must cancel the previous scheduled callback');
sandbox.showCriticalAlert('D', txB2, keyB2, 3000, 17);
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyB2), true, 'a later red peak must open a fresh alert');

const timerB2 = sandbox.xlxVuAlertTimers.get(keyB2);
sandbox.trackStream('D', null);
assert.strictEqual(sandbox.xlxVuAlertEntries.has(keyB2), false, 'TX end must immediately remove the alert');
assert.strictEqual(sandbox.xlxVuAlertTimers.has(keyB2), false, 'TX end must cancel the pending timer');
assert.strictEqual(fakeTimers.has(timerB2), false, 'TX end must cancel the scheduled callback');

const timerA3 = sandbox.xlxVuAlertTimers.get(keyA);
sandbox.trackStream('C', null);
assert.strictEqual(sandbox.xlxVuAlertEntries.size, 0, 'all alerts must disappear when their TX ends');
assert.strictEqual(sandbox.xlxVuAlertTimers.has(keyA), false, 'TX end must cancel station A timer');
assert.strictEqual(fakeTimers.has(timerA3), false, 'station A timer callback must be cancelled');
assert(alertRenderCount >= 5, 'popup must re-render on show, expiry and TX-end');

console.log('VU thresholds: 10/10 PASS');
console.log('Critical alert boundaries: 3/3 PASS');
console.log('Yellow warning hold transitions: PASS (3000 ms)');
console.log('VU readout font sizes: PASS (9 px desktop / 8 px mobile)');
console.log('Critical popup lifecycle: PASS (3-second sliding timer; same-sample dedupe; per-stream expiry; immediate TX-end; simultaneous streams)');
NODE
else
  grep -Fq 'function xlxVuQualityFromSegments(lit)' "$APP" || fail "VU quality classifier is missing"
  grep -Fq 'const XLX_VU_ALERT_DURATION_MS = 3000;' "$APP" || fail "3-second critical popup duration is missing"
  grep -Fq 'const xlxVuAlertTimers = new Map();' "$APP" || fail "per-stream critical popup timers are missing"
  grep -Fq 'const xlxVuAlertLastPeak = new Map();' "$APP" || fail "red-sample timestamp deduplication is missing"
  grep -Fq "note.textContent='O aviso some 3 segundos após o último pico vermelho ou imediatamente quando a transmissão termina.'" "$APP" || fail "sliding popup note is missing"
  grep -Fq 'XLX_VU_POOR_HOLD_MS = 3000' "$APP" || fail "3-second yellow hold is missing"
  grep -Fq 'font-size:9px!important' "$APP" || fail "desktop VU readout font size is missing"
  grep -Fq 'font-size:8px!important' "$APP" || fail "mobile VU readout font size is missing"
  grep -Fq 'xlxVuShowCriticalAlert(module,activeTx,alertKey,ts,lit)' "$APP" || fail "critical alert trigger with sample timestamp is missing"
  grep -Fq 'xlxVuClearCriticalAlert(previous)' "$APP" || fail "TX-end alert dismissal is missing"
  grep -Fq 'xlx-vu-critical-alert-overlay' "$APP" || fail "center alert overlay is missing"
  grep -Fq 'readout.textContent=quality.text' "$APP" || fail "quality readout is missing"
  echo "[SKIP] Node unavailable; static VU contract checks passed."
fi
