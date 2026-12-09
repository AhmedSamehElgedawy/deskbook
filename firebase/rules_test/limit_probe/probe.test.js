'use strict';
const assert = require('assert');
const h = require('../helpers');

const CAP = 25;
const baseRules = h.readRules();
const results = [];

function patch(rules, from, to) {
  const count = rules.split(from).length - 1;
  if (count !== 1) {
    throw new Error(`probe anchor must appear exactly once in firestore.rules (found ${count}): ${from}`);
  }
  return rules.replace(from, () => to);
}

const extra = (idExpr, k) =>
  Array.from({ length: k }, (_, i) =>
    `(exists(/databases/$(database)/documents/probe/$(${idExpr} + '_p${i + 1}')) || true)`
  ).join(' && ');

const ANCHORS = {
  bookingCreate: ['allow create: if validBookingCreate(bookingId);', 'bookingId'],
  slotCreate: ['allow create: if validSlotCreate(slotId);', 'slotId'],
  bookingCancel: ['allow update: if validCancel();', 'bookingId'],
  slotDelete: ['allow delete: if signedIn() && validSlotDelete(slotId);', 'slotId'],
};

function rulesWithExtra(anchorKey, k, rulesText = baseRules) {
  if (k === 0) return rulesText;
  const [anchor, idExpr] = ANCHORS[anchorKey];
  const withExtra = anchor.replace(/;$/, ` && ${extra(idExpr, k)};`);
  return patch(rulesText, anchor, withExtra);
}

async function attempt(rulesText, setup, scenario) {
  const env = await h.createEnv(rulesText);
  try {
    await env.clearFirestore();
    await h.seedFixtures(env);
    if (setup) await setup(env);
    const dbFor = (uid) => env.authenticatedContext(uid).firestore();
    await scenario(dbFor);
    return null;
  } catch (e) {
    return e;
  } finally {
    await env.cleanup();
  }
}

async function findMaxExtra(label, anchorKey, setup, scenario, rulesText = baseRules) {
  let maxExtra = -1;
  let firstFailure = null;
  for (let k = 0; k <= CAP; k++) {
    const err = await attempt(rulesWithExtra(anchorKey, k, rulesText), setup, scenario);
    if (err) {
      firstFailure = String(err.message || err).split('\n')[0].slice(0, 240);
      break;
    }
    maxExtra = k;
  }
  const row = {
    probe: label,
    maxExtra: maxExtra === CAP ? `>=${CAP} (cap reached: probe ineffective?)` : maxExtra,
    firstFailure: firstFailure || '(none up to cap)',
  };
  results.push(row);
  console.log(`      PROBE ${label}: maxExtra=${row.maxExtra}  first failure: ${row.firstFailure}`);
  return maxExtra;
}

const startMs = h.at(14);
const room = 'roomA1';

const createScenario = (n) => async (dbFor) => {
  const b = h.makeBooking({ id: 'P', userId: 'alice', roomId: room, startMs, n });
  await h.createBatch(dbFor('alice'), b);
};

const cancelSetup = (n) => async (env) => {
  await h.seedBooking(env, h.makeBooking({ id: 'P', userId: 'alice', roomId: room, startMs, n }));
};

const cancelScenario = (n, uid) => async (dbFor) => {
  const b = h.makeBooking({ id: 'P', userId: 'alice', roomId: room, startMs, n });
  await h.cancelBatch(dbFor(uid), b);
};

describe('Limit probe (K extra dummy lookups until the emulator rejects the write)', function () {
  it('L1 baseline: 8-slot create with the REAL rules → must succeed', async () => {
    const err = await attempt(baseRules, null, createScenario(8));
    results.push({ probe: 'L1 baseline 8-slot create (no extra calls)', maxExtra: err ? 'FAILED' : 'passed', firstFailure: err ? String(err.message).split('\n')[0] : '' });
    assert.ok(!err, `8-slot create failed with the real rules: ${err && err.message}`);
  });

  it('L2a baseline: 8-slot cancel by the booking\'s user with the REAL rules → must succeed', async () => {
    const err = await attempt(baseRules, cancelSetup(8), cancelScenario(8, 'alice'));
    results.push({ probe: 'L2a baseline 8-slot cancel by user (no extra calls)', maxExtra: err ? 'FAILED' : 'passed', firstFailure: err ? String(err.message).split('\n')[0] : '' });
    assert.ok(!err, `8-slot cancel (user) failed with the real rules: ${err && err.message}`);
  });

  it('L2b baseline: 8-slot cancel by the office owner with the REAL rules → must succeed', async () => {
    const err = await attempt(baseRules, cancelSetup(8), cancelScenario(8, 'ownerA'));
    results.push({ probe: 'L2b baseline 8-slot cancel by owner (no extra calls)', maxExtra: err ? 'FAILED' : 'passed', firstFailure: err ? String(err.message).split('\n')[0] : '' });
    assert.ok(!err, `8-slot cancel (owner) failed with the real rules: ${err && err.message}`);
  });

  for (const n of [1, 4, 8]) {
    it(`L3 booking-create operation, ${n} slot(s): extra lookups in the booking rule only`, async () => {
      await findMaxExtra(`L3 booking create op, n=${n}`, 'bookingCreate', null, createScenario(n));
    });
  }

  for (const n of [1, 8]) {
    it(`L4 slot-create operations, ${n} slot(s): K extra lookups in EACH slot rule`, async () => {
      await findMaxExtra(`L4 slot create ops (K per slot), n=${n}`, 'slotCreate', null, createScenario(n));
    });
  }

  for (const n of [1, 4, 8]) {
    it(`L5a booking-cancel operation by the user, ${n} slot(s)`, async () => {
      await findMaxExtra(`L5a cancel op by user, n=${n}`, 'bookingCancel', cancelSetup(n), cancelScenario(n, 'alice'));
    });
  }

  for (const n of [1, 8]) {
    it(`L5b booking-cancel operation by the office owner, ${n} slot(s)`, async () => {
      await findMaxExtra(`L5b cancel op by owner, n=${n}`, 'bookingCancel', cancelSetup(n), cancelScenario(n, 'ownerA'));
    });
  }

  for (const n of [1, 8]) {
    it(`L5c slot-delete operations, ${n} slot(s): K extra lookups in EACH slot rule`, async () => {
      await findMaxExtra(`L5c slot delete ops (K per slot), n=${n}`, 'slotDelete', cancelSetup(n), cancelScenario(n, 'alice'));
    });
  }

  it('L6 Option C check: cancel op by user, 8 slots, with the two time conditions removed', async () => {
    let noTime = baseRules;
    noTime = patch(noTime, 'old.start_time > request.time', 'true');
    noTime = patch(noTime, 'old.end_time > request.time', 'true');
    await findMaxExtra('L6 cancel op by user, n=8, NO time checks', 'bookingCancel', cancelSetup(8), cancelScenario(8, 'alice'), noTime);
  });

  after(() => {
    console.log('\n================ LIMIT PROBE SUMMARY (emulator only; see header of probe.test.js) ================');
    console.log(JSON.stringify(results, null, 2));
    console.log('================ END LIMIT PROBE SUMMARY ================\n');
  });
});
