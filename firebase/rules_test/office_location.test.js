'use strict';
const assert = require('assert');
const h = require('./helpers');

const office = (over = {}) => ({
  name: 'Pinned office',
  address: 'Zamalek, Cairo',
  owner_id: 'ownerN',
  opening_time: '08:00',
  closing_time: '20:00',
  ...over,
});
const text = (n) => 'x'.repeat(n);

describe('Office location (rules v6): optional city, lat and lng', function () {
  const t = h.useEmulator();
  const offices = (uid) => t.db(uid).collection('offices');

  it('L1 create without them (control), with all three, with city only, with a pin only → ALLOWED', async () => {
    await h.allowed(offices('ownerN').doc('l1a').set(office()), 'control: no city, no pin (an office from before v6)');
    await h.allowed(offices('ownerN').doc('l1b').set(office({ city: 'Cairo', lat: 30.0444, lng: 31.2357 })), 'city and pin');
    await h.allowed(offices('ownerN').doc('l1c').set(office({ city: 'Giza' })), 'city only');
    await h.allowed(offices('ownerN').doc('l1d').set(office({ lat: 30.0444, lng: 31.2357 })), 'pin only');
    await h.allowed(offices('ownerN').doc('l1e').set(office({ lat: 30, lng: 31 })), 'whole numbers (int) count as numbers too');
    await h.allowed(offices('ownerN').doc('l1f').set(office({ time_zone: 'Africa/Cairo', city: 'Cairo', lat: 30.1, lng: 31.2 })), 'with time_zone as well');
    const snap = await t.db('alice').collection('offices').doc('l1b').get();
    assert.strictEqual(snap.data().city, 'Cairo');
    assert.strictEqual(snap.data().lat, 30.0444);
    assert.strictEqual(snap.data().lng, 31.2357);
  });

  it('L2 range: lat beyond +-90 and lng beyond +-180, NaN and infinity → DENIED (the limits themselves ALLOWED)', async () => {
    await h.allowed(offices('ownerN').doc('r1').set(office({ lat: 90, lng: 180 })), 'control: lat 90, lng 180');
    await h.allowed(offices('ownerN').doc('r2').set(office({ lat: -90, lng: -180 })), 'control: lat -90, lng -180');
    await h.allowed(offices('ownerN').doc('r3').set(office({ lat: 0, lng: 0 })), 'control: 0, 0');
    await h.denied(offices('ownerN').doc('r4').set(office({ lat: 90.0001, lng: 0 })), 'lat 90.0001');
    await h.denied(offices('ownerN').doc('r5').set(office({ lat: -90.0001, lng: 0 })), 'lat -90.0001');
    await h.denied(offices('ownerN').doc('r6').set(office({ lat: 0, lng: 180.0001 })), 'lng 180.0001');
    await h.denied(offices('ownerN').doc('r7').set(office({ lat: 0, lng: -180.0001 })), 'lng -180.0001');
    await h.denied(offices('ownerN').doc('r8').set(office({ lat: 1000, lng: 0 })), 'lat 1000');
    await h.denied(offices('ownerN').doc('r9').set(office({ lat: NaN, lng: 0 })), 'lat NaN');
    await h.denied(offices('ownerN').doc('r10').set(office({ lat: 0, lng: Infinity })), 'lng Infinity');
    await h.denied(offices('ownerN').doc('r11').set(office({ lat: -Infinity, lng: 0 })), 'lat -Infinity');
  });

  it('L3 lat and lng come together: one without the other → DENIED (both ALLOWED as control)', async () => {
    await h.allowed(offices('ownerN').doc('p0').set(office({ lat: 30.0, lng: 31.0 })), 'control: both');
    await h.denied(offices('ownerN').doc('p1').set(office({ lat: 30.0 })), 'lat without lng');
    await h.denied(offices('ownerN').doc('p2').set(office({ lng: 31.0 })), 'lng without lat');
    await h.denied(offices('ownerN').doc('p3').set(office({ city: 'Cairo', lat: 30.0 })), 'city and lat, no lng');
  });

  it('L4 types: lat or lng as string, bool, null, list or map → DENIED; city as empty, 61 characters, number, list → DENIED (1 and 60 ALLOWED)', async () => {
    await h.allowed(offices('ownerN').doc('y0').set(office({ city: text(60), lat: 1.5, lng: 2.5 })), 'control: 60-character city');
    await h.allowed(offices('ownerN').doc('y1').set(office({ city: 'a' })), 'control: 1-character city');
    const bad = { string: '30.0', bool: true, nul: null, list: [30.0], map: { v: 30.0 } };
    for (const [kind, value] of Object.entries(bad)) {
      await h.denied(offices('ownerN').doc(`ylat-${kind}`).set(office({ lat: value, lng: 31.0 })), `lat as ${kind}`);
      await h.denied(offices('ownerN').doc(`ylng-${kind}`).set(office({ lat: 30.0, lng: value })), `lng as ${kind}`);
    }
    await h.denied(offices('ownerN').doc('yc1').set(office({ city: '' })), 'empty city');
    await h.denied(offices('ownerN').doc('yc2').set(office({ city: text(61) })), 'city of 61 characters');
    await h.denied(offices('ownerN').doc('yc3').set(office({ city: 7 })), 'city as number');
    await h.denied(offices('ownerN').doc('yc4').set(office({ city: ['Cairo'] })), 'city as list');
    await h.denied(offices('ownerN').doc('yc5').set(office({ city: null })), 'city as null');
  });

  it('L5 nothing else is allowed: other location-like fields → DENIED', async () => {
    await h.allowed(offices('ownerN').doc('x0').set(office({ city: 'Cairo', lat: 30.0, lng: 31.0 })), 'control: city, lat, lng');
    for (const extra of [{ latitude: 30.0 }, { longitude: 31.0 }, { location: 'Cairo' }, { geo: { lat: 30.0, lng: 31.0 } }, { Lat: 30.0, Lng: 31.0 }, { country: 'Egypt' }]) {
      await h.denied(offices('ownerN').doc('x1').set(office(extra)), `extra field ${Object.keys(extra).join(', ')}`);
    }
  });

  it('L6 the owner adds, changes and removes the pin and the city with update(); the rest stays → ALLOWED', async () => {
    await h.allowed(offices('ownerA').doc('officeA').update({ city: 'Cairo', lat: 30.0444, lng: 31.2357 }), 'add city and pin');
    let snap = await t.db('alice').collection('offices').doc('officeA').get();
    assert.strictEqual(snap.data().city, 'Cairo');
    assert.strictEqual(snap.data().lat, 30.0444);
    assert.strictEqual(snap.data().time_zone, 'Africa/Cairo', 'time_zone must be kept');
    assert.strictEqual(snap.data().owner_id, 'ownerA');

    await h.allowed(offices('ownerA').doc('officeA').update({ lat: 30.05, lng: 31.24 }), 'move the pin');
    await h.allowed(offices('ownerA').doc('officeA').update({ city: 'Giza' }), 'change the city only (pin untouched)');
    await h.allowed(offices('ownerA').doc('officeA').update({ name: 'Renamed' }), 'edit the name only (pin untouched)');
    await h.allowed(
      offices('ownerA').doc('officeA').update({ city: h.FieldValue.delete(), lat: h.FieldValue.delete(), lng: h.FieldValue.delete() }),
      'remove city and pin together'
    );
    snap = await t.db('alice').collection('offices').doc('officeA').get();
    assert.strictEqual(snap.data().city, undefined);
    assert.strictEqual(snap.data().lat, undefined);
    assert.strictEqual(snap.data().lng, undefined);
    assert.strictEqual(snap.data().name, 'Renamed');
  });

  it('L7 invalid pin edits → DENIED: one coordinate alone, out of range, removing only one of the two', async () => {
    await h.allowed(offices('ownerA').doc('officeA').update({ lat: 30.0, lng: 31.0 }), 'control: add a pin');
    await h.denied(offices('ownerA').doc('officeA').update({ lat: 91 }), 'lat 91 (lng stays)');
    await h.denied(offices('ownerA').doc('officeA').update({ lng: -181 }), 'lng -181 (lat stays)');
    await h.denied(offices('ownerA').doc('officeA').update({ lat: h.FieldValue.delete() }), 'remove lat only');
    await h.denied(offices('ownerA').doc('officeA').update({ lng: h.FieldValue.delete() }), 'remove lng only');
    await h.denied(offices('ownerA').doc('officeA').update({ lat: '30' }), 'lat as string');
    await h.denied(offices('ownerA').doc('officeA').update({ city: '' }), 'empty city');
    await h.allowed(offices('ownerB').doc('officeB').update({ lat: 31.2, lng: 29.9 }), 'control: officeB gets a full pin');
    await h.denied(offices('ownerB').doc('officeB').update({ city: 'x'.repeat(61) }), 'officeB: city of 61 characters');
  });

  it('L8 other owner, plain user and anonymous cannot set a pin or a city; owner_id still cannot change → DENIED', async () => {
    await h.allowed(offices('ownerA').doc('officeA').update({ city: 'Cairo', lat: 30.0, lng: 31.0 }), 'control: the owner');
    await h.denied(offices('ownerB').doc('officeA').update({ lat: 1, lng: 1 }), 'other owner sets a pin');
    await h.denied(offices('ownerB').doc('officeA').update({ city: 'Taken' }), 'other owner sets the city');
    await h.denied(offices('alice').doc('officeA').update({ lat: 1, lng: 1 }), 'user sets a pin');
    await h.denied(offices(null).doc('officeA').update({ lat: 1, lng: 1 }), 'not signed in');
    await h.denied(offices('ownerA').doc('officeA').update({ owner_id: 'ownerB', lat: 2, lng: 2 }), 'pin edit that also hands the office over');
    await h.allowed(offices('ownerN').doc('n1').set(office({ city: 'Cairo', lat: 30.0, lng: 31.0 })), 'control: own uid');
    await h.denied(offices('ownerN').doc('n2').set(office({ owner_id: 'ownerA', city: 'Cairo', lat: 30.0, lng: 31.0 })), 'create for another owner');
  });

  it('L9 an office without city or pin stays valid: it can still be read and edited → ALLOWED', async () => {
    await h.allowed(offices('alice').doc('officeB').get(), 'any signed-in user reads an office without a pin');
    await h.allowed(offices('ownerB').doc('officeB').update({ name: 'Office B renamed', opening_time: '09:00' }), 'owner edits an office without a pin');
    await h.allowed(offices('ownerB').doc('officeB').set(office({ owner_id: 'ownerB' })), 'owner overwrites it with set(), still without pin');
    await h.denied(offices('alice').doc('officeB').update({ name: 'x' }), 'a user still cannot edit it');
  });

  it('L10 any signed-in user reads the pin; only the owner deletes the office; rooms in a pinned office work as before', async () => {
    await h.allowed(offices('ownerN').doc('pin1').set(office({ city: 'Cairo', lat: 30.0444, lng: 31.2357 })), 'office with a pin');
    const snap = await h.allowed(t.db('bob').collection('offices').doc('pin1').get(), 'another user reads it');
    assert.strictEqual(snap.data().lat, 30.0444);
    await h.denied(offices(null).doc('pin1').get(), 'anonymous read');
    await h.denied(offices('ownerB').doc('pin1').delete(), 'other owner deletes it');
    const room = (officeId) => ({ office_id: officeId, name: 'R', type: 'desk', capacity: 2, amenities: [], is_active: true, price_per_hour: 100 });
    await h.allowed(t.db('ownerN').collection('rooms').doc('roomPin').set(room('pin1')), 'room in the pinned office');
    await h.denied(t.db('ownerB').collection('rooms').doc('roomPin2').set(room('pin1')), "other owner's room in it");
    await h.allowed(offices('ownerN').doc('pin1').delete(), 'owner deletes it');
  });
});
