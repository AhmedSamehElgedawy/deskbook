'use strict';
const fs = require('fs');
const path = require('path');
const { initializeTestEnvironment } = require('@firebase/rules-unit-testing');
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');

const Timestamp = firebase.firestore.Timestamp;
const FieldValue = firebase.firestore.FieldValue;

const PROJECT_ID = process.env.GCLOUD_PROJECT || 'demo-deskbook';
const RULES_PATH = process.env.RULES_FILE
  ? path.resolve(process.env.RULES_FILE)
  : path.join(__dirname, '..', 'firestore.rules');

const SLOT_MS = 30 * 60 * 1000;
const MAX_SLOTS = 8;

const DAY = Date.UTC(2030, 2, 12);
const at = (hour, minute = 0) => DAY + (hour * 60 + minute) * 60 * 1000;

const ROOM_OFFICE = {
  roomA1: 'officeA',
  roomA2: 'officeA',
  roomA3: 'officeA',
  roomB1: 'officeB',
};

let rulesAnnounced = false;
function readRules() {
  const text = fs.readFileSync(RULES_PATH, 'utf8');
  if (!rulesAnnounced) {
    rulesAnnounced = true;
    const sha = require('crypto').createHash('sha256').update(text).digest('hex').slice(0, 12);
    console.log(`[rules] using ${RULES_PATH} (sha256 ${sha}...)`);
  }
  return text;
}

async function createEnv(rulesText) {
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error(
      'FIRESTORE_EMULATOR_HOST is not set. Run the tests through ' +
        '`firebase emulators:exec` (see docs/rules_limits.md, "How to run").'
    );
  }
  return initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: rulesText },
  });
}

const FIXTURE_USERS = {
  alice: { name: 'Alice', email: 'alice@test.dev', role: 'user' },
  bob: { name: 'Bob', email: 'bob@test.dev', role: 'user' },
  ownerA: { name: 'Owner A', email: 'owner.a@test.dev', role: 'owner' },
  ownerB: { name: 'Owner B', email: 'owner.b@test.dev', role: 'owner' },
};

const FIXTURE_OFFICES = {
  officeA: {
    name: 'Office A',
    address: 'Cairo',
    owner_id: 'ownerA',
    time_zone: 'Africa/Cairo',
    opening_time: '08:00',
    closing_time: '20:00',
  },
  officeB: {
    name: 'Office B',
    address: 'Alexandria',
    owner_id: 'ownerB',
    time_zone: 'Africa/Cairo',
    opening_time: '08:00',
    closing_time: '20:00',
  },
};

const room = (officeId, name, type, isActive) => ({
  office_id: officeId,
  name,
  type,
  capacity: 8,
  amenities: ['wifi'],
  is_active: isActive,
});

const FIXTURE_ROOMS = {
  roomA1: room('officeA', 'A1', 'meeting_room', true),
  roomA2: room('officeA', 'A2 (inactive)', 'meeting_room', false),
  roomA3: room('officeA', 'A3', 'desk', true),
  roomB1: room('officeB', 'B1', 'meeting_room', true),
};

async function seedFixtures(env) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const groups = [
      ['users', FIXTURE_USERS],
      ['offices', FIXTURE_OFFICES],
      ['rooms', FIXTURE_ROOMS],
    ];
    for (const [collection, docs] of groups) {
      for (const [id, data] of Object.entries(docs)) {
        await db.collection(collection).doc(id).set(data);
      }
    }
  });
}

async function seedProbeDocs(env, count) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    for (let i = 1; i <= count; i++) {
      await db.collection('probe').doc(`p${i}`).set({ n: i });
    }
  });
}

const slotIdOf = (roomId, startMs) => `${roomId}_${startMs}`;

function makeBooking({ id, userId, roomId, startMs, n, officeId, status = 'confirmed' }) {
  const slotIds = [];
  const slots = [];
  for (let k = 0; k < n; k++) {
    const slotStart = startMs + k * SLOT_MS;
    const sid = slotIdOf(roomId, slotStart);
    slotIds.push(sid);
    slots.push({
      id: sid,
      data: {
        room_id: roomId,
        booking_id: id,
        user_id: userId,
        start_time: Timestamp.fromMillis(slotStart),
      },
    });
  }
  return {
    id,
    userId,
    roomId,
    startMs,
    n,
    slotIds,
    slots,
    data: {
      user_id: userId,
      room_id: roomId,
      office_id: officeId || ROOM_OFFICE[roomId],
      start_time: Timestamp.fromMillis(startMs),
      end_time: Timestamp.fromMillis(startMs + n * SLOT_MS),
      slot_count: n,
      slot_ids: slotIds,
      status,
      created_at: Timestamp.fromMillis(Date.now()),
      cancelled_at: null,
    },
  };
}

function createBatch(db, b, opts = {}) {
  const batch = db.batch();
  batch.set(db.collection('bookings').doc(b.id), b.data);
  b.slots.forEach((s, k) => {
    if (!(opts.skip || []).includes(k)) {
      batch.set(db.collection('slots').doc(s.id), s.data);
    }
  });
  for (const s of opts.extraSlots || []) {
    batch.set(db.collection('slots').doc(s.id), s.data);
  }
  return batch.commit();
}

function cancelBatch(db, b, opts = {}) {
  const batch = db.batch();
  const cancelledAt = 'cancelledAt' in opts ? opts.cancelledAt : FieldValue.serverTimestamp();
  batch.update(db.collection('bookings').doc(b.id), {
    status: 'cancelled',
    cancelled_at: cancelledAt,
    ...(opts.fields || {}),
  });
  b.slots.forEach((s, k) => {
    if (!(opts.keep || []).includes(k)) {
      batch.delete(db.collection('slots').doc(s.id));
    }
  });
  for (const id of opts.extraDeleteIds || []) {
    batch.delete(db.collection('slots').doc(id));
  }
  return batch.commit();
}

async function seedBooking(env, b) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.collection('bookings').doc(b.id).set(b.data);
    for (const s of b.slots) {
      await db.collection('slots').doc(s.id).set(s.data);
    }
  });
}

async function readState(env) {
  let state;
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const bookings = {};
    (await db.collection('bookings').get()).forEach((d) => {
      bookings[d.id] = d.data();
    });
    const slots = {};
    (await db.collection('slots').get()).forEach((d) => {
      slots[d.id] = d.data();
    });
    state = { bookings, slots };
  });
  return state;
}

function useEmulator(rulesText) {
  const t = { env: null, _dbs: {} };
  before(async () => {
    t.env = await createEnv(rulesText || readRules());
  });
  beforeEach(async () => {
    await t.env.clearFirestore();
    await seedFixtures(t.env);
  });
  after(async () => {
    if (t.env) await t.env.cleanup();
  });
  t.db = (uid) => {
    const key = uid === null ? '__anon__' : uid;
    if (!t._dbs[key]) {
      const ctx = uid === null ? t.env.unauthenticatedContext() : t.env.authenticatedContext(uid);
      t._dbs[key] = ctx.firestore();
    }
    return t._dbs[key];
  };
  return t;
}

const firstLine = (e) =>
  String((e && e.message) || e)
    .split('\n')
    .map((l) => l.trim())
    .filter(Boolean)
    .slice(0, 3)
    .join(' | ')
    .slice(0, 400);

async function allowed(promise, label) {
  try {
    return await promise;
  } catch (e) {
    throw new Error(`${label}: expected ALLOWED but it failed: ${firstLine(e)}`);
  }
}

async function denied(promise, label) {
  let error = null;
  try {
    await promise;
  } catch (e) {
    error = e;
  }
  if (!error) {
    throw new Error(`${label}: expected DENIED but it SUCCEEDED`);
  }
  const permissionDenied =
    error.code === 'permission-denied' || /PERMISSION_DENIED|permission/i.test(String(error.message));
  if (!permissionDenied) {
    throw new Error(`${label}: expected permission-denied but got: ${firstLine(error)}`);
  }
  console.log(`        denied (${label}): ${firstLine(error)}`);
}

async function validControl(t, n, uid = 'alice', startMs = at(14)) {
  const control = makeBooking({
    id: `control-${n}`,
    userId: uid,
    roomId: 'roomA3',
    startMs,
    n,
  });
  await allowed(createBatch(t.db(uid), control), `control booking (${n} slots)`);
  return control;
}

const floorSlot = (ms) => Math.floor(ms / SLOT_MS) * SLOT_MS;

module.exports = {
  Timestamp,
  FieldValue,
  PROJECT_ID,
  SLOT_MS,
  MAX_SLOTS,
  DAY,
  at,
  readRules,
  createEnv,
  seedFixtures,
  seedProbeDocs,
  slotIdOf,
  makeBooking,
  createBatch,
  cancelBatch,
  seedBooking,
  readState,
  useEmulator,
  allowed,
  denied,
  validControl,
  floorSlot,
};
