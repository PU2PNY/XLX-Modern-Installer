'use strict';
const assert = require('assert');
const fs = require('fs');
const vm = require('vm');

const appPath = process.argv[2];
const source = fs.readFileSync(appPath, 'utf8');
const baseStart = source.indexOf('function xlxmodernBaseCall(value){');
const baseEnd = source.indexOf('\nfunction xlxmodernLiveIdentityKey(', baseStart);
const start = source.indexOf('function xlxmodernTimestampMs(');
const end = source.indexOf('let xlxmodernAprsPositionSnapshot', start);
assert(baseStart >= 0 && baseEnd > baseStart && start >= 0 && end > start, 'base-call and distance helpers must exist in app.js');

const sandbox = { Date, Number, Math, String, Array };
vm.runInNewContext(source.slice(baseStart, baseEnd) + '\n' + source.slice(start, end), sandbox);

const km = sandbox.xlxmodernHaversineKm(0, 0, 0, 1);
assert(Math.abs(km - 111.195) < 0.02, 'Haversine must return about 111.195 km for one longitude degree');
assert.strictEqual(sandbox.xlxmodernHaversineKm(91, 0, 0, 0), null, 'invalid latitude must be rejected');
assert.strictEqual(sandbox.xlxmodernHaversineKm(0, 181, 0, 0), null, 'invalid longitude must be rejected');

const now = Date.parse('2026-12-18T18:00:00Z');
const oneStation = [{
  callsign: 'PY1RCM-10', lat: -23.5, lon: -46.5,
  last_seen: '2026-12-18T17:59:00Z'
}];
const found = sandbox.xlxmodernSelectAprsPosition(oneStation, 'PY1RCM', now);
assert(found && found.callsign === 'PY1RCM-10', 'unique fresh SSID position may match the base callsign');
assert.strictEqual(sandbox.xlxmodernSelectAprsPosition([
  ...oneStation,
  {callsign:'PY1RCM-15',lat:-23.6,lon:-46.6,last_seen:'2026-12-18T17:59:30Z'}
], 'PY1RCM', now), null, 'multiple SSIDs for the same base callsign must be treated as ambiguous');
assert.strictEqual(sandbox.xlxmodernSelectAprsPosition([
  {callsign:'PY1RCM-10',lat:-23.5,lon:-46.5,last_seen:'2026-12-18T17:44:00Z'}
], 'PY1RCM', now), null, 'position older than 15 minutes must be rejected');
assert.strictEqual(sandbox.xlxmodernSelectAprsPosition([
  {callsign:'PY1RCM-10',lat:-23.5,lon:-46.5,last_seen:'2026-12-18T18:02:00Z'}
], 'PY1RCM', now), null, 'future timestamps beyond clock tolerance must be rejected');
assert.strictEqual(sandbox.xlxmodernSelectAprsPosition([
  {callsign:'PY1RCM-10',lat:95,lon:-46.5,last_seen:'2026-12-18T17:59:00Z'}
], 'PY1RCM', now), null, 'invalid APRS coordinates must be rejected');
const exact = sandbox.xlxmodernSelectAprsPosition([
  ...oneStation,
  {callsign:'PY1RCM-15',lat:-23.6,lon:-46.6,last_seen:'2026-12-18T17:59:30Z'}
], 'PY1RCM-10', now);
assert(exact && exact.callsign === 'PY1RCM-10', 'an exact SSID match may disambiguate multiple stations');

const statusStart = source.indexOf('function historyStatusMarkup(x){');
const statusEnd = source.indexOf('function historyToggleMarkup(', statusStart);
const status = source.slice(statusStart, statusEnd);
assert(status.indexOf('if(online&&viaLink)') >= 0, 'history must detect verified external links only while online');
assert(status.indexOf('if(online&&viaLink)') < status.indexOf('return onlineBadge(online)'), 'LINK must replace Online only, never Offline');
assert(status.includes('return onlineBadge(online)'), 'offline historical stations must remain Offline');
assert(source.includes('data-repeater-eligible'), 'RadioID lookups must be gated by verified station identity');
assert(source.includes('info.network'), 'RadioID network must be exposed');
assert(source.includes('info.color_code'), 'DMR color code must be exposed');
assert(source.includes("xlxmodernDistanceText('network')"), 'repeater network label must be localized');
assert(source.includes("xlxmodernDistanceText('offset')"), 'repeater offset label must be localized');
assert(source.includes('data-weather-mount'), 'standby card must provide a weather mount');
assert(source.includes('/api/digital-lab.php'), 'distance must use the public APRS/D-PRS position snapshot');
const distanceCode = source.slice(source.indexOf('function xlxmodernDistanceText'), source.indexOf('function standbyCard'));
assert(!/endpoint_ip|remote_addr|CF-Connecting-IP/.test(distanceCode), 'distance must not geolocate the transmitter network IP');

console.log('[PASS] UI-031 distance, freshness, SSID ambiguity, Haversine, link priority and privacy contracts');
