# Firestore rules: lookup limits (Phase 2 spike)

> **RULES HISTORY (2026-11-26): sections 3 to 9 below describe the rules version with SHA-256 prefix `15c46e35f234` (v1).**
> The rules were changed afterwards (v2, prefix `4f0efa2dbffe`: optional room image; v3, prefix `4ba0c64b945f`: room image gallery, emulator-tested, DEPLOYED 2026-11-30; v4, prefix `552d670ce7c6`: owner-created offices, emulator-tested and DEPLOYED 2026-12-02; v5, prefix `2d6669008a78`: optional room price, emulator-tested and DEPLOYED 2026-12-03). All evidence in this file
> (emulator and production) was produced with v1 and is NOT repeated for v2 or v3 except as listed in section 10.

> **STATUS (2026-11-22): emulator results (section 7) and ONE production run (section 9) exist, kept apart.**
> The project owner ran the suite, the limit control and two mutation tests in the Firestore emulator (section 7),
> and later one check against a real throwaway Firebase project (section 9). The production run accepted all three
> 8-slot operations and rejected every case that had to be rejected. Sections 3 to 5 are estimates and
> predictions written before any run; section 8 separates DERIVED counts (read from the rules) from MEASURED behaviour.
> Labels used throughout: **ESTIMATED / DERIVED** (from reading the rules), **MEASURED (emulator)**, **MEASURED (production)**.

## 1. What the spike checks

The PDF requires the booking and cancellation rules to be proven at the maximum of **8 slots** before the
rest of the app is built. The rules need access calls (`get`, `exists`, `getAfter`, `existsAfter`) for the room,
the office and every slot, and Firestore limits how many one request may make.

Official documentation (checked 2026-11-21): [Firestore quotas](https://firebase.google.com/docs/firestore/quotas.md.txt)
lists **10** access calls for single-document and query requests and **20** for multi-document reads,
transactions and batched writes. It does not mention `existsAfter()` and does not say how the 10 and the 20
combine inside one batch. The spike must settle that for the emulator.

## 2. How to run (you run this locally; nothing here was run by Claude)

### Prerequisites

| Need | Version | Source of the version |
|---|---|---|
| Node.js | **20 or newer** (the test harness itself needs 18+) | `engines` field of firebase-tools 15.37.0 on npm |
| Java (JDK) | **21 or newer** | `MIN_SUPPORTED_JAVA_MAJOR_VERSION = 21` in the source of firebase-tools 15.37.0 |
| Firebase CLI | `npm install -g firebase-tools` (15.37.0 was current when checked) | npm |
| Network | access to `storage.googleapis.com` on the first run (the CLI downloads the Firestore emulator jar, v1.22.0 with this CLI version) | CLI output |
| Free ports | 8080 (Firestore), 4500 (logging), 9150 (websocket) | `firebase.json` / CLI output |

No Firebase project, login, Flutter or Android tooling is needed. The emulator runs with the demo project ID `demo-deskbook`.

Check and paste: `node --version`, `java -version`, `firebase --version`.

### Commands

From the repository root (the folder that contains `firebase/` and `docs/`):

```
cd firebase/rules_test
npm install
cd ..
firebase emulators:exec --only firestore --project demo-deskbook "npm --prefix rules_test run test:all"
```

To keep a copy of the output while still seeing it:

- macOS / Linux / Git Bash: append `2>&1 | tee rules_test/rules_test_output.txt`
- Windows PowerShell: append `2>&1 | Tee-Object -FilePath rules_test/rules_test_output.txt`

Smaller runs (same wrapper, different script name at the end): `run test` (functional tests only, no probe)
or `run probe` (limit probe only). The probe starts the emulator rules many times and may take several minutes
(not timed yet).

### What to paste back

The **complete** terminal output (not a summary), plus the three version lines above. If anything fails,
also attach `firebase/firestore-debug.log`. `npm install` may print an `npm audit` warning about development
dependencies; that is expected and not related to the rules.

## 3. Estimated access calls (ESTIMATES, NOT MEASURED)

> Superseded in detail by section 8, which lists every lookup expression, the document it accesses, how many
> times it runs, and labels each number DERIVED or MEASURED. The table below is the pessimistic "every
> execution counts" estimate; every number in it is DERIVED from reading the rules, none is measured.

Assumptions: every call counts, even repeated reads of the same document (pessimistic); `resource.data`,
`request.resource.data` and `request.time` are not access calls; the owner role is checked only through the
office (`get(office)`), never through a `users` read.

| Operation (8 slots) | Rule's access calls | Estimate | Documented limit |
|---|---|---|---|
| Booking create | `get(room)` + 8 x `getAfter(slot)` | 9 | 10 per operation |
| Slot create (each of 8) | 1 x `getAfter(booking)` | 1 each, 8 in the batch | 10 per operation |
| **Create batch total** | | **17** | 20 per batch |
| Booking cancel by its user | 8 x `existsAfter(slot)` | 8 | 10 per operation |
| Booking cancel by the office owner | `get(office)` + 8 x `existsAfter(slot)` | 9 | 10 per operation |
| Slot delete (each of 8) | 1 x `getAfter(booking)` | 1 each, 8 in the batch | 10 per operation |
| **Cancel batch total** | | **16 (user) / 17 (owner)** | 20 per batch |
| Option C time checks (users before start, owners until finish) | uses `resource.data` | +0 | n/a |

There is no spare access call in the booking-create operation (9 of 10). Any new access call in that rule
(for example a `get()` on the `users` document) must be justified and its impact shown **before** it is added.

## 4. Design finding: `existsAfter` alone leaves a hole (reasoned first, then confirmed in the emulator, see 7.4)

The PDF's booking-create rule checks "all of those slot documents exist after the write (`existsAfter`)".
Taken literally this accepts the following write by Bob:

- a booking for 10:00-11:30 in room A1 whose `slot_ids` list the three slots that **Alice's booking already owns**,
- and **no slot documents written at all**.

All three listed slots exist after the write (Alice's), so the check passes. Bob then holds a *confirmed*
booking that overlaps Alice's, although the slot documents still belong to Alice. This breaks the business
rule "a room cannot have two confirmed bookings that overlap", and Bob's booking can never be cancelled
(the cancellation rule requires all of its listed slots to be gone, and the slot delete rule only lets a slot
go with its own booking).

The rules in `firebase/firestore.rules` therefore use `getAfter(slot).data.booking_id == bookingId`
instead of `existsAfter(slot)`. It is **the same one access call per slot** (9 of 10 is unchanged) and it also
requires the slot to point back to this very booking. Test **D3a** is written to catch this hole.

**Emulator result (MEASURED, section 7.4, mutation B):** with the PDF-literal `existsAfter`-only check in place of the
`getAfter(...).booking_id == bookingId` check, D3a was **allowed** (the phantom booking was accepted); with the real rules
D3a is denied. The fix costs the same single lookup per slot. The finding is therefore confirmed in the emulator; it has not been
run against production.

**Deviation from the PDF.** The PDF specifies `existsAfter` for this check. The real rules use `getAfter(...)` plus the
`booking_id` comparison instead. This is an intentional, documented deviation; it must be reported as such in the
project write-up and was found by this spike, not by the PDF.

## 5. Limit probe: method and limits of its conclusions

> **Outcome: the probe was ineffective** (all 13 series reached the cap of 25). Section 7.3 explains why and
> what replaced it. Treat the probe's numbers, and the predictions table below, as obsolete; they are kept only as a
> record of what was planned.

`firebase/rules_test/limit_probe/probe.test.js` loads temporary copies of the rules with K extra dummy
`exists()` calls (each wrapped in `|| true`, so the outcome never changes), then repeats a booking or a
cancellation with K = 0, 1, 2 ... until the emulator rejects the write. It reports `maxExtra`, the largest K
that still succeeded. Series with 1, 4 and 8 slots show how the headroom shrinks per slot.

What it can tell:
- whether the real 8-slot create and cancel (user path and owner path) succeed in the emulator (L1, L2a, L2b);
- how many more distinct access calls each operation tolerated before failing in this emulator version.

What it can **not** tell:
- the exact number of calls the real rules make. Converting `maxExtra` to a count assumes that the emulator
  enforces the documented 10 / 20, that dummy calls count like real ones, and that the real rules' repeated
  reads are not de-duplicated. If these do not hold, the conversion is wrong;
- why a write was rejected. A rejected probe write may be rejected for another reason than the limit; the
  emulator's first-failure message is printed and must be read;
- anything about **production Firestore**. A pass in the emulator is not proof that production enforces
  identical limits. A confirming run against a real Firebase project is recommended later (it needs your credentials).
- If `maxExtra` reaches the cap of 25, the dummy calls were probably not counted and the probe is ineffective.

### Expected outcomes under two hypotheses (PREDICTIONS from the estimates above, NOT results)

These only help read the real numbers. "Per-op" = only the 10-per-operation limit applies. "Batch" = the
20-per-batch total applies across the whole batch. If both apply, the smaller number wins.

| Probe | Per-op predicts `maxExtra` | Batch predicts `maxExtra` |
|---|---|---|
| L3 booking create op, n = 1 / 4 / 8 | 8 / 5 / 1 | 17 / 11 / 3 |
| L4 slot create ops (K per slot), n = 1 / 8 | 9 / 9 | 17 (capped by 9) / 0 |
| L5a cancel op by user, n = 1 / 4 / 8 | 9 / 6 / 2 | 18 / 12 / 4 |
| L5b cancel op by owner, n = 1 / 8 | 8 / 1 | 17 / 3 |
| L5c slot delete ops (K per slot), n = 1 / 8 | 9 / 9 | 18 (capped by 9) / 0 |
| L6 cancel by user, n = 8, no time checks | same as L5a n = 8 if Option C adds no lookups | same |

If the emulator de-duplicates repeated reads of the same document (for example `getAfter(booking)` called by
each slot rule), the real rules need fewer calls and the headroom is larger than predicted.

## 6. If the 8-slot case fails

Stop. Report the actual numbers. Propose a lower maximum (for example 4) or simpler rules. Change nothing
until approved. If the maximum changes, `maxSlots()` in `firestore.rules`, `MAX_SLOTS` in
`firebase/rules_test/helpers.js` and the future domain-layer constant change together.

## 7. Measured results (emulator only)

Source: raw terminal output of runs that the project owner executed locally and pasted back (Windows, Firestore
emulator "standard edition", Firebase client SDK 11.10.0 as printed in the log; the `node`, `java` and
`firebase --version` lines were not included). Claude did not run the emulator. **Everything here describes the
Firestore emulator, not production.** Derived counts and estimates are in sections 3 and 8 and are never labelled MEASURED.

### 7.1 Functional suite (`test:all`, 2026-11-22)

| Item | MEASURED result |
|---|---|
| Tests | **126 passing**, no failing line, 32 s, exit code 0 |
| Real rules at 8 slots (L1, L2a, L2b) | create, cancel by the booking's user and cancel by the office owner all **passed** |
| Old limit probe, 13 series | every series reached the cap (`maxExtra >= 25`); no information, see 7.3 |

### 7.2 Limit control (`run control`, 25 passing, 3 s, exit code 0)

Each lookup in the control rules is value-dependent (`get(d1).n + ... + get(dK).n == expected`), so a write can only succeed if
every lookup ran and returned the right value.

| Test | What was run | MEASURED outcome |
|---|---|---|
| E1 | 3 distinct existing docs, correct sum | ALLOWED |
| E2 | same, sum wrong by 1 | DENIED (`false`) |
| E3 | one of the 3 docs does not exist | DENIED (`Null value error`) |
| E4 / E5 | same doc read 3 times, correct / wrong sum | ALLOWED / DENIED |
| L5, L9, L10 | single-document write, 5 / 9 / 10 distinct existing docs | ALLOWED |
| L11, L12, L15, L20, L25, L30 | single-document write, 11 to 30 distinct existing docs | DENIED (`Service call error. Function: [get]`) |
| S10, S11, S25, S30 | single-document write reading the **same** doc 10 / 11 / 25 / 30 times | ALLOWED |
| B2x8p, B2x10p | batch of 2 writes, 8 or 10 distinct docs each, private (16 or 20 distinct docs in total) | ALLOWED |
| B3x8p, B3x9p, B4x8p | batch of 3 or 4 writes, 8 or 9 distinct docs each, private (24, 27, 32 distinct docs in total) | DENIED |
| B3x8s, B4x8s | batch of 3 or 4 writes, each reading the **same** 8 docs (24 or 32 executions, 8 distinct docs) | ALLOWED |

What these measurements show (emulator):

1. The lookups are really evaluated (E1 to E3). A lookup of a missing document fails the write.
2. For a single-document write, 10 distinct documents were accepted and 11 were rejected. This matches the documented limit of 10.
3. Reading one document 30 times in one write was accepted: repeated `get` calls on an identical path are not counted separately.
4. For a batch, 16 and 20 distinct documents in total were accepted and 24, 27 and 32 were rejected. This matches the documented 20 per batch.
5. In a batch where all writes read the same documents, 24 and 32 lookup executions were accepted. Identical `get` paths shared across the writes of one batch are not counted separately either.

What they do **not** show:

- **Which exact limit.** 20 distinct documents passed and 24 failed; 21 to 23 were not tested, so "20 per batch" is consistent with the result, not pinned by it. The per-operation limit of 10 was measured on single-document writes only; a write of 11 lookups inside a batch was not tested.
- **Why a write failed.** The error text never names a limit. For L11 to L30 it names the path `probe/a_1` (the first document in the sum, not the 11th), so the text is no evidence of which call overflowed. The limits are inferred from the allowed/denied pattern.
- **Caching of other lookup functions.** Only `get` was tested. Whether repeated `getAfter`, `exists` or `existsAfter` calls on one path are counted once, and whether `get` and `getAfter` on the same path count as one lookup or two, was **not measured**.
- **Anything about production Firestore.**

### 7.3 Why the old probe was ineffective

The old probe added dummy lookups written as `(exists(<path>) || true)` on paths of documents that did not exist. All 13 series passed up to the
cap of 25, although the control shows this emulator rejects 11 distinct existing-document lookups in one write.

What the control settles, and what it does not:

| Candidate explanation | Status |
|---|---|
| The emulator does not enforce the limits | **Ruled out** by 7.2 (it rejects 11 distinct lookups and 24 distinct documents per batch) |
| Repeated reads of one document were cached | **Not applicable**: the dummy paths were distinct from one another by construction |
| Rule text edits did not take effect | No evidence for it: every generated control ruleset took effect (E2, E3) |
| The `\|\| true` form made the lookups unobservable or skippable | **Possible, not isolated** |
| Lookups of non-existent documents are not counted | **Possible, not isolated** |

So the probe's non-counting is explained by one or both of its two unusual features (`|| true`, missing documents). Which one was not isolated, and it
does not need to be: the control replaces the probe. Its `>= 25` numbers say nothing about the headroom of the real rules and are discarded.

### 7.4 Mutation tests (emulator): the tests do detect the weakening

`bookings.test.js` has 47 tests. Each mutation was run against its mutated rules and then against the restored real rules. The real
`firestore.rules` checksum was `15c46e35f234` before and after both runs.

| | Mutated rules | Restored real rules | Tests that changed outcome |
|---|---|---|---|
| **A**: per-slot `getAfter(...)` check removed | 38 passing, 9 failing | 47 passing, 0 failing | D1 missing slot #1 to #8 (all 8) and D3a: **allowed** under the mutation |
| **B**: PDF-literal `existsAfter` only | 46 passing, 1 failing | 47 passing, 0 failing | D3a only: **allowed** under the mutation; D1 stayed denied |

Reading:

- Without the per-slot lookup, a booking with a missing slot is accepted (all eight D1 variants), and so is the phantom booking (D3a). Exactly the nine tests predicted
  in advance changed; no other validation blocked D1.
- With the PDF's `existsAfter` check, the missing-slot case is still rejected (`existsAfter` is false for a missing slot), but the phantom booking of D3a is accepted. The
  `getAfter(...).booking_id == bookingId` check in the real rules closes it at the same cost of one lookup per slot.
- This shows the tests detect these two weakenings. It does not show there are no other holes.

### 7.5 Status of the 8-slot maximum, as far as the emulator goes

The maximum stays at **8**. In the emulator it is **supported**: all three real 8-slot operations (create, cancel by the user, cancel by the owner) were accepted by an
emulator that enforces the 10 / 20 limits (7.1, 7.2). The emulator result is not evidence about production. The production result is in section 9.

## 8. Lookup counts in the real rules, 8 slots (DERIVED, with MEASURED behaviour marked)

Labels: **DERIVED** = counted by reading `firebase/firestore.rules`; **MEASURED** = an emulator result in section 7. "Runs" counts executions of
the expression; "distinct documents" counts different documents accessed. Example: booking `M` in room `roomA1`, slots `roomA1_<startMs + k*1800000>` (k = 0..7), office `officeA`.

### 8.1 Every lookup in the real rules

| Line | Function | Expression | Document accessed | Used in |
|---|---|---|---|---|
| 29 | `ownsOffice` | `get(offices/$(officeId))` | `offices/<officeId>` | room create (line 78), room update (84), owner path of cancel (169), booking read (188) |
| 98 | `roomBookable` | `get(rooms/$(d.room_id))` | `rooms/<room_id>` | booking create |
| 113 | `slotClaimed` | `getAfter(slots/$(d.slot_ids[k]))` | `slots/<slot_ids[k]>`, one document per k | booking create |
| 155 | `slotGone` | `existsAfter(slots/$(old.slot_ids[k]))` | `slots/<slot_ids[k]>`, one document per k | booking cancel |
| 198 | `slotMatchesBooking` | `getAfter(bookings/$(s.booking_id))` | `bookings/<booking_id>` | slot create |
| 225 | `validSlotDelete` | `getAfter(bookings/$(s.booking_id))` | `bookings/<booking_id>` | slot delete |

Lines 29, 78, 84 and 188 are not part of a booking create or cancel batch except through line 169 (owner cancel).

### 8.2 Booking create, 8 slots (one batch: 1 booking write + 8 slot writes)

| Expression (line) | Document accessed (example) | Runs | In which write | Count | Label |
|---|---|---|---|---|---|
| `get(rooms/..)` (98) | `rooms/roomA1` | 1 | the booking write | 1 | DERIVED |
| `getAfter(slots/..)` (113) | `slots/roomA1_<start + k*1800000>`, 8 different docs | 8 | the booking write | 8 | DERIVED |
| `getAfter(bookings/..)` (198) | `bookings/M` (the same doc every time) | 1 per slot write | each of the 8 slot writes | 8 in the batch | DERIVED |

| Write | Executions | Distinct documents | Documented limit | Label |
|---|---|---|---|---|
| booking write | 9 | 9 (room + 8 slots) | 10 per operation | DERIVED |
| each slot write | 1 | 1 (`bookings/M`) | 10 per operation | DERIVED |
| **whole batch** | **17** | **10** (room, 8 slots, booking) | 20 per batch | DERIVED |

### 8.3 Booking cancel, 8 slots (one batch: 1 booking update + 8 slot deletes)

| Expression (line) | Document accessed (example) | Runs | In which write | Count | Label |
|---|---|---|---|---|---|
| `existsAfter(slots/..)` (155) | `slots/roomA1_<start + k*1800000>`, 8 different docs | 8 | the booking update | 8 | DERIVED |
| `get(offices/..)` (29, via 169) | `offices/officeA` | 1, **owner path only** | the booking update | 0 (user) / 1 (owner) | DERIVED |
| `getAfter(bookings/..)` (225) | `bookings/M` (the same doc every time) | 1 per slot delete | each of the 8 slot deletes | 8 in the batch | DERIVED |

| Write | Executions | Distinct documents | Documented limit | Label |
|---|---|---|---|---|
| booking update, user | 8 | 8 (slots) | 10 per operation | DERIVED |
| booking update, owner | 9 | 9 (8 slots + office) | 10 per operation | DERIVED |
| each slot delete | 1 | 1 (`bookings/M`) | 10 per operation | DERIVED |
| **whole batch, user** | **16** | **9** (8 slots, booking) | 20 per batch | DERIVED |
| **whole batch, owner** | **17** | **10** (8 slots, booking, office) | 20 per batch | DERIVED |

The "user path: 0 office lookups" count assumes that `||` in `cancellerAllowed` stops after its first side is true. That short-circuit was **not measured**. If both
sides were evaluated, the user path has 9 executions in the booking update (still within 10) and 17 in the batch.

### 8.4 Repeated reads of the same document

- The only repeated reads are `getAfter(bookings/M)` (lines 198 and 225): the same path, once in **each of the 8 slot writes** of the same atomic batch. This is derived from the rules
  (every slot document carries the same `booking_id`).
- Everything else accesses 8 different slot documents once each, or one room or one office once.
- No document is accessed by two different expressions or functions in these batches: rooms, slots, bookings and offices are different collections, and the slot paths are
  reached by exactly one function in each batch (`getAfter` in create, `existsAfter` in cancel). So the question whether `get` and `getAfter`, or `exists` and `existsAfter`, on one path
  count once or twice **does not arise** in these rules (DERIVED). It was **not measured**.
- **Do the measurements show caching for these rules? No.** The control (7.2) showed that repeated `get` calls on an identical path are not counted separately, within one write and across the
  writes of one batch. It did not test `getAfter`, so it does not show that the eight `getAfter(bookings/M)` calls are counted once.
- The conclusion below does not depend on caching.

### 8.5 Margin (DERIVED unless marked)

| Operation | Without any caching (executions) | With per-document counting (distinct docs) | Documented limit |
|---|---|---|---|
| booking write in a create | 9 | 9 (no repeats inside this operation) | 10 per operation: **1 spare either way** |
| create batch | 17 | 10 | 20: 3 to 10 spare |
| cancel update, user / owner | 8 / 9 | 8 / 9 | 10: 1 to 2 spare |
| cancel batch, user / owner | 16 / 17 | 9 / 10 | 20: 3 to 11 spare |

- The tightest point is the **booking write of a create (and the owner's booking update of a cancel): 9 of 10 lookups, with no repeated documents that caching could remove.** That is the margin that matters, and it does not depend on any caching behaviour.
- By the same arithmetic these rules reach the per-operation limit at **9 slots** (`slots + 1 = 10`) and exceed it at 10. The maximum of 8 therefore leaves exactly one slot of margin (DERIVED; assumes the per-operation limit is 10 distinct documents, which was measured only for single-document writes).
- **MEASURED:** the real rules accepted all three 8-slot operations in an emulator that rejects 11 distinct lookups in a single write and 24 distinct documents in a batch (7.1, 7.2). No measurement gave the real rules' exact count or their headroom; the old probe that tried to was ineffective (7.3).
- Not measured in the emulator: production Firestore. One production run is recorded separately in section 9 (it did not measure counts either).

## 9. Production result (MEASURED on production Firestore: one run, one project, one date)

This section is separate from section 7 and from the DERIVED counts in section 8. Nothing in it is an emulator result.

### 9.1 What was run

| Item | Value |
|---|---|
| Date | 2026-11-22 (script timestamps 19:59 UTC; the owner's local clock showed the evening of the same day) |
| Project | a throwaway Firebase project created for this check: `deskbook-rules-check-t5w8r`; Firestore `(default)` database, location `europe-west1` |
| Rules deployed | the real `firebase/firestore.rules`: SHA-256 `15c46e35f234886e94d7f7049aa5b14bb14a3902ed019cdc9a3613a23f48f7c3` (printed by `certutil` on the file immediately before the deploy), `maxSlots() { return 8; }` on line 19. The deploy printed "released rules firestore.rules to cloud.firestore". The deployed ruleset was not read back from the project, so "deployed = this file" rests on the deploy command, not on a read-back. |
| Client | `firebase` JS SDK 11.10.0 (as printed in the log) signed in as four test users with Auth custom tokens (alice, bob, ownerA, ownerB); the script checked the token audience equals the project ID |
| Script | `firebase/prod_check/prod_check.js`, 13 steps, run once successfully (`npm run check`) |
| Result | **13 of 13 steps matched the expected outcome; exit code (`%ERRORLEVEL%`) 0** |
| First attempt | aborted at sign-in with `auth/api-key-not-valid` because the placeholder text was still in `FIREBASE_API_KEY`; it printed no step result, so it did not reach any booking step. The second attempt is the run recorded here. |

Source: raw terminal output pasted by the project owner, who redacted the API key, an e-mail address and the names of other projects before pasting. Claude did not run anything and did not see the unredacted output.

### 9.2 Outcome per step (MEASURED, production)

| Step | Operation | Expected | Actual |
|---|---|---|---|
| P1 | Alice creates an **8-slot** booking (booking + 8 slots, one batch) | ALLOWED | **ALLOWED**; 8 slots in the database afterwards |
| P2 | Alice cancels it (**user path**: update + 8 slot deletes) | ALLOWED | **ALLOWED**; 0 slots afterwards |
| P3a | Alice creates another 8-slot booking (setup) | ALLOWED | ALLOWED |
| P3b | Owner A cancels it (**owner path**, adds the office lookup) | ALLOWED | **ALLOWED**; 0 slots afterwards |
| P4 | 9-slot booking | DENIED | **DENIED** (`PERMISSION_DENIED`) |
| P5 | D1: 8-slot booking with slot #8 missing | DENIED | **DENIED** |
| P6a | Booking X (Alice, 10:00 to 11:30, 3 slots), setup | ALLOWED | ALLOWED |
| P6b | D3a: Bob's phantom booking lists X's slots, writes no slot documents | DENIED | **DENIED** |
| P8 | Bob books the identical 10:00 to 11:30 | DENIED | **DENIED** |
| P8b | Bob books 11:30 to 12:30 (back to back with X) | ALLOWED | ALLOWED |
| P7a | Alice creates an 8-slot booking (setup) | ALLOWED | ALLOWED |
| P7b | D4: cancellation that leaves slot #8 behind | DENIED | **DENIED** |
| P9 | Owner B (a different office) cancels Alice's booking in office A | DENIED | **DENIED** |
| end | state of the P7 booking after P7b and P9 | `confirmed`, 8 slots | `confirmed`, 8 slots |

### 9.3 What this shows (production, this one run)

- The three real operations at the maximum, **8-slot create, 8-slot cancel by the booking's user and 8-slot cancel by the office owner, were all accepted** by production Firestore with the deployed rules.
  The owner cancel is the heaviest of them by the derived counts (section 8.3: 10 distinct documents and 17 executions in the batch).
- **The cases that must be denied were denied:** the 9-slot booking (P4), the missing slot (D1, P5), the phantom booking that lists another booking's slots (D3a, P6b), the cancellation that leaves a slot behind (D4, P7b),
  the identical overlap (P8) and the cross-office owner (P9). The back-to-back booking (P8b) was allowed.
- Both rejected cancellations (P7b and P9) targeted the same booking, `pc-m7` (`prod_check.js`, the P7b and P9 steps). The one end-state check, made after both, found `pc-m7` still `confirmed` with all 8 slots. It was not checked between the two attempts.
- The 8-slot maximum is therefore **confirmed on production Firestore for these operations**, in this project, at this time.

### 9.4 What this does not show

- **One run, one project, one date.** Firestore's limits and rule evaluation can change; the documented limits (10 per single-document request, 20 per batch) are the vendor's and can be revised. Re-run `prod_check` (docs/rules_verification.md, section 4) in a fresh throwaway project before relying on this after a long gap or a Firebase change. The rules were not re-run on the app's own project, which this check never touched.
- **The exact production limits and the real margin were not measured.** The run only shows that the real rules fit. The margin is still the derived one (8.5): the booking write of a create and the owner's booking update of a cancel use 9 of 10 lookups, one spare. No production measurement shows whether production counts repeated reads of one document once or several times; the conclusion does not depend on it (8.4).
- **Why each denial happened is not shown.** Production returns only `PERMISSION_DENIED`, with no rule or line. A denial confirms the outcome, not which check produced it. The mutation tests (7.4) that tie D1 and D3a to the per-slot `getAfter` check were run in the emulator only; the production run did not mutate the rules.
  P4 in particular was denied by the rules but the run does not show whether the slot-count check or a lookup limit did it.
- **Coverage is the 13 steps.** One room, one office, UTC slots on fixed future days, four users. The rest of the emulator suite (section 7.1) was not repeated on production.
- **The cleanup of the `pc-*` test data is a script step that prints nothing.** The run ended with exit code 0, which means it did not throw, but the output does not show the emptied collections. The project is to be deleted anyway (docs/rules_verification.md, section 4, cleanup).
- The mutation-test conclusions, the control test and the derived counts keep their original labels; this run does not turn any of them into production measurements.

### 9.5 Decision record

`firestore.rules` is unchanged by this run (SHA-256 prefix `15c46e35f234`) and `maxSlots()` stays at **8**. No Phase 3 work has started.

## 10. Rules history

| Version | SHA-256 | Date | Change | Evidence |
|---|---|---|---|---|
| v1 | `15c46e35f234886e94d7f7049aa5b14bb14a3902ed019cdc9a3613a23f48f7c3` | frozen until 2026-11-26 | Initial rules, `maxSlots() = 8`. | Emulator: sections 7.x. Production: section 9 (one run). Unchanged by this section. |
| v2 (**DEPLOYED** to `deskbook-74922`, 2026-11-26, `firebase deploy --only firestore:rules`, hash checked first) | `4f0efa2dbffe8fdfe9b0314f8188ff437098b2d7c8c068db12dbb208acbadfed` | 2026-11-26 | `rooms` documents may carry one optional field `image_base64`: a string of at most 200000 characters (`maxImageChars()`), checked in `validRoomShape`. No `get` / `exists` / `getAfter` was added. | Emulator tests `firebase/rules_test/room_image.test.js` plus the unchanged existing suite, control and mutations A and B: **MEASURED (emulator, 2026-11-26, one run):** `test:all` 134 passing, 0 failing (the 126 earlier tests unchanged plus the 8 new `room_image.test.js` tests I1-I8); limit control 25 passing; mutation A detected (8 x D1 + D3a flip), mutation B detected (D3a flips), as in the v1 runs. Production: v2 is deployed, but its behaviour with a maximum-size room image (8-slot booking and cancel on such a room) is **not yet verified** on production. |
| v3 (**DEPLOYED** to `deskbook-74922`, 2026-11-30, `firebase deploy --only firestore:rules --project deskbook-74922`, full SHA-256 checked first with certutil; compiled and released) | `4ba0c64b945f96ef7dd2bc58ddaa11bd897cd4a5bf2d364f3069646e9165dedc` | 2026-11-27 | `rooms` documents may carry an optional list `images_base64`: at most 5 items (`maxImages()`), each a string of at most 200000 characters (`maxImageChars()`), total of all items at most 900000 characters (`maxTotalImageChars()`); the old `image_base64` stays valid; a room may not carry both fields. Checked in `validRoomShape` with five explicit index checks (no loops in rules). No `get` / `exists` / `getAfter` was added; lookup counts are unchanged (DERIVED from the rule text). Diff approved by the project owner on 2026-11-27, including the total check in the rules. | **MEASURED (emulator, 2026-11-27, one run, project `demo-deskbook`, rules loaded with prefix `4ba0c64b945f`):** `room_gallery.test.js` 9 passing (I9–I17); `test:all` 143 passing (134 from v2 + 9 new); control 25 passing; mutation A: mutated 38 passing / 9 failing, real rules 47 passing / 0 failing, 9 mutation-detected (8×D1 + D3a); mutation B: mutated 46 passing / 1 failing, real rules 47 passing / 0 failing, D3a detected, the 8×D1 tests do not detect B (same pattern as v2). I17: 8-slot booking create, user cancel and owner cancel allowed with a 900000-character gallery on the room. NOT measured: production behaviour of v3 (deployed, but no real booking with a large gallery has been run yet). |
| v4 (**DEPLOYED** to `deskbook-74922`, 2026-12-02, `firebase deploy --only firestore:rules --project deskbook-74922` from the `firebase` folder, full SHA-256 checked first; compiled and released, as reported by the project owner) | `552d670ce7c6fa6ef52a415934f3f90e6f34493678a58075602c03b8cd7fb7c0` | 2026-12-02 | (1) `users` create also allows `role == 'owner'` (was `'user'` only). (2) New `validOfficeShape()`: fields exactly name, address, owner_id, opening_time, closing_time and optional time_zone; name 1–80 and address 1–200 characters; opening/closing match `HH:mm` (00:00–23:59) and opening < closing; time_zone a string of at most 64 characters. (3) `offices`: read for signed-in users; create only when `owner_id == request.auth.uid` and the shape is valid; update only by the current owner, `owner_id` unchanged, shape valid; delete denied for everyone. No role check on office create (it would cost one `get(users/uid)` and protects nothing, because the role is chosen by the user). No `get` / `exists` / `getAfter` added to booking or slot paths; lookup counts are unchanged (DERIVED from the rule text). Diff approved for emulator tests by the project owner on 2026-12-02. | **MEASURED (emulator, 2026-12-02, one run, project `demo-deskbook`, rules loaded with prefix `552d670ce7c6`, hash checked with certutil first):** `test:all` 153 passing (143 + 10 new `office_write.test.js` O1–O10; A8b and A5j updated in `owner_authz.test.js`); control 25 passing; mutation A: mutated 38 passing / 9 failing, real rules 47 passing / 0 failing; mutation B: mutated 46 passing / 1 failing (D3a), real rules 47 passing / 0 failing. Same results as v3 on the existing tests. A first attempt the same day ran on v3 because the copy step failed (hash `4ba0c64b945f` was printed); it is not v4 evidence and only repeated the v3 baseline (143 / 25 / 9 fail / 1 fail). Covered by the emulator: rules compile; string `<` and `matches()` on opening/closing times (O4); owner create, edit with `update()` keeping `time_zone` on a console-style office, no delete, owner signup (O1–O9); 8-slot booking create, user cancel and owner cancel on an app-created office (O10). Lookup counts on booking paths are DERIVED (no access call added), not measured. **Step 26 app checks on the device (project owner, 2026-12-03, all 9 passed, production Firestore under v4):** new owner sign-up, office validation, edit office, console office keeps owner_id/time_zone, add room, user books 8 slots and cancels in an app-created office, old console owner, airplane-mode save error, picture regression. **Post-deploy device checks (project owner, 2026-12-02, all passed):** existing owner and user logins unchanged; owner sign-up succeeds and opens the owner side ("No offices are assigned yet"); test account cleaned up. NOT measured: booking create/cancel in production under v4, the app's office screens, a console-made office with extra fields. |
| v5 (**DEPLOYED** to `deskbook-74922`, 2026-12-03, `firebase deploy --only firestore:rules --project deskbook-74922` from the `firebase` folder, full SHA-256 checked first; compiled and released, as pasted by the project owner) | `2d6669008a786d774e2d6212be323d5bd8dd165b87604d09129d3baa60c9e9a9` | 2026-12-03 | `rooms` documents may carry an optional `price_per_hour`: an int from 0 to 100000 (`maxPricePerHour()`), whole EGP, 0 = free, missing = no price. `validRoomShape` allows the new key in `hasOnly` and checks `is int` and the range when the key is present. The currency is not stored (no `currency` field is allowed). Nothing else changed: users, offices, bookings, slots and the image/gallery checks are as in v4. No `get` / `exists` / `getAfter` was added; lookup counts are unchanged (DERIVED from the rule text): room write 1, booking create 9 of 10, cancel 8 or 9. Diff approved by the project owner on 2026-12-03 for emulator tests only (NOT for deploy); proposal file `deskbook-rules-v5-price-proposal.txt`. | **MEASURED (emulator, 2026-12-03, one run, project `demo-deskbook`, rules loaded with prefix `2d6669008a78`, full hash checked with certutil first):** `test:all` 160 passing (153 + 7 new `room_price.test.js` P1–P7, all passed); control 25 passing; mutation A: mutated 38 passing / 9 failing, real rules 47 passing / 0 failing; mutation B: mutated 46 passing / 1 failing (D3a), real rules 47 passing / 0 failing. Same control and mutation results as v4. Covered by the emulator: rules compile; price optional, ints 0, 150 and 100000 allowed; 100001, -1, decimals, string, boolean, null, list and map denied; owner adds, changes and removes the price, other owner and user denied; `currency`, `price` and `total` fields denied; price with a 900000-character gallery allowed, both image fields or over the total denied (P6); 8-slot booking create, user cancel and owner cancel on a room with a price and a full gallery (P7). Lookup counts are DERIVED (no access call added), not measured. Post-deploy device checks of v5: none reported yet. NOT measured: production behaviour of v5, the real app writing a price (the app step is not built), and that the Flutter app's int is accepted by `is int` on a device. |
| v6 (**PROPOSED, NOT DEPLOYED**: written 2026-12-05, emulator tests written but NOT RUN yet) | `ce3993347ff4941bed5e730b28e42c0abd163afc240f9bc7dc1141ca4e7a9286` | 2026-12-05 | `offices` documents may carry three OPTIONAL fields (`validOfficeShape`): `city` (string, 1 to 60 characters), `lat` (number, -90 to 90) and `lng` (number, -180 to 180). `lat` and `lng` must both be present or both be missing (`('lat' in o) == ('lng' in o)`). The three keys are added to `hasOnly`; no other key is allowed. Nothing else changed: users, rooms, bookings, slots, the owner_id rules and the no-delete rule are as in v5. No `get` / `exists` / `getAfter` was added, so the lookup counts are unchanged (DERIVED from the rule text): room write 1, booking create 9 of 10, cancel 8 or 9. An office without these fields stays valid. | **NOT RUN.** Tests: `firebase/rules_test/office_location.test.js` L1 to L10 (create with and without the fields, range limits and NaN/infinity, lat without lng, wrong types, city length, unknown location-like fields, owner add/change/remove with `update()`, one-coordinate edits denied, other owner / user / anonymous denied, old offices still valid, read and rooms in a pinned office). Each denial has an allowed control in the same test. To run: `firebase emulators:exec --only firestore --project demo-deskbook "npm --prefix rules_test run test:all"` from the `firebase` folder, paste the full output. Deploy only after that passes and the SHA-256 above is checked. Deploy BEFORE anyone installs the app version that saves a map pin, or saving an office with a pin is rejected. |

What stays DERIVED (read from the rule text, not measured): booking create is still 1 `get(room)` + 8 `getAfter(slot)` = 9 of 10, and
cancel is 8 `existsAfter` (+1 `get(office)` for an owner). The `get(room)` inside the booking create rule now reads a room document that can hold up to about 200 KB. **MEASURED (emulator, test I8):** an 8-slot booking create, a user cancel and an owner cancel were all allowed with a 200000-character image on the room. **Not shown on production** for v2; that needs one real 8-slot booking on a room with a maximum-size image (to be done from the app, one run, one project, one date).
