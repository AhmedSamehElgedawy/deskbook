'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const realPath = path.join(__dirname, '..', 'firestore.rules');
const real = fs.readFileSync(realPath, 'utf8');
const sha = (s) => crypto.createHash('sha256').update(s).digest('hex').slice(0, 12);

const REMOVED =
  "              && getAfter(/databases/$(database)/documents/slots/$(d.slot_ids[k])).data.booking_id\n" +
  "                  == bookingId";

const PDF_LITERAL =
  "              && existsAfter(/databases/$(database)/documents/slots/$(d.slot_ids[k]))";

function mutate(text, from, to) {
  const count = text.split(from).length - 1;
  if (count !== 1) throw new Error(`expected the text exactly once in firestore.rules, found ${count}:\n${from}`);
  return text.replace(from, () => to);
}

const header = (name, what) =>
  `// MUTATION ${name}: ${what}\n// Generated from firebase/firestore.rules by make_mutations.js. NEVER deploy this file.\n`;

const outA = header('A', 'per-slot getAfter(...) check removed from slotClaimed(); everything else identical.') +
  mutate(real, REMOVED, '');
const outB = header('B', 'PDF-literal existsAfter(slot) instead of getAfter(slot).booking_id == bookingId.') +
  mutate(real, REMOVED, PDF_LITERAL);

fs.writeFileSync(path.join(__dirname, 'mutation_A_no_slot_getafter.rules'), outA);
fs.writeFileSync(path.join(__dirname, 'mutation_B_pdf_existsafter.rules'), outB);

console.log('real firestore.rules sha256:', sha(real), '(read only, not modified)');
console.log('\nLines removed from slotClaimed() in both mutations (quoted exactly):\n' + REMOVED);
console.log('\nMutation B puts this single line in their place:\n' + PDF_LITERAL);
console.log('\nWritten: mutation_A_no_slot_getafter.rules, mutation_B_pdf_existsafter.rules');
