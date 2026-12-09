'use strict';
const assert = require('assert');
const h = require('./helpers');

describe('Reading bookings (rules do not filter: queries must be provable)', function () {
  const t = h.useEmulator();
  let aliceBooking;
  let bobBooking;

  beforeEach(async () => {
    aliceBooking = h.makeBooking({ id: 'alice-1', userId: 'alice', roomId: 'roomA1', startMs: h.at(10), n: 2 });
    bobBooking = h.makeBooking({ id: 'bob-1', userId: 'bob', roomId: 'roomA1', startMs: h.at(12), n: 2 });
    await h.seedBooking(t.env, aliceBooking);
    await h.seedBooking(t.env, bobBooking);
  });

  it('A1 Alice reads her own booking → ALLOWED', () =>
    h.allowed(t.db('alice').collection('bookings').doc('alice-1').get(), 'A1 get'));

  it('A1b Alice queries bookings where user_id == alice → ALLOWED', async () => {
    const snap = await h.allowed(t.db('alice').collection('bookings').where('user_id', '==', 'alice').get(), 'A1b');
    assert.strictEqual(snap.size, 1);
  });

  it('A2 Alice reads Bob\'s booking → DENIED', () =>
    h.denied(t.db('alice').collection('bookings').doc('bob-1').get(), 'A2 get'));

  it('A2b Alice queries bookings where user_id == bob → DENIED', () =>
    h.denied(t.db('alice').collection('bookings').where('user_id', '==', 'bob').get(), 'A2b'));

  it('A2c Alice queries ALL bookings (no filter) → DENIED', () =>
    h.denied(t.db('alice').collection('bookings').get(), 'A2c'));

  it('A3 Owner A reads a single booking of office A → ALLOWED', () =>
    h.allowed(t.db('ownerA').collection('bookings').doc('alice-1').get(), 'A3 get'));

  it('A3b Owner A queries bookings where office_id == officeA → ALLOWED', async () => {
    const snap = await h.allowed(t.db('ownerA').collection('bookings').where('office_id', '==', 'officeA').get(), 'A3b');
    assert.strictEqual(snap.size, 2);
  });

  it('A4 Owner B reads a single booking of office A → DENIED', () =>
    h.denied(t.db('ownerB').collection('bookings').doc('alice-1').get(), 'A4 get'));

  it('A4b Owner B queries bookings where office_id == officeA → DENIED', () =>
    h.denied(t.db('ownerB').collection('bookings').where('office_id', '==', 'officeA').get(), 'A4b'));

  it('A4c Owner B queries bookings of his own office B → ALLOWED (empty result)', async () => {
    const snap = await h.allowed(t.db('ownerB').collection('bookings').where('office_id', '==', 'officeB').get(), 'A4c');
    assert.strictEqual(snap.size, 0);
  });

  it('A9 a signed-in user reads offices, rooms and slots → ALLOWED', async () => {
    await h.allowed(t.db('alice').collection('offices').doc('officeA').get(), 'office');
    await h.allowed(t.db('alice').collection('rooms').doc('roomA1').get(), 'room');
    await h.allowed(t.db('alice').collection('rooms').get(), 'rooms list');
    await h.allowed(
      t.db('alice').collection('slots').where('room_id', '==', 'roomA1').get(),
      'slots of a room'
    );
  });

  it('A10 unauthenticated reads of offices, rooms, bookings, slots → DENIED', async () => {
    const anon = t.db(null);
    await h.denied(anon.collection('offices').doc('officeA').get(), 'office');
    await h.denied(anon.collection('rooms').doc('roomA1').get(), 'room');
    await h.denied(anon.collection('bookings').doc('alice-1').get(), 'booking');
    await h.denied(anon.collection('slots').doc(aliceBooking.slotIds[0]).get(), 'slot');
  });
});

describe('Owner authorization is per office (rooms)', function () {
  const t = h.useEmulator();
  const newRoom = (officeId, over = {}) => ({
    office_id: officeId,
    name: 'New room',
    type: 'desk',
    capacity: 1,
    amenities: [],
    is_active: true,
    price_per_hour: 100,
    ...over,
  });

  it('A5a Owner A creates a room in his own office A → ALLOWED', () =>
    h.allowed(t.db('ownerA').collection('rooms').doc('roomA9').set(newRoom('officeA')), 'A5a'));

  it('A5b Owner B creates a room in office A → DENIED', () =>
    h.denied(t.db('ownerB').collection('rooms').doc('roomX').set(newRoom('officeA')), 'A5b'));

  it('A5c a plain user (Alice) creates a room in office A → DENIED', () =>
    h.denied(t.db('alice').collection('rooms').doc('roomX').set(newRoom('officeA')), 'A5c'));

  it('A5d Owner B edits room A1 (office A) → DENIED', () =>
    h.denied(
      t.db('ownerB').collection('rooms').doc('roomA1').set(newRoom('officeA', { name: 'Hacked', type: 'meeting_room' })),
      'A5d'
    ));

  it('A5e Owner B moves his own room B1 into office A → DENIED', () =>
    h.denied(
      t.db('ownerB').collection('rooms').doc('roomB1').update({ office_id: 'officeA' }),
      'A5e'
    ));

  it('A5f Owner A edits and deactivates his room A1 → ALLOWED', async () => {
    await h.allowed(t.db('ownerA').collection('rooms').doc('roomA1').update({ name: 'A1 renamed' }), 'edit');
    await h.allowed(t.db('ownerA').collection('rooms').doc('roomA1').update({ is_active: false }), 'deactivate');
  });

  it('A5g office_id of a room cannot change even for an owner of both offices → DENIED', async () => {
    await t.env.withSecurityRulesDisabled(async (ctx) => {
      await ctx.firestore().collection('offices').doc('officeA2').set({
        name: 'Office A2',
        address: 'Giza',
        owner_id: 'ownerA',
        time_zone: 'Africa/Cairo',
        opening_time: '08:00',
        closing_time: '20:00',
      });
    });
    await h.denied(t.db('ownerA').collection('rooms').doc('roomA1').update({ office_id: 'officeA2' }), 'A5g');
  });

  it('A5h invalid room data (capacity 0, unknown type) → DENIED', async () => {
    await h.denied(t.db('ownerA').collection('rooms').doc('r1').set(newRoom('officeA', { capacity: 0 })), 'capacity 0');
    await h.denied(t.db('ownerA').collection('rooms').doc('r2').set(newRoom('officeA', { type: 'spaceship' })), 'type');
  });

  it('A5i only the owner of the room\'s office deletes a room (rules v7); other owner, user and anonymous → DENIED', async () => {
    await h.denied(t.db('ownerB').collection('rooms').doc('roomA1').delete(), 'A5i other owner');
    await h.denied(t.db('alice').collection('rooms').doc('roomA1').delete(), 'A5i user');
    await h.denied(t.db(null).collection('rooms').doc('roomA1').delete(), 'A5i anonymous');
    await h.allowed(t.db('ownerA').collection('rooms').doc('roomA1').get(), 'control: the room is still there');
    await h.allowed(t.db('ownerA').collection('rooms').doc('roomA1').delete(), 'A5i owner deletes his room');
    const gone = await t.db('ownerA').collection('rooms').doc('roomA1').get();
    assert.strictEqual(gone.exists, false, 'the room is gone');
  });

  it('A5j offices: other owner, plain user and owner_id change are DENIED, and so is a delete by anyone but the owner (rules v4; see office_write.test.js for the allowed writes)', async () => {
    const office = (db) => db.collection('offices').doc('officeA');
    await h.denied(office(t.db('ownerB')).update({ name: 'X' }), 'other owner edits');
    await h.denied(office(t.db('alice')).update({ name: 'X' }), 'user edits');
    await h.denied(office(t.db('ownerA')).update({ owner_id: 'alice' }), 'steal');
    await h.denied(office(t.db('ownerB')).delete(), 'other owner deletes');
    await h.denied(office(t.db('alice')).delete(), 'user deletes');
    await h.denied(t.db('alice').collection('offices').doc('officeN').set({ name: 'N', owner_id: 'alice' }), 'incomplete create');
  });
});

describe('Owner B cannot touch office A bookings', function () {
  const t = h.useEmulator();
  let b;

  beforeEach(async () => {
    const base = h.floorSlot(Date.now());
    b = h.makeBooking({ id: 'A-future', userId: 'alice', roomId: 'roomA1', startMs: base + 4 * h.SLOT_MS, n: 2 });
    await h.seedBooking(t.env, b);
  });

  it('A6a Owner B cancels a booking of office A → DENIED', async () => {
    await h.denied(h.cancelBatch(t.db('ownerB'), b), 'A6a');
    const st = await h.readState(t.env);
    assert.strictEqual(st.bookings[b.id].status, 'confirmed');
    assert.strictEqual(Object.keys(st.slots).length, 2);
  });

  it('A6b Owner B deletes the slots of a booking of office A → DENIED', () =>
    h.denied(t.db('ownerB').collection('slots').doc(b.slotIds[0]).delete(), 'A6b'));

  it('A6c Owner A cancels the same booking → ALLOWED (control)', async () => {
    await h.allowed(h.cancelBatch(t.db('ownerA'), b), 'A6c');
  });
});

describe('Users, roles and forbidden updates', function () {
  const t = h.useEmulator();
  let b;

  beforeEach(async () => {
    const base = h.floorSlot(Date.now());
    b = h.makeBooking({ id: 'U-future', userId: 'alice', roomId: 'roomA1', startMs: base + 4 * h.SLOT_MS, n: 2 });
    await h.seedBooking(t.env, b);
  });

  it('A8a user creates her own profile with role user → ALLOWED', () =>
    h.allowed(
      t.db('carol').collection('users').doc('carol').set({
        name: 'Carol',
        email: 'carol@test.dev',
        role: 'user',
        created_at: h.Timestamp.fromMillis(Date.now()),
      }),
      'A8a'
    ));

  it('A8b user creates her own profile with role owner → ALLOWED (rules v4; was DENIED under v1 to v3)', () =>
    h.allowed(
      t.db('carol').collection('users').doc('carol').set({
        name: 'Carol',
        email: 'carol@test.dev',
        role: 'owner',
        created_at: h.Timestamp.fromMillis(Date.now()),
      }),
      'A8b'
    ));

  it('A8c user changes her own role → DENIED', () =>
    h.denied(t.db('alice').collection('users').doc('alice').update({ role: 'owner' }), 'A8c'));

  it('A8d user changes her own name → ALLOWED; reads another user → DENIED', async () => {
    await h.allowed(t.db('alice').collection('users').doc('alice').update({ name: 'Alice B.' }), 'name');
    await h.denied(t.db('alice').collection('users').doc('bob').get(), 'read other user');
  });

  it('A8e nobody deletes a booking (user, owner of the office) → DENIED', async () => {
    await h.denied(t.db('alice').collection('bookings').doc(b.id).delete(), 'user');
    await h.denied(t.db('ownerA').collection('bookings').doc(b.id).delete(), 'owner');
  });

  it('A8f nobody updates a slot document → DENIED', async () => {
    await h.denied(
      t.db('alice').collection('slots').doc(b.slotIds[0]).update({ user_id: 'bob' }),
      'slot update'
    );
  });

  it('A8g user cancels another user\'s booking (Bob cancels Alice\'s) → DENIED', async () => {
    await h.denied(h.cancelBatch(t.db('bob'), b), 'A8g');
  });

  it('A8h cancelling while also changing start_time / user_id → DENIED', async () => {
    await h.denied(
      h.cancelBatch(t.db('alice'), b, { fields: { start_time: h.Timestamp.fromMillis(h.at(20)) } }),
      'start_time'
    );
    await h.denied(h.cancelBatch(t.db('alice'), b, { fields: { user_id: 'bob' } }), 'user_id');
    await h.denied(h.cancelBatch(t.db('alice'), b, { fields: { is_vip: true } }), 'extra field');
  });

  it('A8i update without cancelling (changing only slot_count or status stays confirmed) → DENIED', async () => {
    await h.denied(t.db('alice').collection('bookings').doc(b.id).update({ slot_count: 1 }), 'slot_count');
    await h.denied(t.db('alice').collection('bookings').doc(b.id).update({ status: 'confirmed' }), 'no-op status');
  });

  it('A8j a cancelled booking cannot be changed again or re-confirmed → DENIED', async () => {
    await h.allowed(h.cancelBatch(t.db('alice'), b), 'cancel');
    await h.denied(t.db('alice').collection('bookings').doc(b.id).update({ status: 'confirmed' }), 're-confirm');
    await h.denied(
      t.db('alice').collection('bookings').doc(b.id).update({ status: 'cancelled', cancelled_at: h.FieldValue.serverTimestamp() }),
      'cancel twice'
    );
  });

  it('A10b unauthenticated create/update/delete anywhere → DENIED', async () => {
    const anon = t.db(null);
    await h.denied(anon.collection('rooms').doc('roomA1').update({ name: 'x' }), 'room update');
    await h.denied(anon.collection('users').doc('alice').update({ name: 'x' }), 'user update');
    await h.denied(anon.collection('bookings').doc(b.id).delete(), 'booking delete');
  });
});
