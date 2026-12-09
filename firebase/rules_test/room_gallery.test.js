'use strict';
const assert = require('assert');
const h = require('./helpers');

const MAX_ITEM = 200000;
const MAX_TOTAL = 900000;
const img = (n, ch = 'A') => ch.repeat(n);

const roomData = (over = {}) => ({
  office_id: 'officeA',
  name: 'Gallery room',
  type: 'desk',
  capacity: 2,
  amenities: ['wifi'],
  is_active: true,
  price_per_hour: 100,
  ...over,
});
const base = { office_id: 'officeA', name: 'A3', type: 'desk', capacity: 8, amenities: ['wifi'], is_active: true, price_per_hour: 100 };

describe('Room gallery (rules v3): count, item size, total size, legacy field, who may write', function () {
  const t = h.useEmulator();
  const newRoom = (uid) => t.db(uid).collection('rooms').doc();
  const roomA3 = (uid) => t.db(uid).collection('rooms').doc('roomA3');

  it('I9 owner A creates rooms with 0, 1, 2, 3, 4 and 5 images → ALLOWED (5 is not required)', async () => {
    await h.allowed(newRoom('ownerA').set(roomData()), 'no field');
    await h.allowed(newRoom('ownerA').set(roomData({ images_base64: [] })), 'empty list');
    for (let n = 1; n <= 5; n++) {
      const list = Array.from({ length: n }, (_, i) => img(1000, String.fromCharCode(65 + i)));
      await h.allowed(newRoom('ownerA').set(roomData({ images_base64: list })), `${n} image(s)`);
    }
  });

  it('I10 count limit: 5 images → ALLOWED, 6 images → DENIED (create and update)', async () => {
    const five = Array.from({ length: 5 }, () => img(100));
    const six = Array.from({ length: 6 }, () => img(100));
    await h.allowed(newRoom('ownerA').set(roomData({ images_base64: five })), 'create, 5 images');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: six })), 'create, 6 images');
    await h.allowed(roomA3('ownerA').set({ ...base, images_base64: five }), 'update, 5 images');
    await h.denied(roomA3('ownerA').set({ ...base, images_base64: six }), 'update, 6 images');
  });

  it('I11 item rules: 200000 chars → ALLOWED, 200001 → DENIED; non-string items and a non-list → DENIED', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ images_base64: [img(MAX_ITEM)] })), 'one item of 200000');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: [img(MAX_ITEM + 1)] })), 'one item of 200001');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: [img(100), img(MAX_ITEM + 1)] })), 'second item of 200001');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: [img(100), img(100), img(100), img(100), img(MAX_ITEM + 1)] })), 'fifth item of 200001');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: [12345] })), 'number item');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: [img(100), null] })), 'null item');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: [img(100), { data: 'abc' }] })), 'map item');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: img(100) })), 'a string instead of a list');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: null })), 'null instead of a list');
  });

  it('I12 total limit: exactly 900000 characters → ALLOWED, 900001 → DENIED (create and update)', async () => {
    const ok1 = [img(MAX_ITEM), img(MAX_ITEM), img(MAX_ITEM), img(MAX_ITEM), img(100000)];
    const bad1 = [img(MAX_ITEM), img(MAX_ITEM), img(MAX_ITEM), img(MAX_ITEM), img(100001)];
    const ok2 = Array.from({ length: 5 }, () => img(180000));
    const bad2 = [img(180000), img(180000), img(180000), img(180000), img(180001)];
    await h.allowed(newRoom('ownerA').set(roomData({ images_base64: ok1 })), 'create, total 900000 (4 x 200000 + 100000)');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: bad1 })), 'create, total 900001');
    await h.allowed(newRoom('ownerA').set(roomData({ images_base64: ok2 })), 'create, total 900000 (5 x 180000)');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: bad2 })), 'create, total 900001 (4 x 180000 + 180001)');
    await h.allowed(roomA3('ownerA').set({ ...base, images_base64: ok1 }), 'update, total 900000');
    await h.denied(roomA3('ownerA').set({ ...base, images_base64: bad1 }), 'update, total 900001');
  });

  it('I13 legacy field: image_base64 alone still ALLOWED; both fields together DENIED; migration to the list ALLOWED', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ image_base64: img(1000) })), 'legacy field alone');
    await h.allowed(newRoom('ownerA').set(roomData({ images_base64: [img(1000)] })), 'list alone');
    await h.denied(newRoom('ownerA').set(roomData({ image_base64: img(1000), images_base64: [img(1000)] })), 'both fields (create)');
    await h.denied(newRoom('ownerA').set(roomData({ image_base64: img(1000), images_base64: [] })), 'both fields, empty list (create)');
    await h.allowed(roomA3('ownerA').set({ ...base, image_base64: img(500) }), 'update: legacy single image');
    await h.denied(roomA3('ownerA').set({ ...base, image_base64: img(500), images_base64: [img(500)] }), 'update: both fields');
    await h.allowed(roomA3('ownerA').set({ ...base, images_base64: [img(500), img(600)] }), 'update: migrate to the list');
    const snap = await t.db('alice').collection('rooms').doc('roomA3').get();
    assert.strictEqual(snap.data().image_base64, undefined, 'the legacy field must be gone after migration');
    assert.strictEqual(snap.data().images_base64.length, 2);
  });

  it('I14 other fields stay closed: unknown field and missing required field DENIED, with a valid gallery as control', async () => {
    await h.allowed(newRoom('ownerA').set(roomData({ images_base64: [img(100)] })), 'control');
    await h.denied(newRoom('ownerA').set(roomData({ images_base64: [img(100)], images: [img(100)] })), 'unknown field images');
    const { name, ...withoutName } = roomData({ images_base64: [img(100)] });
    await h.denied(newRoom('ownerA').set(withoutName), 'required field name missing');
  });

  it('I15 who may write: owner B (office B) and a normal user are DENIED on office A with a gallery; owner B is allowed in office B', async () => {
    const list = [img(1000), img(1000)];
    await h.allowed(newRoom('ownerB').set(roomData({ office_id: 'officeB', images_base64: list })), 'control: owner B in his own office');
    await h.allowed(newRoom('ownerA').set(roomData({ images_base64: list })), 'control: owner A in office A');
    await h.denied(newRoom('ownerB').set(roomData({ images_base64: list })), 'owner B creates in office A');
    await h.denied(roomA3('ownerB').set({ ...base, images_base64: list }), 'owner B updates a room of office A');
    await h.denied(newRoom('alice').set(roomData({ images_base64: list })), 'user creates with gallery');
    await h.denied(roomA3('alice').set({ ...base, images_base64: list }), 'user updates with gallery');
  });

  it('I16 reorder, remove one and add one → ALLOWED, and the stored order is kept', async () => {
    const a = img(300, 'A'), b = img(300, 'B'), c = img(300, 'C'), d = img(300, 'D');
    await h.allowed(roomA3('ownerA').set({ ...base, images_base64: [a, b, c] }), 'start: A B C');
    await h.allowed(roomA3('ownerA').set({ ...base, images_base64: [c, a, b] }), 'reorder: C A B');
    let snap = await t.db('alice').collection('rooms').doc('roomA3').get();
    assert.deepStrictEqual(snap.data().images_base64.map((s) => s[0]), ['C', 'A', 'B']);
    await h.allowed(roomA3('ownerA').set({ ...base, images_base64: [c, b, d] }), 'remove A, add D: C B D');
    snap = await t.db('alice').collection('rooms').doc('roomA3').get();
    assert.deepStrictEqual(snap.data().images_base64.map((s) => s[0]), ['C', 'B', 'D']);
    await h.allowed(roomA3('ownerA').set(base), 'remove all images');
    snap = await t.db('alice').collection('rooms').doc('roomA3').get();
    assert.strictEqual(snap.data().images_base64, undefined);
  });

  it('I17 booking create (8 slots), user cancel and owner cancel still work with a 900000-character gallery on the room', async () => {
    await t.env.withSecurityRulesDisabled(async (ctx) => {
      await ctx.firestore().collection('rooms').doc('roomA1').update({
        images_base64: [img(180000), img(180000), img(180000), img(180000), img(180000)],
      });
    });
    const alice = h.makeBooking({ id: 'gal-alice', userId: 'alice', roomId: 'roomA1', startMs: h.at(10), n: 8 });
    await h.allowed(h.createBatch(t.db('alice'), alice), 'alice books 8 slots, room holds a 900000-char gallery');
    await h.allowed(h.cancelBatch(t.db('alice'), alice), 'alice cancels her own 8-slot booking');
    const bob = h.makeBooking({ id: 'gal-bob', userId: 'bob', roomId: 'roomA1', startMs: h.at(10), n: 8 });
    await h.allowed(h.createBatch(t.db('bob'), bob), 'bob books the freed 8 slots');
    await h.allowed(h.cancelBatch(t.db('ownerA'), bob), "owner A cancels bob's 8-slot booking");
    const state = await h.readState(t.env);
    assert.strictEqual(Object.keys(state.slots).length, 0, 'all slots must be gone after both cancellations');
    assert.strictEqual(state.bookings['gal-alice'].status, 'cancelled');
    assert.strictEqual(state.bookings['gal-bob'].status, 'cancelled');
  });
});
