# Shelved: Option D (owner-visible booker name), NOT applied

**Status: shelved by the project owner. `firebase/firestore.rules` does not contain this block. It was frozen at SHA-256 prefix `15c46e35f234` (v1, `maxSlots() { return 8; }`) when this was written; it is now v2, prefix `4f0efa2dbffe` (optional room image, see `docs/rules_limits.md` section 10). The candidate diff below was written against v1 and would need to be re-checked against v2 before use.**
Decision: owners see the booking's `user_id` with a short fallback label (Option 0). The owner screen should be built so a name can be shown later without a redesign.
Nothing below was compiled, tested or run. It is kept only as a possible later addition.

## What it would add

A subcollection `offices/{officeId}/bookers/{uid}` = `{ name, updated_at }`, written by the user in a request of their own before booking (never inside the
booking batch), readable only by the owner of that office. Name only; no email. The name must equal `users/{uid}.name`, so it is only as trustworthy as that user-editable field.

## Lookup cost (DERIVED from reading the rules; NOT measured)

| Request | Access calls | Limit |
|---|---|---|
| booker write (user, own request) | 1 (`get(users/uid)`) | 10 per request |
| booker get by an owner | 1 (`get(offices/officeId)`) | 10 per request |
| booker list query by an owner | not measured; the intended measurement is described below | 10 per request |
| booking create and cancel (8 slots) | unchanged: 9 of 10 per booking write; batch 17 executions / 10 distinct | 10 / 20 |

The list-query cost must **not** be claimed until measured. Intended control (not run): generated rules that never touch `firestore.rules`, a list rule with K distinct existing
documents and a value-dependent sum, K = 1, 9, 10, 11, against result sizes 1, 12 and 30. A per-query cost shows as K = 10 allowed and K = 11 denied at every result size.

## If it is ever applied (all of this is required, because any rules edit changes the hash)

1. Approve the exact diff below (or an updated one; the owner decided on 2026-11-23 that email stays out).
2. Add emulator tests, each denial paired with a control that succeeds when the same request is made correctly: user creates and updates their own booker document with a matching name;
   owner A reads it (get and list); denied: owner B (get and list), wrong name, another user's uid, owner A creating or updating a booker document, an email field, extra fields, delete.
3. Re-run the full existing suite on the new rules; the booking create and cancel tests must pass unchanged.
4. Re-run the production check on a throwaway project with the new file (the earlier production result applies only to hash `15c46e35f234`).

## Candidate diff against the frozen rules (hash `15c46e35f234`)

```diff
--- firestore.rules.orig	2026-11-23 00:33:57.352262242 +0200
+++ firestore.rules.new	2026-11-23 00:33:57.366044743 +0200
@@ -1,14 +1,17 @@
 rules_version = '2';
 
-// DeskBook Firestore security rules - Phase 2 spike version.
-// NOT YET RUN: this file has never been loaded by the Firestore emulator.
-// See docs/rules_limits.md for the lookup budget and docs/business_rules.md for the rules.
+// DeskBook Firestore security rules.
+// Verification status is deliberately NOT recorded in this file (it would go stale): see
+// docs/rules_limits.md (sections 7 and 9) and docs/rules_verification.md. Business rules: docs/business_rules.md.
 //
-// Lookup budget (access calls = get / exists / getAfter / existsAfter). ESTIMATE, not measured:
-//   booking create  : get(room) + 8 x getAfter(slot)            = 9  (per-operation limit: 10)
-//   slot create     : 1 x getAfter(booking), per slot           = 8 over the batch
-//   booking cancel  : 8 x existsAfter(slot) (+1 get(office) for an owner) = 8 or 9
-//   slot delete     : 1 x getAfter(booking), per slot           = 8 over the batch
+// Lookup budget (access calls = get / exists / getAfter / existsAfter). DERIVED by reading these rules
+// (docs/rules_limits.md section 8). Documented limits: 10 per single-document request, 20 per batch.
+//   booking create  : get(room) + 8 x getAfter(slot)            = 9 (booking write; limit 10)
+//   slot create     : 1 x getAfter(booking), per slot           = 1 per slot write, 8 over the batch
+//   booking cancel  : 8 x existsAfter(slot) (+1 get(office) for an owner) = 8 or 9 (limit 10)
+//   slot delete     : 1 x getAfter(booking), per slot           = 1 per slot delete, 8 over the batch
+//   booker write    : 1 x get(users)  (a request of its own, never inside a booking batch)
+//   booker read     : 1 x get(office) per get or list request (list: see docs/rules_limits.md)
 // Do not add an access call without updating that budget (docs/rules_limits.md).
 service cloud.firestore {
   match /databases/{database}/documents {
@@ -57,6 +60,33 @@
       allow write: if false;
     }
 
+    // ---------------------------------------------------------------- bookers
+    // offices/{officeId}/bookers/{uid} = { name, updated_at }: the booker's name, readable by the owner of
+    // THAT office only. Name only: no email. Written by the user in a request of their own BEFORE
+    // booking, never inside a booking batch, so the booking lookup budgets are unchanged.
+    // The name must equal users/{uid}.name. It is only as trustworthy as that field, which the user
+    // can edit. Collection-group queries are not matched (no {path=**} rule), so there is no
+    // cross-office listing.
+
+    // 1 access call: get(users/bookerUid). Only the user, only their own document; nobody else can write it.
+    function validBookerWrite(bookerUid) {
+      let b = request.resource.data;
+      return signedIn()
+          && request.auth.uid == bookerUid
+          && b.keys().hasOnly(['name', 'updated_at'])
+          && b.keys().hasAll(['name', 'updated_at'])
+          && b.name is string
+          && b.updated_at is timestamp
+          && b.name == get(/databases/$(database)/documents/users/$(bookerUid)).data.name;
+    }
+
+    match /offices/{officeId}/bookers/{uid} {
+      // 1 access call: get(office) via ownsOffice. The office comes from the path, not from the data.
+      allow get, list: if signedIn() && ownsOffice(officeId);
+      allow create, update: if validBookerWrite(uid);
+      allow delete: if false;
+    }
+
     // ---------------------------------------------------------------- rooms
     function validRoomShape(r) {
       return r.keys().hasOnly(['office_id', 'name', 'type', 'capacity', 'amenities', 'is_active'])
```

Note on the header part of the diff: the current header of the frozen file still says "NOT YET RUN". That is stale (the file was tested in the emulator and run once on production, see
`docs/rules_limits.md` sections 7 and 9). It is left as is because editing even a comment changes the hash.
