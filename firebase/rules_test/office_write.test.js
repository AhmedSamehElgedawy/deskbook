'use strict';
const assert = require('assert');
const h = require('./helpers');

const office = (over = {}) => ({
  name: 'My office',
  address: 'Zamalek, Cairo',
  owner_id: 'ownerN',
  opening_time: '08:00',
  closing_time: '20:00',
  ...over,
});
const text = (n) => 'x'.repeat(n);

describe('Office writes (rules v4)', function () {
  const t = h.useEmulator();
  const offices = (uid) => t.db(uid).collection('offices');

  it('O1 an owner creates an office for himself, with and without time_zone → ALLOWED', async () => {
    await h.allowed(offices('ownerN').doc('n1').set(office()), 'without time_zone');
    await h.allowed(offices('ownerN').doc('n2').set(office({ time_zone: 'Africa/Cairo' })), 'with time_zone');
    await h.allowed(offices('alice').doc('n3').set(office({ owner_id: 'alice' })), 'a user-role account for himself');
  });

  it('O2 create with someone else as owner_id, or without signing in → DENIED', async () => {
    await h.allowed(offices('ownerN').doc('n1').set(office()), 'control: own uid');
    await h.denied(offices('ownerN').doc('n2').set(office({ owner_id: 'ownerA' })), "owner_id is another owner");
    await h.denied(offices('ownerN').doc('n3').set(office({ owner_id: 'alice' })), 'owner_id is a user');
    await h.denied(offices(null).doc('n4').set(office()), 'not signed in');
  });

  it('O3 shape: unknown field, missing fields, wrong types and sizes → DENIED (limits themselves ALLOWED)', async () => {
    await h.allowed(offices('ownerN').doc('ok1').set(office({ name: text(80), address: text(200), time_zone: text(64) })), 'control: all maximums');
    await h.allowed(offices('ownerN').doc('ok2').set(office({ name: 'a', address: 'b' })), 'control: all minimums');
    await h.denied(offices('ownerN').doc('b1').set(office({ extra: 'x' })), 'unknown field');
    for (const missing of ['name', 'address', 'owner_id', 'opening_time', 'closing_time']) {
      const doc = office();
      delete doc[missing];
      await h.denied(offices('ownerN').doc(`m-${missing}`).set(doc), `missing ${missing}`);
    }
    await h.denied(offices('ownerN').doc('b2').set(office({ name: '' })), 'empty name');
    await h.denied(offices('ownerN').doc('b3').set(office({ name: text(81) })), 'name of 81 characters');
    await h.denied(offices('ownerN').doc('b4').set(office({ address: '' })), 'empty address');
    await h.denied(offices('ownerN').doc('b5').set(office({ address: text(201) })), 'address of 201 characters');
    await h.denied(offices('ownerN').doc('b6').set(office({ name: 5 })), 'name is a number');
    await h.denied(offices('ownerN').doc('b7').set(office({ address: ['a'] })), 'address is a list');
    await h.denied(offices('ownerN').doc('b8').set(office({ time_zone: text(65) })), 'time_zone of 65 characters');
    await h.denied(offices('ownerN').doc('b9').set(office({ time_zone: 3 })), 'time_zone is a number');
  });

  it('O4 times: HH:mm only, opening before closing → DENIED otherwise', async () => {
    await h.allowed(offices('ownerN').doc('t1').set(office({ opening_time: '00:00', closing_time: '23:59' })), 'control: widest valid pair');
    await h.allowed(offices('ownerN').doc('t2').set(office({ opening_time: '09:30', closing_time: '09:31' })), 'control: one minute apart');
    for (const bad of ['8:00', '24:00', '08:60', '0800', '08:00:00', ' 08:00', 'ab:cd', '']) {
      await h.denied(offices('ownerN').doc('tb').set(office({ opening_time: bad })), `opening_time "${bad}"`);
      await h.denied(offices('ownerN').doc('tb').set(office({ closing_time: bad })), `closing_time "${bad}"`);
    }
    await h.denied(offices('ownerN').doc('t3').set(office({ opening_time: '20:00', closing_time: '20:00' })), 'opening equals closing');
    await h.denied(offices('ownerN').doc('t4').set(office({ opening_time: '21:00', closing_time: '08:00' })), 'opening after closing');
    await h.denied(offices('ownerN').doc('t5').set(office({ opening_time: 800, closing_time: 2000 })), 'times as numbers');
  });

  it('O5 the owner edits name, address and times with update(); time_zone and owner_id stay → ALLOWED', async () => {
    await h.allowed(
      offices('ownerA').doc('officeA').update({ name: 'Renamed', address: 'New street', opening_time: '07:30', closing_time: '18:00' }),
      'edit four fields'
    );
    const snap = await t.db('alice').collection('offices').doc('officeA').get();
    assert.strictEqual(snap.data().name, 'Renamed');
    assert.strictEqual(snap.data().opening_time, '07:30');
    assert.strictEqual(snap.data().time_zone, 'Africa/Cairo', 'time_zone must be kept');
    assert.strictEqual(snap.data().owner_id, 'ownerA');
    await h.denied(offices('ownerA').doc('officeA').update({ name: '' }), 'empty name');
    await h.denied(offices('ownerA').doc('officeA').update({ opening_time: '19:00' }), 'opening after closing (18:00)');
    await h.denied(offices('ownerA').doc('officeA').update({ extra: 1 }), 'unknown field');
  });

  it('O6 other owner and plain user cannot edit; owner_id can never change → DENIED', async () => {
    await h.allowed(offices('ownerA').doc('officeA').update({ name: 'Mine' }), 'control: the owner');
    await h.denied(offices('ownerB').doc('officeA').update({ name: 'Taken' }), 'other owner edits');
    await h.denied(offices('alice').doc('officeA').update({ name: 'Taken' }), 'user edits');
    await h.denied(offices('ownerB').doc('officeA').update({ owner_id: 'ownerB' }), 'other owner takes over');
    await h.denied(offices('ownerA').doc('officeA').update({ owner_id: 'ownerB' }), 'owner hands the office to another uid');
    await h.denied(offices('ownerA').doc('officeA').update({ owner_id: 'alice' }), 'owner hands the office to a user');
    await h.denied(offices(null).doc('officeA').update({ name: 'Taken' }), 'not signed in');
    await h.denied(offices('ownerB').doc('officeA').set(office({ owner_id: 'ownerB' })), 'overwrite of an existing office by set()');
  });

  it('O7 only the owner deletes his office (rules v7); other owner, user and anonymous → DENIED; reads stay allowed', async () => {
    await h.allowed(offices('alice').doc('officeA').get(), 'control: any signed-in user reads');
    await h.denied(offices(null).doc('officeA').get(), 'anonymous read');
    await h.denied(offices('ownerB').doc('officeA').delete(), 'other owner deletes');
    await h.denied(offices('alice').doc('officeA').delete(), 'user deletes');
    await h.denied(offices(null).doc('officeA').delete(), 'anonymous deletes');
    await h.allowed(offices('ownerA').doc('officeA').delete(), 'owner deletes his office');
    const gone = await offices('alice').doc('officeA').get();
    assert.strictEqual(gone.exists, false, 'the office is gone');
  });

  it('O7b deleting an office with 25 rooms the way the app does it (10 documents per write, office last) → ALLOWED; other owner → DENIED', async () => {
    await h.allowed(offices('ownerN').doc('big').set(office()), 'office');
    const room = { office_id: 'big', name: 'R', type: 'desk', capacity: 2, amenities: [], is_active: true, price_per_hour: 100 };
    const ids = Array.from({ length: 25 }, (_, i) => `big-room-${i}`);
    for (let i = 0; i < ids.length; i += 10) {
      const batch = t.db('ownerN').batch();
      ids.slice(i, i + 10).forEach((id) => batch.set(t.db('ownerN').collection('rooms').doc(id), room));
      await h.allowed(batch.commit(), `create rooms ${i}..${i + 9}`);
    }
    const refs = [...ids.map((id) => ['rooms', id]), ['offices', 'big']];
    const writeChunk = (uid, chunk) => {
      const db = t.db(uid);
      const batch = db.batch();
      chunk.forEach(([col, id]) => batch.delete(db.collection(col).doc(id)));
      return batch.commit();
    };
    await h.denied(writeChunk('ownerB', refs.slice(0, 10)), 'other owner deletes the first 10 rooms');
    for (let i = 0; i < refs.length; i += 10) {
      await h.allowed(writeChunk('ownerN', refs.slice(i, i + 10)), `owner deletes documents ${i}..${i + 9}`);
    }
    for (const id of ids) {
      const snap = await t.db('alice').collection('rooms').doc(id).get();
      assert.strictEqual(snap.exists, false, `${id} is gone`);
    }
    const gone = await offices('alice').doc('big').get();
    assert.strictEqual(gone.exists, false, 'the office is gone');
  });

  it('O8 sign-up: role user and role owner → ALLOWED; other roles, a role change and other shapes → DENIED', async () => {
    const profile = (role, extra = {}) => ({
      name: 'New',
      email: 'new@test.dev',
      role,
      created_at: h.Timestamp.fromMillis(Date.now()),
      ...extra,
    });
    await h.allowed(t.db('u1').collection('users').doc('u1').set(profile('user')), 'role user');
    await h.allowed(t.db('u2').collection('users').doc('u2').set(profile('owner')), 'role owner');
    await h.denied(t.db('u3').collection('users').doc('u3').set(profile('admin')), 'role admin');
    await h.denied(t.db('u4').collection('users').doc('u4').set(profile('Owner')), 'role Owner (case)');
    await h.denied(t.db('u5').collection('users').doc('u5').set(profile(['owner'])), 'role as a list');
    await h.denied(t.db('u6').collection('users').doc('u6').set(profile('owner', { is_admin: true })), 'extra field');
    await h.denied(t.db('u7').collection('users').doc('u2').set(profile('owner')), "profile of another uid");
    await h.denied(t.db('u2').collection('users').doc('u2').update({ role: 'user' }), 'owner changes role back');
    await h.denied(t.db('u1').collection('users').doc('u1').update({ role: 'owner' }), 'user changes role to owner');
  });

  it('O9 a new owner creates an office and then a room in it → ALLOWED; a room in another owner\'s office → DENIED', async () => {
    await h.allowed(offices('ownerN').doc('officeN').set(office()), 'office');
    const room = (officeId) => ({ office_id: officeId, name: 'R', type: 'desk', capacity: 2, amenities: [], is_active: true, price_per_hour: 100 });
    await h.allowed(t.db('ownerN').collection('rooms').doc('roomN').set(room('officeN')), 'room in his new office');
    await h.denied(t.db('ownerN').collection('rooms').doc('roomX').set(room('officeA')), "room in another owner's office");
    await h.denied(t.db('ownerB').collection('rooms').doc('roomY').set(room('officeN')), "other owner's room in the new office");
    await h.denied(t.db('ownerN').collection('rooms').doc('roomZ').set(room('doesNotExist')), 'room in a missing office');
  });

  it('O10 booking create (8 slots), user cancel and owner cancel work on an app-created office', async () => {
    await h.allowed(offices('ownerN').doc('officeN').set(office()), 'office');
    await h.allowed(
      t.db('ownerN').collection('rooms').doc('roomN').set({ office_id: 'officeN', name: 'R', type: 'desk', capacity: 2, amenities: [], is_active: true, price_per_hour: 100 }),
      'room'
    );
    const alice = h.makeBooking({ id: 'off-alice', userId: 'alice', roomId: 'roomN', officeId: 'officeN', startMs: h.at(10), n: 8 });
    await h.allowed(h.createBatch(t.db('alice'), alice), 'alice books 8 slots');
    await h.allowed(h.cancelBatch(t.db('alice'), alice), 'alice cancels her booking');
    const bob = h.makeBooking({ id: 'off-bob', userId: 'bob', roomId: 'roomN', officeId: 'officeN', startMs: h.at(10), n: 8 });
    await h.allowed(h.createBatch(t.db('bob'), bob), 'bob books the freed slots');
    await h.denied(h.cancelBatch(t.db('ownerB'), bob), 'another owner cannot cancel it');
    await h.allowed(h.cancelBatch(t.db('ownerN'), bob), "the office owner cancels bob's booking");
    const state = await h.readState(t.env);
    assert.strictEqual(Object.keys(state.slots).length, 0, 'all slots are gone after the cancellations');
    assert.strictEqual(state.bookings['off-alice'].status, 'cancelled');
    assert.strictEqual(state.bookings['off-bob'].status, 'cancelled');
  });
});
