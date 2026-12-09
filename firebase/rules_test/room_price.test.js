'use strict';
const assert = require('assert');
const h = require('./helpers');

const MAX_PRICE = 100000;
const MIN_PRICE = 25;
const img = (n, ch = 'A') => ch.repeat(n);

const roomData = (over = {}) => ({
  office_id: 'officeA',
  name: 'Priced room',
  type: 'desk',
  capacity: 2,
  amenities: ['wifi'],
  is_active: true,
  ...over,
});
const base = { office_id: 'officeA', name: 'A3', type: 'desk', capacity: 8, amenities: ['wifi'], is_active: true };

describe('Room price (rules v9): required int 25 to 100000, who may write, nothing else changes', function () {
  const t = h.useEmulator();
  const newRoom = (uid) => t.db(uid).collection('rooms').doc();
  const roomA3 = (uid) => t.db(uid).collection('rooms').doc('roomA3');

  it('P1 owner creates a room with 25, 150 and 100000 → ALLOWED; without a price, or with 1 to 24 → DENIED', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ price_per_hour: MIN_PRICE })), 'price 25');
    await h.allowed(newRoom('ownerA').set(roomData({ price_per_hour: 150 })), 'price 150');
    await h.allowed(newRoom('ownerA').set(roomData({ price_per_hour: MAX_PRICE })), 'price 100000');
    await h.denied(newRoom('ownerA').set(roomData()), 'no price');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: MIN_PRICE - 1 })), 'price 24');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: 1 })), 'price 1');
  });

  it('P2 price out of range: 100001, 24, 0 and -1 → DENIED (100000 and 25 allowed as controls)', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ price_per_hour: MAX_PRICE })), 'control: 100000');
    await h.allowed(newRoom('ownerA').set(roomData({ price_per_hour: MIN_PRICE })), 'control: 25');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: MAX_PRICE + 1 })), 'create, 100001');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: MIN_PRICE - 1 })), 'create, 24');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: 0 })), 'create, 0');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: -1 })), 'create, -1');
    await h.denied(roomA3('ownerA').set({ ...base, price_per_hour: MAX_PRICE + 1 }), 'update, 100001');
    await h.denied(roomA3('ownerA').set({ ...base, price_per_hour: MIN_PRICE - 1 }), 'update, 24');
    await h.denied(roomA3('ownerA').set({ ...base, price_per_hour: 0 }), 'update, 0');
  });

  it('P3 price of the wrong type → DENIED: 150.5, "150", true, null, [150], {} (150 allowed as control)', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ price_per_hour: 150 })), 'control: int 150');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: 150.5 })), 'decimal 150.5');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: '150' })), 'string "150"');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: true })), 'boolean');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: null })), 'null');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: [150] })), 'list');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: { amount: 150 } })), 'map');
  });

  it('P4 update: the owner adds and changes the price → ALLOWED; removing it or going below 25 → DENIED; other owner and plain user → DENIED', async () => {
    await h.allowed(roomA3('ownerA').set({ ...base, price_per_hour: 120 }), 'owner A adds a price');
    await h.allowed(roomA3('ownerA').set({ ...base, price_per_hour: 200 }), 'owner A changes it');
    await h.denied(roomA3('ownerA').set({ ...base }), 'owner A removes the price');
    await h.denied(roomA3('ownerA').set({ ...base, price_per_hour: MIN_PRICE - 1 }), 'owner A sets 24');
    await h.denied(roomA3('ownerB').set({ ...base, price_per_hour: 50 }), 'owner B sets a price on A3');
    await h.denied(roomA3('alice').set({ ...base, price_per_hour: 50 }), 'a user sets a price on A3');
    const snap = await t.db('alice').collection('rooms').doc('roomA3').get();
    assert.strictEqual(snap.data().price_per_hour, 200, 'the denied writes must not change the price');
  });

  it('P4b an old room without a price (or with 1 to 24) can still be switched on or off; any other edit needs a valid price', async () => {
    await h.allowed(roomA3('ownerA').set({ ...base, is_active: false }), 'switch an old room off');
    await h.allowed(roomA3('ownerA').set({ ...base, is_active: true }), 'switch it on again');
    await h.denied(roomA3('ownerA').set({ ...base, name: 'Renamed' }), 'rename without a price');
    await h.denied(roomA3('ownerA').set({ ...base, capacity: 9 }), 'change capacity without a price');
    await h.denied(roomA3('ownerB').set({ ...base, is_active: false }), 'other owner switches it off');
    await h.allowed(roomA3('ownerA').set({ ...base, name: 'Renamed', price_per_hour: 80 }), 'rename together with a valid price');
  });

  it('P5 unknown fields next to the price are still DENIED: currency, price (price_per_hour allowed as control)', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ price_per_hour: 150 })), 'control');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: 150, currency: 'EGP' })), 'currency field');
    await h.denied(newRoom('ownerA').set(roomData({ price: 150 })), 'field named price');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: 150, total: 300 })), 'total field');
  });

  it('P6 price together with the gallery: 900000 chars + price → ALLOWED; both image fields or over 900000 → DENIED', async () => {
    const five = (n) => Array.from({ length: 5 }, () => img(n));
    await h.allowed(newRoom('ownerA').set(roomData({ price_per_hour: 150, images_base64: five(180000) })), 'control: 5 × 180000 + price');
    await h.denied(newRoom('ownerA').set(roomData({
      price_per_hour: 150,
      images_base64: [img(180000), img(180000), img(180000), img(180000), img(180001)],
    })), 'total 900001 + price');
    await h.denied(newRoom('ownerA').set(roomData({
      price_per_hour: 150, image_base64: img(100), images_base64: [img(100)],
    })), 'both image fields + price');
    await h.denied(newRoom('ownerA').set(roomData({ price_per_hour: 150, images_base64: [img(200001)] })), 'one item of 200001 + price');
  });

  it('P7 booking create (8 slots), user cancel and owner cancel still work on a room with a price and a 900000-character gallery', async () => {
    await t.env.withSecurityRulesDisabled(async (ctx) => {
      await ctx.firestore().collection('rooms').doc('roomA1').update({
        price_per_hour: MAX_PRICE,
        images_base64: [img(180000), img(180000), img(180000), img(180000), img(180000)],
      });
    });
    const alice = h.makeBooking({ id: 'price-alice', userId: 'alice', roomId: 'roomA1', startMs: h.at(10), n: 8 });
    await h.allowed(h.createBatch(t.db('alice'), alice), 'alice books 8 slots on a priced room with a full gallery');
    await h.allowed(h.cancelBatch(t.db('alice'), alice), 'alice cancels her own 8-slot booking');
    const bob = h.makeBooking({ id: 'price-bob', userId: 'bob', roomId: 'roomA1', startMs: h.at(10), n: 8 });
    await h.allowed(h.createBatch(t.db('bob'), bob), 'bob books the freed 8 slots');
    await h.allowed(h.cancelBatch(t.db('ownerA'), bob), "owner A cancels bob's 8-slot booking");
    const state = await h.readState(t.env);
    assert.strictEqual(Object.keys(state.slots).length, 0, 'all slots must be gone after both cancellations');
    assert.strictEqual(state.bookings['price-alice'].status, 'cancelled');
    assert.strictEqual(state.bookings['price-bob'].status, 'cancelled');
  });
});
