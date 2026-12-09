'use strict';
const assert = require('assert');
const h = require('./helpers');

async function assertStillConfirmed(t, b) {
  const st = await h.readState(t.env);
  assert.strictEqual(st.bookings[b.id].status, 'confirmed', `${b.id} should still be confirmed`);
  for (const id of b.slotIds) {
    assert.ok(id in st.slots, `slot ${id} should still exist`);
  }
}

async function assertCancelledAndFree(t, b) {
  const st = await h.readState(t.env);
  assert.strictEqual(st.bookings[b.id].status, 'cancelled');
  const ts = st.bookings[b.id].cancelled_at;
  assert.ok(ts && typeof ts.toMillis === 'function', 'cancelled_at must be a timestamp');
  assert.strictEqual(st.bookings[b.id].slot_ids.length, b.n, 'slot_ids is kept as history');
  for (const id of b.slotIds) {
    assert.ok(!(id in st.slots), `slot ${id} should be gone`);
  }
}

describe('8-slot cancellation (room A1, 14:00-18:00 UTC)', function () {
  const t = h.useEmulator();
  const m8 = (id = 'M', userId = 'alice') =>
    h.makeBooking({ id, userId, roomId: 'roomA1', startMs: h.at(14), n: 8 });

  it('M2 user cancels an 8-slot booking (update + 8 deletes, one batch) → ALLOWED, all 8 slots freed', async () => {
    const m = m8();
    await h.allowed(h.createBatch(t.db('alice'), m), 'create M');
    assert.strictEqual(Object.keys((await h.readState(t.env)).slots).length, 8);
    await h.allowed(h.cancelBatch(t.db('alice'), m), 'M2 cancel');
    await assertCancelledAndFree(t, m);
  });

  it('M3 the same 14:00-18:00 range can be booked again after M2 → ALLOWED', async () => {
    const m = m8();
    await h.allowed(h.createBatch(t.db('alice'), m), 'create M');
    await h.allowed(h.cancelBatch(t.db('alice'), m), 'cancel M');
    const again = m8('M-again', 'bob');
    await h.allowed(h.createBatch(t.db('bob'), again), 'M3 re-book');
    assert.strictEqual(Object.keys((await h.readState(t.env)).slots).length, 8);
  });

  it('M4 owner of office A cancels a DIFFERENT 8-slot booking (user\'s booking) → ALLOWED', async () => {
    const m = m8('M-for-owner', 'alice');
    await h.seedBooking(t.env, m);
    await h.allowed(h.cancelBatch(t.db('ownerA'), m), 'M4 owner cancel');
    await assertCancelledAndFree(t, m);
  });

  for (let k = 0; k < 8; k++) {
    it(`D4 cancellation that leaves slot #${k + 1} of 8 behind → DENIED`, async () => {
      const m = m8();
      await h.seedBooking(t.env, m);
      await h.denied(h.cancelBatch(t.db('alice'), m, { keep: [k] }), `D4 keep slot ${k + 1}`);
      await assertStillConfirmed(t, m);
    });
  }

  it('D4b cancellation that deletes no slot at all → DENIED', async () => {
    const m = m8();
    await h.seedBooking(t.env, m);
    await h.denied(h.cancelBatch(t.db('alice'), m, { keep: [0, 1, 2, 3, 4, 5, 6, 7] }), 'D4b');
    await assertStillConfirmed(t, m);
  });

  for (const [label, otherStart] of [
    ['directly after', h.at(18)],
    ['directly before', h.at(13)],
  ]) {
    it(`D5 cancelling M but also deleting a slot of Bob's booking ${label} M → DENIED`, async () => {
      const m = m8();
      const bobs = h.makeBooking({ id: 'bob-adjacent', userId: 'bob', roomId: 'roomA1', startMs: otherStart, n: 2 });
      await h.seedBooking(t.env, m);
      await h.seedBooking(t.env, bobs);
      await h.denied(
        h.cancelBatch(t.db('alice'), m, { extraDeleteIds: [bobs.slotIds[0]] }),
        `D5 ${label}`
      );
      await assertStillConfirmed(t, m);
      await assertStillConfirmed(t, bobs);
    });
  }

  it('D5b deleting a slot on its own (no booking cancelled) → DENIED', async () => {
    const m = m8();
    await h.seedBooking(t.env, m);
    await h.denied(t.db('alice').collection('slots').doc(m.slotIds[0]).delete(), 'D5b own slot');
    await h.denied(t.db('bob').collection('slots').doc(m.slotIds[0]).delete(), 'D5b other user');
    await assertStillConfirmed(t, m);
  });

  it('D5c deleting the slots first and cancelling in a SEPARATE call → DENIED (not atomic)', async () => {
    const m = m8();
    await h.seedBooking(t.env, m);
    await h.denied(t.db('alice').collection('slots').doc(m.slotIds[0]).delete(), 'D5c delete first');
    await assertStillConfirmed(t, m);
  });
});

describe('Cancellation timing, Option C (users: before start; owners: until finished)', function () {
  const t = h.useEmulator();
  let future;
  let inProgress;
  let finished;

  beforeEach(async () => {
    const base = h.floorSlot(Date.now());
    future = h.makeBooking({ id: 'T-future', userId: 'alice', roomId: 'roomA1', startMs: base + 2 * h.SLOT_MS, n: 2 });
    inProgress = h.makeBooking({ id: 'T-live', userId: 'alice', roomId: 'roomA3', startMs: base - h.SLOT_MS, n: 3 });
    finished = h.makeBooking({ id: 'T-done', userId: 'alice', roomId: 'roomA1', startMs: base - 4 * h.SLOT_MS, n: 2 });
    for (const b of [future, inProgress, finished]) await h.seedBooking(t.env, b);
  });

  it('T1 user cancels own FUTURE booking → ALLOWED', async () => {
    await h.allowed(h.cancelBatch(t.db('alice'), future), 'T1');
    await assertCancelledAndFree(t, future);
  });

  it('T2 user cancels own IN-PROGRESS booking → DENIED', async () => {
    await h.denied(h.cancelBatch(t.db('alice'), inProgress), 'T2');
    await assertStillConfirmed(t, inProgress);
  });

  it('T3 user cancels own FINISHED booking → DENIED', async () => {
    await h.denied(h.cancelBatch(t.db('alice'), finished), 'T3');
    await assertStillConfirmed(t, finished);
  });

  it('T4 owner A cancels an IN-PROGRESS booking in office A → ALLOWED', async () => {
    await h.allowed(h.cancelBatch(t.db('ownerA'), inProgress), 'T4');
    await assertCancelledAndFree(t, inProgress);
  });

  it('T5 owner A cancels a FINISHED booking in office A → DENIED', async () => {
    await h.denied(h.cancelBatch(t.db('ownerA'), finished), 'T5');
    await assertStillConfirmed(t, finished);
  });

  it('T5b owner A cancels a FUTURE booking in office A → ALLOWED', async () => {
    await h.allowed(h.cancelBatch(t.db('ownerA'), future), 'T5b');
    await assertCancelledAndFree(t, future);
  });
});

describe('cancelled_at must be a valid timestamp (no equality with request.time)', function () {
  const t = h.useEmulator();
  let b;

  beforeEach(async () => {
    b = h.makeBooking({ id: 'F', userId: 'alice', roomId: 'roomA1', startMs: h.at(12), n: 2 });
    await h.seedBooking(t.env, b);
  });

  it('T6a cancelled_at = null → DENIED', async () => {
    await h.denied(h.cancelBatch(t.db('alice'), b, { cancelledAt: null }), 'T6a');
    await assertStillConfirmed(t, b);
  });

  it('T6b cancelled_at = a string → DENIED', async () => {
    await h.denied(h.cancelBatch(t.db('alice'), b, { cancelledAt: 'yesterday' }), 'T6b');
    await assertStillConfirmed(t, b);
  });

  it('T6c cancelled_at = a number → DENIED', async () => {
    await h.denied(h.cancelBatch(t.db('alice'), b, { cancelledAt: Date.now() }), 'T6c');
    await assertStillConfirmed(t, b);
  });

  it('T6d cancelled_at left out of the update (status only) → DENIED', async () => {
    const batch = t.db('alice').batch();
    batch.update(t.db('alice').collection('bookings').doc(b.id), { status: 'cancelled' });
    b.slots.forEach((s) => batch.delete(t.db('alice').collection('slots').doc(s.id)));
    await h.denied(batch.commit(), 'T6d');
    await assertStillConfirmed(t, b);
  });

  it('T6e cancelled_at = an explicit client Timestamp (any value) → ALLOWED (equality check was rejected)', async () => {
    await h.allowed(
      h.cancelBatch(t.db('alice'), b, { cancelledAt: h.Timestamp.fromMillis(Date.now() - 86400000) }),
      'T6e'
    );
    await assertCancelledAndFree(t, b);
  });
});
