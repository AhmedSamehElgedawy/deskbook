'use strict';
const assert = require('assert');
const h = require('./helpers');

const MAX = 200000;
const img = (n) => 'A'.repeat(n);

const roomData = (over = {}) => ({
  office_id: 'officeA',
  name: 'Image room',
  type: 'desk',
  capacity: 2,
  amenities: ['wifi'],
  is_active: true,
  price_per_hour: 100,
  ...over,
});

describe('Room image: who may write it, and what it may contain', function () {
  const t = h.useEmulator();
  const newRoom = (uid) => t.db(uid).collection('rooms').doc();

  it('I1 owner A creates a room with a valid image → ALLOWED; without an image → ALLOWED too', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ image_base64: img(1000) })), 'create with image');
    await h.allowed(newRoom('ownerA').set(roomData()), 'create without image');
  });

  it('I2 owner A updates a room: add, replace and remove the image → ALLOWED', async () => {
    const ref = t.db('ownerA').collection('rooms').doc('roomA3');
    const base = { office_id: 'officeA', name: 'A3', type: 'desk', capacity: 8, amenities: ['wifi'], is_active: true, price_per_hour: 100 };
    await h.allowed(ref.set({ ...base, image_base64: img(500) }), 'add image');
    await h.allowed(ref.set({ ...base, image_base64: img(900) }), 'replace image');
    await h.allowed(ref.set(base), 'remove image (field omitted)');
    const snap = await t.db('alice').collection('rooms').doc('roomA3').get();
    assert.strictEqual(snap.data().image_base64, undefined, 'the field must be gone after removal');
  });

  it('I3 size limit: exactly 200000 characters → ALLOWED, 200001 → DENIED (create and update)', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ image_base64: img(MAX) })), 'create, 200000 chars');
    await h.denied(newRoom('ownerA').set(roomData({ image_base64: img(MAX + 1) })), 'create, 200001 chars');
    const ref = t.db('ownerA').collection('rooms').doc('roomA3');
    const base = { office_id: 'officeA', name: 'A3', type: 'desk', capacity: 8, amenities: ['wifi'], is_active: true, price_per_hour: 100 };
    await h.allowed(ref.set({ ...base, image_base64: img(MAX) }), 'update, 200000 chars');
    await h.denied(ref.set({ ...base, image_base64: img(MAX + 1) }), 'update, 200001 chars');
  });

  it('I4 owner B (office B) is denied on office A: create and update, with and without image', async () => {
    await h.allowed(newRoom('ownerB').set(roomData({ office_id: 'officeB', image_base64: img(1000) })), 'control: own office');
    await h.denied(newRoom('ownerB').set(roomData({ image_base64: img(1000) })), 'create in office A with image');
    await h.denied(newRoom('ownerB').set(roomData()), 'create in office A without image');
    const base = { office_id: 'officeA', name: 'A3', type: 'desk', capacity: 8, amenities: ['wifi'], is_active: true, price_per_hour: 100 };
    await h.denied(t.db('ownerB').collection('rooms').doc('roomA3').set({ ...base, image_base64: img(1000) }), 'update room of office A with image');
  });

  it('I5 a normal user is denied: create and update, with and without image', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ image_base64: img(1000) })), 'control: owner A');
    await h.denied(newRoom('alice').set(roomData({ image_base64: img(1000) })), 'user create with image');
    await h.denied(newRoom('alice').set(roomData()), 'user create without image');
    const base = { office_id: 'officeA', name: 'A3', type: 'desk', capacity: 8, amenities: ['wifi'], is_active: true, price_per_hour: 100 };
    await h.denied(t.db('alice').collection('rooms').doc('roomA3').set({ ...base, image_base64: img(1000) }), 'user update with image');
  });

  it('I6 a non-string image is denied (number, list, map, boolean, null)', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ image_base64: img(100) })), 'control: string image');
    await h.denied(newRoom('ownerA').set(roomData({ image_base64: 12345 })), 'number');
    await h.denied(newRoom('ownerA').set(roomData({ image_base64: ['abc'] })), 'list');
    await h.denied(newRoom('ownerA').set(roomData({ image_base64: { data: 'abc' } })), 'map');
    await h.denied(newRoom('ownerA').set(roomData({ image_base64: true })), 'boolean');
    await h.denied(newRoom('ownerA').set(roomData({ image_base64: null })), 'null');
  });

  it('I7 other fields are still closed: an unknown field is denied, a missing required field is denied', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ image_base64: img(100) })), 'control');
    await h.denied(newRoom('ownerA').set(roomData({ image_url: 'http://x' })), 'unknown field image_url');
    const { name, ...withoutName } = roomData({ image_base64: img(100) });
    await h.denied(newRoom('ownerA').set(withoutName), 'required field name missing');
  });

  it('I8 booking create (8 slots), user cancel and owner cancel still work with a max-size image on the room', async () => {
    await t.env.withSecurityRulesDisabled(async (ctx) => {
      await ctx.firestore().collection('rooms').doc('roomA1').update({ image_base64: img(MAX) });
    });
    const alice = h.makeBooking({ id: 'img-alice', userId: 'alice', roomId: 'roomA1', startMs: h.at(10), n: 8 });
    await h.allowed(h.createBatch(t.db('alice'), alice), 'alice books 8 slots, room holds a 200000-char image');
    await h.allowed(h.cancelBatch(t.db('alice'), alice), 'alice cancels her own 8-slot booking');
    const bob = h.makeBooking({ id: 'img-bob', userId: 'bob', roomId: 'roomA1', startMs: h.at(10), n: 8 });
    await h.allowed(h.createBatch(t.db('bob'), bob), 'bob books the freed 8 slots');
    await h.allowed(h.cancelBatch(t.db('ownerA'), bob), 'owner A cancels bob\'s 8-slot booking');
    const state = await h.readState(t.env);
    assert.strictEqual(Object.keys(state.slots).length, 0, 'all slots must be gone after both cancellations');
    assert.strictEqual(state.bookings['img-alice'].status, 'cancelled');
    assert.strictEqual(state.bookings['img-bob'].status, 'cancelled');
  });
});
