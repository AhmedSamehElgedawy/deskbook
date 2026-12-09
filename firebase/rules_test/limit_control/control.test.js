'use strict';
const assert = require('assert');
const h = require('../helpers');

const PREFIXES = ['a', 'b', 'c', 'd'];
const MAX_K = 30;
const observations = [];
let counter = 0;

function rulesFor(k, mode) {
  const term = (i) => {
    if (mode === 'same') return "n(d.pfx + '_1')";
    if (mode === 'missing' && i === k) return "n(d.pfx + '_missing')";
    return `n(d.pfx + '_${i}')`;
  };
  const sum = Array.from({ length: k }, (_, i) => term(i + 1)).join(' + ');
  return `rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function n(id) {
      return get(/databases/$(database)/documents/probe/$(id)).data.n;
    }
    function sumOk(d) {
      return (${sum}) == d.expected;
    }
    match /ctl/{id} {
      allow create: if request.resource.data.keys().hasOnly(['pfx', 'expected'])
          && sumOk(request.resource.data);
    }
  }
}`;
}

const triangular = (k) => (k * (k + 1)) / 2;

async function seedDocs(env, count) {
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    const batch = db.batch();
    for (const pfx of PREFIXES) {
      for (let j = 1; j <= count; j++) {
        batch.set(db.collection('probe').doc(`${pfx}_${j}`), { n: j });
      }
    }
    await batch.commit();
  });
}

async function attempt({ k, mode, ops = 1, shared = false, wrongBy = 0 }) {
  const env = await h.createEnv(rulesFor(k, mode));
  try {
    await env.clearFirestore();
    await seedDocs(env, Math.max(k, 3));
    const db = env.authenticatedContext('tester').firestore();
    const expected = (mode === 'same' ? k : triangular(k)) + wrongBy;
    const writes = [];
    for (let i = 0; i < ops; i++) {
      const pfx = shared ? 'a' : PREFIXES[i % PREFIXES.length];
      writes.push({ ref: db.collection('ctl').doc(`w${++counter}`), data: { pfx, expected } });
    }
    if (ops === 1) {
      await writes[0].ref.set(writes[0].data);
    } else {
      const batch = db.batch();
      writes.forEach((w) => batch.set(w.ref, w.data));
      await batch.commit();
    }
    return { allowed: true };
  } catch (e) {
    const msg = String(e.message || e).split('\n').map((l) => l.trim()).filter(Boolean).join(' | ').slice(0, 420);
    return { allowed: false, message: msg };
  } finally {
    await env.cleanup();
  }
}

function record(id, description, result) {
  const row = {
    id,
    description,
    result: result.allowed ? 'ALLOWED' : 'DENIED',
    message: result.allowed ? '' : result.message,
  };
  observations.push(row);
  console.log(`      CONTROL ${id} ${description} => ${row.result}${row.message ? '  [' + row.message + ']' : ''}`);
  return row;
}

describe('Limit control: are lookups evaluated, and does this emulator limit them?', function () {
  describe('E: evaluation proof (ASSERTED; if any of these fails the control is invalid)', function () {
    it('E1 3 distinct existing docs, correct sum → ALLOWED (lookups ran and returned the right values)', async () => {
      const r = record('E1', 'k=3 distinct docs, correct sum', await attempt({ k: 3, mode: 'distinct' }));
      assert.strictEqual(r.result, 'ALLOWED');
    });

    it('E2 same rule, sum wrong by 1 → DENIED (proves the lookup values are really used)', async () => {
      const r = record('E2', 'k=3 distinct docs, WRONG sum', await attempt({ k: 3, mode: 'distinct', wrongBy: 1 }));
      assert.strictEqual(r.result, 'DENIED');
    });

    it('E3 one of the 3 documents does not exist → DENIED (a lookup that must fail if it is evaluated)', async () => {
      const r = record('E3', 'k=3, last doc missing', await attempt({ k: 3, mode: 'missing' }));
      assert.strictEqual(r.result, 'DENIED');
    });

    it('E4 same document read 3 times, correct sum → ALLOWED', async () => {
      const r = record('E4', 'k=3, same doc x3, correct sum', await attempt({ k: 3, mode: 'same' }));
      assert.strictEqual(r.result, 'ALLOWED');
    });

    it('E5 same document read 3 times, wrong sum → DENIED', async () => {
      const r = record('E5', 'k=3, same doc x3, WRONG sum', await attempt({ k: 3, mode: 'same', wrongBy: 1 }));
      assert.strictEqual(r.result, 'DENIED');
    });
  });

  describe('L: single-document write, K DISTINCT existing documents (observation only)', function () {
    for (const k of [5, 9, 10, 11, 12, 15, 20, 25, 30]) {
      it(`L K=${k}`, async () => {
        record(`L${k}`, `single write, ${k} distinct docs, correct sum`, await attempt({ k, mode: 'distinct' }));
      });
    }
  });

  describe('S: single-document write, the SAME document read K times (observation only)', function () {
    for (const k of [10, 11, 25, 30]) {
      it(`S K=${k}`, async () => {
        record(`S${k}`, `single write, same doc x${k}`, await attempt({ k, mode: 'same' }));
      });
    }
  });

  describe('B: batched write, ops x k lookups (observation only)', function () {
    const cases = [
      { ops: 2, k: 8, shared: false },
      { ops: 2, k: 10, shared: false },
      { ops: 3, k: 8, shared: false },
      { ops: 3, k: 9, shared: false },
      { ops: 4, k: 8, shared: false },
      { ops: 3, k: 8, shared: true },
      { ops: 4, k: 8, shared: true },
    ];
    for (const c of cases) {
      const total = c.ops * c.k;
      it(`B ${c.ops} ops x ${c.k} lookups = ${total} total, ${c.shared ? 'shared' : 'private'} docs`, async () => {
        record(
          `B${c.ops}x${c.k}${c.shared ? 's' : 'p'}`,
          `batch of ${c.ops} writes, ${c.k} lookups each (${total} total), ${c.shared ? 'shared' : 'private'} docs`,
          await attempt({ k: c.k, mode: 'distinct', ops: c.ops, shared: c.shared })
        );
      });
    }
  });

  after(() => {
    console.log('\n================ LIMIT CONTROL SUMMARY (emulator only) ================');
    console.log(JSON.stringify(observations, null, 2));
    console.log('================ END LIMIT CONTROL SUMMARY ================\n');
  });
});
