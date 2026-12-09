'use strict';
const fs = require('fs');
const os = require('os');
const path = require('path');
const crypto = require('crypto');
const { spawnSync } = require('child_process');

const MUTATIONS = {
  A: {
    file: 'mutation_A_no_slot_getafter.rules',
    what: 'per-slot getAfter(...) check removed from the booking create rule',
    watch: [/D1 8-slot booking missing slot/, /D3a/],
  },
  B: {
    file: 'mutation_B_pdf_existsafter.rules',
    what: "PDF-literal existsAfter(slot) instead of getAfter(slot).booking_id == bookingId",
    watch: [/D3a/, /D1 8-slot booking missing slot/],
  },
};

const key = (process.argv[2] || '').toUpperCase();
if (!MUTATIONS[key]) {
  console.error('Usage: node mutation_run.js A|B');
  process.exit(2);
}

const realRules = path.join(__dirname, '..', 'firestore.rules');
const mutationRules = path.join(__dirname, '..', 'mutations', MUTATIONS[key].file);
const sha = (p) => crypto.createHash('sha256').update(fs.readFileSync(p)).digest('hex').slice(0, 12);

function runMocha(label, rulesFile) {
  const out = path.join(os.tmpdir(), `deskbook-mutation-${key}-${label}-${process.pid}.json`);
  const env = { ...process.env };
  if (rulesFile) env.RULES_FILE = rulesFile;
  else delete env.RULES_FILE;
  const mocha = require.resolve('mocha/bin/mocha.js');
  const r = spawnSync(
    process.execPath,
    [mocha, 'bookings.test.js', '--timeout', '120000', '--exit', '--reporter', 'json', '--reporter-option', `output=${out}`],
    { cwd: __dirname, env, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 }
  );
  const rulesLine = (r.stdout || '').split('\n').find((l) => l.startsWith('[rules]')) || '[rules] (line not found)';
  if (!fs.existsSync(out)) {
    console.error(`${label}: mocha produced no JSON report. stderr:\n${(r.stderr || '').slice(0, 2000)}`);
    process.exit(1);
  }
  const j = JSON.parse(fs.readFileSync(out, 'utf8'));
  const status = new Map();
  j.passes.forEach((t) => status.set(t.fullTitle, { ok: true }));
  j.failures.forEach((t) => status.set(t.fullTitle, { ok: false, message: String((t.err && t.err.message) || '').split('\n')[0].slice(0, 300) }));
  return { label, rulesLine, status, passes: j.passes.length, failures: j.failures.length };
}

const realShaBefore = sha(realRules);
console.log(`MUTATION ${key}: ${MUTATIONS[key].what}`);
console.log(`real firestore.rules sha256 before: ${realShaBefore}`);
console.log(`mutated rules file: ${mutationRules} (sha256 ${sha(mutationRules)})\n`);

const mutated = runMocha('mutated', mutationRules);
const restored = runMocha('real', null);

console.log(`RUN 1, MUTATED rules : ${mutated.rulesLine}`);
console.log(`   ${mutated.passes} passing, ${mutated.failures} failing`);
console.log(`RUN 2, REAL rules    : ${restored.rulesLine}`);
console.log(`   ${restored.passes} passing, ${restored.failures} failing\n`);

const rows = [];
for (const [title, real] of restored.status) {
  const mut = mutated.status.get(title);
  if (mut && real.ok !== mut.ok) rows.push({ title, real, mut });
}

console.log('Tests whose outcome CHANGED between the real rules and the mutated rules:');
if (rows.length === 0) console.log('   (none)');
for (const r of rows) {
  console.log(`   - ${r.title}\n       real rules   : ${r.real.ok ? 'PASS (denied/allowed as intended)' : 'FAIL ' + r.real.message}\n       mutated rules: ${r.mut.ok ? 'PASS' : 'FAIL ' + r.mut.message}`);
}

console.log('\nWatched tests (the ones this mutation targets):');
for (const [title, real] of restored.status) {
  if (!MUTATIONS[key].watch.some((re) => re.test(title))) continue;
  const mut = mutated.status.get(title);
  let verdict;
  if (!real.ok) verdict = 'INVALID: the test does not pass on the real rules, so no conclusion can be drawn';
  else if (!mut) verdict = 'not run under the mutation';
  else if (mut.ok) verdict = 'still PASSES under the mutation (still denied): mutation NOT detected by this test';
  else verdict = 'FAILS under the mutation (the write was ALLOWED): mutation detected';
  console.log(`   ${title}\n       real rules: ${real.ok ? 'PASS' : 'FAIL'}   mutated rules: ${mut ? (mut.ok ? 'PASS' : 'FAIL') : 'n/a'}   => ${verdict}`);
}

const realShaAfter = sha(realRules);
console.log(`\nreal firestore.rules sha256 after : ${realShaAfter} (${realShaAfter === realShaBefore ? 'unchanged' : 'CHANGED - something edited the real rules!'})`);
process.exit(restored.failures === 0 && realShaAfter === realShaBefore ? 0 : 1);
