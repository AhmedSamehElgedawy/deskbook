'use strict';
const assert = require('assert');
const h = require('./helpers');

async function assertBookingAbsent(t, bookingId) {
  const st = await h.readState(t.env);
  assert.ok(!(bookingId in st.bookings), `booking ${bookingId} exists but should not`);
  const owned = Object.entries(st.slots).filter(([, s]) => s.booking_id === bookingId);
  assert.deepStrictEqual(owned, [], `slots of ${bookingId} exist but should not`);
}

async function expectBookingDenied(t, label, b, opts = {}, uid = 'alice') {
  await h.validControl(t, Math.min(Math.max(b.n, 1), h.MAX_SLOTS), uid, h.at(15));
  await h.denied(h.createBatch(t.db(uid), b, opts), label);
  await assertBookingAbsent(t, b.id);
}

const clone = (b, mutate) => {
  const copy = {
    ...b,
    slots: b.slots.map((s) => ({ id: s.id, data: { ...s.data } })),
    data: { ...b.data, slot_ids: [...b.data.slot_ids] },
  };
  mutate(copy);
  return copy;
};

describe('Overlaps and back-to-back (room A1, 2030-03-12 UTC)', function () {
  const t = h.useEmulator();
  let x;

  beforeEach(async () => {
    x = h.makeBooking({ id: 'X', userId: 'alice', roomId: 'roomA1', startMs: h.at(10), n: 3 });
    await h.allowed(h.createBatch(t.db('alice'), x), 'baseline booking X');
    const st = await h.readState(t.env);
    assert.deepStrictEqual(Object.keys(st.slots).sort(), [...x.slotIds].sort());
  });

  async function bobDenied(label, startMs, n) {
    const b = h.makeBooking({ id: 'bob-' + label, userId: 'bob', roomId: 'roomA1', startMs, n });
    await h.denied(h.createBatch(t.db('bob'), b), label);
    await assertBookingAbsent(t, b.id);
    const st = await h.readState(t.env);
    assert.deepStrictEqual(Object.keys(st.slots).sort(), [...x.slotIds].sort());
    assert.strictEqual(st.slots[x.slotIds[0]].booking_id, 'X');
  }

  it('O1 identical booking 10:00-11:30 → DENIED', () => bobDenied('O1', h.at(10), 3));
  it('O2 overlap at the beginning of X, 09:30-10:30 → DENIED', () => bobDenied('O2', h.at(9, 30), 2));
  it('O3 overlap at the end of X, 11:00-12:00 → DENIED', () => bobDenied('O3', h.at(11), 2));
  it('O4 entirely inside X, 10:30-11:00 → DENIED', () => bobDenied('O4', h.at(10, 30), 1));
  it('O5 entirely enclosing X, 09:30-12:00 → DENIED', () => bobDenied('O5', h.at(9, 30), 5));

  it('B1 back-to-back AFTER X, 11:30-12:30 → ALLOWED', async () => {
    const b = h.makeBooking({ id: 'bob-B1', userId: 'bob', roomId: 'roomA1', startMs: h.at(11, 30), n: 2 });
    await h.allowed(h.createBatch(t.db('bob'), b), 'B1');
    const st = await h.readState(t.env);
    assert.strictEqual(Object.keys(st.slots).length, 5);
  });

  it('B2 back-to-back BEFORE X, 09:30-10:00 → ALLOWED', async () => {
    const b = h.makeBooking({ id: 'bob-B2', userId: 'bob', roomId: 'roomA1', startMs: h.at(9, 30), n: 1 });
    await h.allowed(h.createBatch(t.db('bob'), b), 'B2');
  });

  it('B3 same time 10:00-11:30 in a different active room (A3) → ALLOWED', async () => {
    const b = h.makeBooking({ id: 'bob-B3', userId: 'bob', roomId: 'roomA3', startMs: h.at(10), n: 3 });
    await h.allowed(h.createBatch(t.db('bob'), b), 'B3');
  });
});

describe('Maximum 8-slot booking (room A1, 14:00-18:00 UTC)', function () {
  const t = h.useEmulator();

  it('M1 8-slot booking (booking + 8 slots, one batch) → ALLOWED', async () => {
    const m = h.makeBooking({ id: 'M', userId: 'alice', roomId: 'roomA1', startMs: h.at(14), n: 8 });
    await h.allowed(h.createBatch(t.db('alice'), m), 'M1');
    const st = await h.readState(t.env);
    assert.strictEqual(Object.keys(st.slots).length, 8);
    assert.deepStrictEqual(m.slotIds[0], 'roomA1_1899554400000');
    assert.deepStrictEqual(m.slotIds[7], 'roomA1_1899567000000');
  });

  it('M5 9-slot booking 14:00-18:30 → DENIED (over the maximum)', async () => {
    const m = h.makeBooking({ id: 'M9', userId: 'alice', roomId: 'roomA1', startMs: h.at(14), n: 9 });
    await h.validControl(t, 8);
    await h.denied(h.createBatch(t.db('alice'), m), 'M5');
    await assertBookingAbsent(t, 'M9');
  });
});

describe('Every slot is verified (required denial cases)', function () {
  const t = h.useEmulator();
  const m8 = () => h.makeBooking({ id: 'M', userId: 'alice', roomId: 'roomA1', startMs: h.at(14), n: 8 });

  for (let k = 0; k < 8; k++) {
    it(`D1 8-slot booking missing slot #${k + 1} of 8 → DENIED`, () =>
      expectBookingDenied(t, `D1 missing slot ${k + 1}`, m8(), { skip: [k] }));
  }

  it('D2a slot whose start_time does not match its own ID → DENIED', () => {
    const b = clone(m8(), (c) => {
      c.slots[2].data.start_time = h.Timestamp.fromMillis(h.at(14) + 7 * h.SLOT_MS);
    });
    return expectBookingDenied(t, 'D2a', b);
  });

  it('D2b slot document with the wrong room prefix in its ID → DENIED', () => {
    const b = clone(m8(), (c) => {
      c.slots[3].id = `roomA3_${h.at(14) + 3 * h.SLOT_MS}`;
    });
    return expectBookingDenied(t, 'D2b', b);
  });

  it('D2c booking.slot_ids[k] does not equal room_id_start+k*30min → DENIED', () => {
    const b = clone(m8(), (c) => {
      c.data.slot_ids[4] = `roomA1_${h.at(14) + 99 * h.SLOT_MS}`;
    });
    return expectBookingDenied(t, 'D2c', b);
  });

  it('D2d booking.slot_ids entries in the wrong order → DENIED', () => {
    const b = clone(m8(), (c) => {
      const ids = c.data.slot_ids;
      [ids[1], ids[2]] = [ids[2], ids[1]];
    });
    return expectBookingDenied(t, 'D2d', b);
  });

  it('D2e slot_ids has 7 entries but slot_count is 8 → DENIED', () => {
    const b = clone(m8(), (c) => {
      c.data.slot_ids.pop();
    });
    return expectBookingDenied(t, 'D2e', b);
  });

  describe('D3 slots belonging to another booking', function () {
    beforeEach(async () => {
      const x = h.makeBooking({ id: 'X', userId: 'alice', roomId: 'roomA1', startMs: h.at(10), n: 3 });
      await h.allowed(h.createBatch(t.db('alice'), x), 'baseline booking X');
    });

    it('D3a Bob lists X\'s existing slots in his booking and writes NO slot documents → DENIED', async () => {
      const b = h.makeBooking({ id: 'bob-D3a', userId: 'bob', roomId: 'roomA1', startMs: h.at(10), n: 3 });
      await h.validControl(t, 3, 'bob', h.at(15));
      await h.denied(h.createBatch(t.db('bob'), b, { skip: [0, 1, 2] }), 'D3a');
      const st = await h.readState(t.env);
      assert.ok(!('bob-D3a' in st.bookings), 'phantom booking was created');
      assert.strictEqual(st.slots['roomA1_' + h.at(10)].booking_id, 'X');
    });

    it('D3b Bob\'s new slot document carries booking_id of X → DENIED', async () => {
      const b = h.makeBooking({ id: 'bob-D3b', userId: 'bob', roomId: 'roomA1', startMs: h.at(12), n: 1 });
      b.slots[0].data.booking_id = 'X';
      await h.validControl(t, 1, 'bob', h.at(15));
      await h.denied(h.createBatch(t.db('bob'), b), 'D3b');
      await assertBookingAbsent(t, 'bob-D3b');
    });

    it('D3c slot document with another user\'s user_id → DENIED', async () => {
      const b = h.makeBooking({ id: 'bob-D3c', userId: 'bob', roomId: 'roomA1', startMs: h.at(12), n: 1 });
      b.slots[0].data.user_id = 'alice';
      await h.validControl(t, 1, 'bob', h.at(15));
      await h.denied(h.createBatch(t.db('bob'), b), 'D3c');
      await assertBookingAbsent(t, 'bob-D3c');
    });

    it('D3d extra slot document not listed in the booking\'s slot_ids → DENIED', async () => {
      const b = h.makeBooking({ id: 'bob-D3d', userId: 'bob', roomId: 'roomA1', startMs: h.at(12), n: 1 });
      const extra = h.makeBooking({ id: 'bob-D3d', userId: 'bob', roomId: 'roomA1', startMs: h.at(13), n: 1 });
      await h.validControl(t, 1, 'bob', h.at(15));
      await h.denied(h.createBatch(t.db('bob'), b, { extraSlots: extra.slots }), 'D3d');
      await assertBookingAbsent(t, 'bob-D3d');
    });
  });
});

describe('Booking field validation', function () {
  const t = h.useEmulator();
  const base = (over = {}) =>
    h.makeBooking({ id: 'V', userId: 'alice', roomId: 'roomA1', startMs: h.at(12), n: 2, ...over });

  it('C1 start time in the past → DENIED', () => {
    const past = h.floorSlot(Date.now()) - 4 * h.SLOT_MS;
    return expectBookingDenied(t, 'C1', base({ startMs: past, n: 1 }));
  });

  it('C2a start at :15 (not on a 30-minute boundary) → DENIED', () =>
    expectBookingDenied(t, 'C2a', base({ startMs: h.at(12, 15) })));

  it('C2b start with non-zero seconds → DENIED', () =>
    expectBookingDenied(t, 'C2b', base({ startMs: h.at(12) + 5000 })));

  it('C2c start with non-zero milliseconds → DENIED', () =>
    expectBookingDenied(t, 'C2c', base({ startMs: h.at(12) + 1 })));

  it('C2d aligned start but end shifted by 15 min (duration not whole slots) → DENIED', () => {
    const b = clone(base(), (c) => {
      c.data.end_time = h.Timestamp.fromMillis(h.at(12) + 2 * h.SLOT_MS + 15 * 60000);
    });
    return expectBookingDenied(t, 'C2d', b);
  });

  it('C3a end_time equal to start_time → DENIED', () => {
    const b = clone(base({ n: 1 }), (c) => {
      c.data.end_time = c.data.start_time;
    });
    return expectBookingDenied(t, 'C3a', b);
  });

  it('C3b end_time before start_time → DENIED', () => {
    const b = clone(base({ n: 1 }), (c) => {
      c.data.end_time = h.Timestamp.fromMillis(h.at(12) - h.SLOT_MS);
    });
    return expectBookingDenied(t, 'C3b', b);
  });

  it('C4a slot_count smaller than the duration (2 vs 3 slots) → DENIED', () => {
    const b = clone(base({ n: 3 }), (c) => {
      c.data.slot_count = 2;
    });
    return expectBookingDenied(t, 'C4a', b);
  });

  it('C4b slot_count larger than the slot_ids listed (3 vs 2) → DENIED', () => {
    const b = clone(base({ n: 2 }), (c) => {
      c.data.slot_count = 3;
      c.data.end_time = h.Timestamp.fromMillis(h.at(12) + 3 * h.SLOT_MS);
    });
    return expectBookingDenied(t, 'C4b', b);
  });

  it('C5a inactive room (A2) → DENIED', () =>
    expectBookingDenied(t, 'C5a', base({ roomId: 'roomA2', n: 1 })));

  it('C5b non-existent room → DENIED', () =>
    expectBookingDenied(t, 'C5b', base({ roomId: 'roomZ', officeId: 'officeA', n: 1 })));

  it('C5c room A1 with the wrong office_id (office B) → DENIED', () =>
    expectBookingDenied(t, 'C5c', base({ officeId: 'officeB', n: 1 })));

  it('C6a user_id of another user → DENIED', () =>
    expectBookingDenied(t, 'C6a', base({ userId: 'bob', n: 1 }), {}, 'alice'));

  it('C6b status cancelled on create → DENIED', () =>
    expectBookingDenied(t, 'C6b', base({ status: 'cancelled', n: 1 })));

  it('C6c cancelled_at already set on create → DENIED', () => {
    const b = clone(base({ n: 1 }), (c) => {
      c.data.cancelled_at = h.Timestamp.fromMillis(Date.now());
    });
    return expectBookingDenied(t, 'C6c', b);
  });

  it('C6d unknown extra field on the booking → DENIED', () => {
    const b = clone(base({ n: 1 }), (c) => {
      c.data.is_vip = true;
    });
    return expectBookingDenied(t, 'C6d', b);
  });

  it('C6e unauthenticated booking → DENIED', async () => {
    const b = base({ n: 1 });
    await h.denied(h.createBatch(t.db(null), b), 'C6e');
    await assertBookingAbsent(t, b.id);
  });
});

describe('C7 simultaneous bookings (raw SDK batches, no availability check)', function () {
  const t = h.useEmulator();

  async function race(label, aliceStart, aliceN, bobStart, bobN) {
    const a = h.makeBooking({ id: `${label}-alice`, userId: 'alice', roomId: 'roomA1', startMs: aliceStart, n: aliceN });
    const b = h.makeBooking({ id: `${label}-bob`, userId: 'bob', roomId: 'roomA1', startMs: bobStart, n: bobN });

    assert.strictEqual(a.data.room_id, b.data.room_id);
    const shared = a.slotIds.filter((id) => b.slotIds.includes(id));
    assert.ok(shared.length >= 1, 'the two bookings must share at least one slot');
    return { a, b, shared, results: await Promise.allSettled([h.createBatch(t.db('alice'), a), h.createBatch(t.db('bob'), b)]) };
  }

  async function assertExactlyOneWon(label, a, b, results) {
    const fulfilled = results.filter((r) => r.status === 'fulfilled');
    const rejected = results.filter((r) => r.status === 'rejected');
    assert.strictEqual(fulfilled.length, 1, `${label}: expected exactly one success, got ${fulfilled.length}`);
    assert.strictEqual(rejected.length, 1);
    console.log(`        loser (${label}): ${String(rejected[0].reason && rejected[0].reason.message).split('\n')[0].slice(0, 200)}`);

    const st = await h.readState(t.env);
    const ids = Object.keys(st.bookings);
    assert.strictEqual(ids.length, 1, `${label}: expected exactly 1 booking document, found ${ids.length}`);
    const winner = ids[0] === a.id ? a : b;
    const loser = winner === a ? b : a;
    assert.ok(!(loser.id in st.bookings), `${label}: loser's booking exists`);
    assert.deepStrictEqual(Object.keys(st.slots).sort(), [...winner.slotIds].sort(), `${label}: slots must be exactly the winner's`);
    for (const s of Object.values(st.slots)) {
      assert.strictEqual(s.booking_id, winner.id);
      assert.strictEqual(s.user_id, winner.userId);
    }
  }

  it('C7a same room, same single slot (09:00-09:30), 5 independent rounds → exactly ONE booking each', async () => {
    for (let round = 0; round < 5; round++) {
      await t.env.clearFirestore();
      await h.seedFixtures(t.env);
      const start = h.at(9);
      const { a, b, shared, results } = await race(`C7a-${round}`, start, 1, start, 1);
      assert.deepStrictEqual(a.slotIds, b.slotIds);
      assert.deepStrictEqual(shared, ['roomA1_' + start]);
      await assertExactlyOneWon(`C7a round ${round}`, a, b, results);
    }
  });

  it('C7b same room, same 8-slot range (14:00-18:00) → exactly ONE booking', async () => {
    const { a, b, shared, results } = await race('C7b', h.at(14), 8, h.at(14), 8);
    assert.deepStrictEqual(a.slotIds, b.slotIds);
    assert.strictEqual(shared.length, 8);
    await assertExactlyOneWon('C7b', a, b, results);
  });

  it('C7c partially overlapping 8-slot ranges (14:00-18:00 vs 16:00-20:00) → exactly ONE booking', async () => {
    const { a, b, shared, results } = await race('C7c', h.at(14), 8, h.at(16), 8);
    assert.strictEqual(shared.length, 4);
    await assertExactlyOneWon('C7c', a, b, results);
  });
});
