# Rules verification procedures (written by Claude, run by the project owner)

> **Rules history:** the procedures and results in this file were written for rules v1 (SHA-256 prefix `15c46e35f234`).
> The rules are now v2 (prefix `4f0efa2dbffe`, optional room image; v3 applied but not deployed: prefix `4ba0c64b945f`). See `docs/rules_limits.md`, section 10.
> Wherever a check below says the hash must start with `15c46e35f234`, it now must start with `4f0efa2dbffe`; the dated
> run notes below are unchanged evidence of the v1 runs.

Claude has not run anything described here. Every "expected" or "predicted" statement is reasoning to help
read the real output; it is not a result. Paste the complete output of each command back for review.

Commands assume you start in the `firebase/` folder of the repository, after `npm install` in
`firebase/rules_test` (see `docs/rules_limits.md`, section 2, for prerequisites).

---

## 1. Why every probe reached `>= 25`

Facts from the pasted output and the probe code:

- The three baselines (8-slot create, 8-slot cancel by user, 8-slot cancel by owner) passed with the real rules.
- All 13 probe series ran from K = 0 to K = 25 without a single rejection.
- Each dummy lookup in the probe was written as `(exists(<path>) || true)`, on a path that did **not exist**, and the
  paths were distinct from each other within an operation.

Candidate explanations. The output cannot tell them apart:

| # | Candidate | Why it is possible |
|---|---|---|
| 1 | Short-circuit or constant folding | `\|\| true` has the same value whether or not `exists()` ran, and an error inside it is swallowed. The evaluator may never have run the lookup. |
| 2 | Lookups on non-existent documents are not counted (or are cheap) | Every dummy path pointed at a document that did not exist. |
| 3 | Repeated or cached reads are not counted | By construction the dummy paths were distinct, so this does not apply to them. It still matters for the real rules: every slot rule calls `getAfter(booking)` on the same booking. |
| 4 | This emulator does not enforce the limit, or enforces a higher one | Nothing in the probe could show a limit being enforced. |
| 5 | The patched rules were not the rules in force | The patch checked that its anchor text existed once, but nothing proved the emulator used the patched text. |

The probe could not detect any of these, because a rule ending in `|| true` can never reveal whether the lookup ran.

**Outcome after the control run (MEASURED in the emulator; details in `docs/rules_limits.md`, 7.3):** candidate 4 is ruled out (the
emulator rejects 11 distinct lookups in one write). Candidate 3 never applied (distinct paths). Candidate 5 has no evidence for it (every generated
ruleset took effect). Candidates 1 and 2 remain possible and were not isolated; at least one of them made the old probe's dummy lookups uncounted. The control replaces
the probe, and the probe's `>= 25` numbers are discarded.

## 2. Decisive control test (emulator)

File: `firebase/rules_test/limit_control/control.test.js`. It generates its own rules (it never touches
`firestore.rules`) and uses a scratch collection `ctl`.

Design: the rule is `get(doc1).data.n + ... + get(docK).data.n == request.resource.data.expected`.
Each lookup targets a **distinct, existing** document holding `n = its own index`. No `|| true`, no short-circuit
possible: the write can only be allowed if all K lookups were evaluated and returned the right values.

Command:

```
firebase emulators:exec --only firestore --project demo-deskbook "npm --prefix rules_test run control"
```

### Part E: proof that lookups are evaluated (asserted)

| Test | Expected | What it proves |
|---|---|---|
| E1 3 distinct docs, correct sum | ALLOWED | lookups ran and returned the right values |
| E2 same rule, sum wrong by 1 | DENIED | the looked-up values are really used |
| E3 one of the 3 documents does not exist | DENIED | a lookup that **must fail if it is evaluated** |
| E4 / E5 same document read 3 times, correct / wrong sum | ALLOWED / DENIED | same proof for repeated reads |

If any E test fails, the control is invalid. Paste the output and stop.

### Parts L, S, B: what this emulator does with larger counts (observations, not asserted)

| Part | What runs | Documented limit it relates to |
|---|---|---|
| L | one single-document write, K = 5, 9, 10, 11, 12, 15, 20, 25, 30 distinct existing docs | 10 per request |
| S | one single-document write reading the **same** document K = 10, 11, 25, 30 times | 10 per request (tests whether repeats are counted) |
| B | batches of 2 to 4 writes, each reading 8 to 10 docs: private docs per op, plus shared docs | 20 per batch (tests whether the total across ops is counted) |

How to read the result (interpretation aids; the printed messages decide):

- E pass and **L30, S30 and the B cases are ALLOWED**: the emulator really evaluated every lookup (E2/E3) and
  enforces no limit at these sizes. Then the emulator cannot give any evidence about limits, and only a real
  project can (section 4 below).
- L10 ALLOWED and L11 DENIED: the emulator enforces 10 per single-document request. Compare with S11/S25: if the same-doc reads
  are allowed while distinct reads are denied, repeated reads of one document are not counted separately.
- B cases: a batch denied although each op stays within 10 means the batch total is counted. Compare "private" and "shared" cases.

A result describes **this emulator version only**.

**Result (run by the owner, 25 passing; MEASURED, emulator only).** E1 allowed, E2 and E3 denied, so the lookups are evaluated. Single write: 10 distinct
documents allowed, 11 and more denied. Same document read 10 to 30 times: allowed. Batches: 16 and 20 distinct documents allowed; 24, 27 and 32 denied; 24 and 32 executions on shared documents
allowed. Full table and caveats in `docs/rules_limits.md`, 7.2. Not tested: caching of `getAfter`, `exists` and `existsAfter`; `get` against `getAfter` on one path; 21 to 23 distinct documents in a batch; 11 lookups inside a batch.

---

## 3. Mutation tests (prove the tests really detect the weakening)

Mutation rule files are in `firebase/mutations/`, generated from `firestore.rules` by
`make_mutations.js` (exact text replacement; it only reads the real rules). The real `firestore.rules`
is never edited. Each command runs `bookings.test.js` twice in the same emulator, first against the mutated
rules and then against the **real** rules (the "restored" run), prints which tests changed outcome and prints the
real file's checksum before and after.

Lines removed from `slotClaimed()` in the booking create rule (exact text, in both mutations):

```
              && getAfter(/databases/$(database)/documents/slots/$(d.slot_ids[k])).data.booking_id
                  == bookingId
```

The line before them, `d.slot_ids[k] == d.room_id + '_' + string(d.start_time.toMillis() + k * slotMs())`,
and every other validation stay unchanged.

### Mutation A: the per-slot `getAfter` check removed for every slot

```
firebase emulators:exec --only firestore --project demo-deskbook "npm --prefix rules_test run mutation:A"
```

Prediction (reasoning, not a result): all eight **D1** tests become ALLOWED (their tests fail), and **D3a** also becomes
ALLOWED. I found no other validation that would still block D1: the remaining booking-level checks never look at slot
documents, and the slot-level checks (`validSlotCreate`) only judge slot documents that are actually written, so a
booking with seven of eight slots passes them. If D1 is still DENIED in the output, the emulator's message ends with
`@ L<n>`; the mutated file has two extra header lines, so open `firebase/mutations/mutation_A_no_slot_getafter.rules`
at that line number to see which check denied it. No other check is to be removed to force D1 through.

### Mutation B: the PDF's original `existsAfter` only

The same lines are replaced by the single line
`&& existsAfter(/databases/$(database)/documents/slots/$(d.slot_ids[k]))`.

```
firebase emulators:exec --only firestore --project demo-deskbook "npm --prefix rules_test run mutation:B"
```

Prediction (reasoning, not a result): **D3a** becomes ALLOWED (the phantom booking is accepted); D1 stays DENIED
because `existsAfter` is false for a missing slot. The runner prints whichever tests actually change.

**Result, mutation A (run by the owner; MEASURED, emulator only):** mutated rules 38 passing, 9 failing; real rules 47 passing, 0 failing. The nine tests that changed
were exactly D1 missing slot #1 to #8 and D3a, all of them **allowed** under the mutation. The prediction above matched; no other validation blocked D1.

**Result, mutation B (run by the owner; MEASURED, emulator only):** mutated rules 46 passing, 1 failing; real rules 47 passing, 0 failing. Only D3a changed (**allowed** under the PDF's
`existsAfter`); D1 stayed denied. The prediction above matched. In both runs the real `firestore.rules` checksum was `15c46e35f234` before and after.

Both runs end by running the real rules again: the "REAL rules" run must show 0 failing, and the
"watched tests" section must show D1 and D3a passing (denied) on the real rules.

---

## 4. Verification against a real Firebase project (you run it; Claude does not touch any project)

**Status: run once by the project owner on 2026-11-22; 13 of 13 steps matched** (result and caveats in `docs/rules_limits.md` section 9). The steps below were corrected afterwards for three things that went differently in that run (see "Notes from the 2026-11-22 run"). Claude did not run it.
Commands below are for **Windows Command Prompt (cmd.exe)**. Use the newest package: `prod_check.js` there contains the safeguards described next.

### What keeps the check away from your application's Firebase project

Verified by reading the files and the installed tools' source (not by running against a project):

| Question | Finding |
|---|---|
| Default project in the package? | None. There is no `.firebaserc`, `firebase.json` contains no project key, and the package contains no key file. |
| Where else can the Firebase CLI take a default project from? | From `.firebaserc` **and** from a per-folder "active project" stored in your user profile (`activeProjects` in the CLI's configstore; read in the CLI source). Neither is in this package, so check your machine (step 1). |
| Does the deploy command respect an explicit project? | Yes. In the CLI source an explicit `--project` is used before any active project. Every deploy command below names the project explicitly. |
| Which project does `prod_check.js` write to? | Only `FIREBASE_PROJECT_ID`. The Admin SDK gets that ID explicitly and the service-account key is loaded explicitly from the file; Application Default Credentials and a gcloud login are never used. |

Checks that run **before the first write** and abort (exit code 2 or an error with "Nothing was written"):

1. The project ID must contain `rules-check`, and `PROD_CHECK_CONFIRM` must equal it.
2. The key file's own `project_id` must equal `FIREBASE_PROJECT_ID` (a key from your real app's project is refused).
3. `FIRESTORE_EMULATOR_HOST` and `FIREBASE_AUTH_EMULATOR_HOST` must not be set.
4. After signing in, the ID token's audience must equal the project ID (a Web API key from another project is refused).
5. The project's Firestore must contain nothing except this script's fixtures and `pc-*` test data. Any other collection or document aborts the run.

The refusals 1 to 3 and the key-file checks were exercised offline with fake key files (all exit with code 2 before any network call). Checks 4 and 5 need a real project and have **not** been run.

### Dependencies, and running it once

`firebase/prod_check` is self-contained: its own `package.json`, its own `node_modules`, and nothing else in the repository imports it.

| Dependency | Version | Used for |
|---|---|---|
| `firebase` (client SDK, compat `app`, `auth`, `firestore`) | 11.10.0 | the four signed-in test users writing through the security rules |
| `firebase-admin` | 13.10.0 (Node 18 or newer per its npm `engines`) | seeding fixtures, minting custom sign-in tokens for the fixed UIDs, deleting the `pc-*` test documents |

Both are development-only (approved) and never part of the Flutter app.

### Steps

Replace `deskbook-rules-check-7k3q` everywhere with your own project ID: lowercase letters, digits and hyphens, **containing `rules-check`**, with a random suffix so it is unique. Never use your application's project ID.

**Step 1. Check that nothing points at your application's project** (nothing here changes anything)

```cmd
set "REPO=C:\Users\moha\Desktop\deskbook-phase2-spike-v2"
cd /d "%REPO%\firebase"
dir /s /b /a "%REPO%\.firebaserc"
type firebase.json
firebase use
set GOOGLE
set GCLOUD
set FIREBASE
set FIRESTORE
```

Set `REPO` to the folder where you unzipped the newest package. Expected: `dir` reports "File Not Found"; `firebase.json` has no `projects` or `projectId` entry; `firebase use` shows no active project (its exact wording was not verified); each `set` prints "Environment variable ... not defined" (or only variables you recognise and want). If `.firebaserc`, an active project, `GOOGLE_APPLICATION_CREDENTIALS`, `GOOGLE_CLOUD_PROJECT` or `GCLOUD_PROJECT` points at your real application, that is fine for this procedure only because every command below names the throwaway project explicitly, but tell me before continuing.

**Step 2. Create the throwaway project** (console: https://console.firebase.google.com, Add project, enter the ID, Google Analytics off; or CLI)

```cmd
firebase login
firebase projects:create deskbook-rules-check-7k3q --display-name "DeskBook rules check"
firebase projects:list
```

`projects:list` must show the new project; check its ID letter by letter. If the CLI refuses (for example terms of service not accepted), create it in the console instead.

**Step 3. Enable the Firestore API, then create the Firestore database** (console: Build, Firestore Database, Create database; production mode; any location; or CLI)

```cmd
firebase firestore:locations --project deskbook-rules-check-7k3q
firebase firestore:databases:create "(default)" --location <locationId from the list> --project deskbook-rules-check-7k3q
```

**Expect the first `databases:create` to fail on a brand-new project.** In the 2026-11-22 run it returned `HTTP Error: 403, Cloud Firestore API has not been used in project ... before or it is disabled. Enable it by visiting https://console.developers.google.com/apis/api/firestore.googleapis.com/overview?project=<id> then retry.` The API has to be enabled first (open the link from the error, or create the database in the console, which is the route I would expect to enable it, not verified), then the **same command is run again**. After the enabling the identical command succeeded (`Successfully created projects/<id>/databases/(default)`). The pasted output does not show what was done between the two attempts, so which enabling route worked is not recorded here. The message also warns that a new database starts with closed rules; step 7 deploys the real ones.

**Step 4. Enable Authentication** (console: Build, Authentication, Get started). The script signs in with custom tokens for the fixed UIDs `alice`, `bob`, `ownerA`, `ownerB`.

**Step 5. Register a Web app, then copy the Web API key.** In the 2026-11-22 run the Web API key **only appeared after a Web app was registered** in the project (console: Project settings, General, Your apps, add a Web app; then copy `apiKey` from the config it shows). Do this step even if the General page shows no key. Keep the value for step 8 in a text file outside the repository. Registering the Web app is only for this check's sign-in; it is not the app's configuration (the real app uses Android apps and `google-services.json`).
This is the owner's observation; I have not seen the console screens, and the exact menu labels are unverified.

**Step 6. Create the service-account key and store it outside the repository**

Console: Project settings, Service accounts, Firebase Admin SDK, Generate new private key. Then, in Command Prompt, move it out of Downloads into a folder in your user profile (not under Desktop, Documents, OneDrive or the repository):

```cmd
mkdir "%USERPROFILE%\firebase-keys"
dir "%USERPROFILE%\Downloads\*adminsdk*.json"
move "%USERPROFILE%\Downloads\<the file name shown above>" "%USERPROFILE%\firebase-keys\deskbook-rules-check-key.json"
icacls "%USERPROFILE%\firebase-keys" /inheritance:r /grant:r "%USERNAME%:(OI)(CI)F"
```

The `icacls` line limits the folder to your account (standard Windows command; not tested here). The repository `.gitignore` files exclude `*adminsdk*.json`, `service-account*.json` and `*.key.json`, but that is only a backup: the file must never be inside the repository folder.

**Step 7. Deploy only the real `firestore.rules`, naming the project explicitly**

```cmd
cd /d "%REPO%\firebase"
certutil -hashfile firestore.rules SHA256
findstr /n "maxSlots" firestore.rules
firebase deploy --only firestore:rules --project deskbook-rules-check-7k3q --dry-run
firebase deploy --only firestore:rules --project deskbook-rules-check-7k3q
```

The hash must start with `15c46e35f234` (older Windows versions print spaces between bytes) and `maxSlots() { return 8; }` must appear. Never deploy a file from `mutations\`, and never run `firebase deploy` without both `--only firestore:rules` and `--project`. I do not know how long a new ruleset takes to take effect; if step 1 of the check fails right after the deploy, wait a few minutes and run it once more before reporting.

**Step 8. Run the check**

```cmd
cd /d "%REPO%\firebase\prod_check"
npm install
set "FIREBASE_PROJECT_ID=deskbook-rules-check-7k3q"
set "FIREBASE_API_KEY=<the Web API key from step 5, pasted over this whole placeholder>"
set "GOOGLE_APPLICATION_CREDENTIALS=%USERPROFILE%\firebase-keys\deskbook-rules-check-key.json"
set "PROD_CHECK_CONFIRM=deskbook-rules-check-7k3q"
npm run check
echo %ERRORLEVEL%
```

Variables set with `set` exist only in this window; closing it discards them. **Replace the whole placeholder, including the `<` and `>`, with the real key before `npm run check`.** To check without printing the key's value, run `set FIREBASE_API_KEY` and confirm the value is no longer your placeholder text.

**What a pass looks like.** The output starts with `Target project: ...`, `Key file project: ...` (both must show your throwaway ID) and `Signed in as alice, bob, ownerA, ownerB; token audience matches the project.`, then 13 lines starting with `OK`, and ends with `13 of 13 steps matched the expected outcome`; `echo %ERRORLEVEL%` prints `0`. After P1 the line `slots now in database: 8` appears, after P2 and P3b `slots now in database: 0`, and at the end `pc-m7 status in database: confirmed ... slots: 8`.

| Step | Operation | Expected |
|---|---|---|
| P1 | Alice creates an 8-slot booking | ALLOWED |
| P2 | Alice cancels it, user path | ALLOWED |
| P3a / P3b | Alice creates an 8-slot booking; Owner A cancels it, owner path | ALLOWED / ALLOWED |
| P4 | 9-slot booking | DENIED |
| P5 | 8-slot booking missing slot 8 (D1) | DENIED |
| P6a / P6b | booking X created; Bob's phantom booking listing X's slots (D3a) | ALLOWED / DENIED |
| P8 / P8b | identical overlap by Bob / back-to-back 11:30-12:30 by Bob | DENIED / ALLOWED |
| P7a / P7b | 8-slot booking; cancellation leaving slot 8 behind (D4) | ALLOWED / DENIED |
| P9 | Owner B cancels Alice's booking in office A | DENIED |

A line starting `Refusing to run` (exit code 2) or an error ending `Nothing was written.` means a safeguard stopped the run; no data was written. Paste it.

**`production check aborted: Firebase: Error (auth/api-key-not-valid...)`** means the Web API key is wrong: a placeholder left in `FIREBASE_API_KEY`, a typo, or a key copied from another place. The script signs in before any step, so this stops the run before any booking step and before the first write. This is exactly what happened on the first attempt of the 2026-11-22 run: the variable still held the placeholder text. Set the real key and run `npm run check` again. (If the key were valid but from another project, the token-audience check in safeguard 4 stops the run instead.)

**If P1, P2 or P3b is DENIED.** That is the finding this spike exists to find: production rejected an 8-slot operation. Stop, paste the complete output including the message, and do not change the maximum or the rules. Claude will then propose a lower maximum or simpler rules for your approval.

**What a pass shows, and what it does not.** These specific operations were accepted by production Firestore, in that project, at that time, with those rules. It does not give the exact lookup count or the headroom, and it does not cover other request shapes.

### Notes from the 2026-11-22 run (what the pasted output showed)

| Observation | Where it shows |
|---|---|
| `firebase use` printed `No project is currently active.`; `set GOOGLE`, `set GCLOUD`, `set FIREBASE` and `set FIRESTORE` each printed "Environment variable ... not defined" | step 1 |
| `firebase projects:create` worked from the CLI (no console fallback needed on that account); `firebase firestore:locations` was not pasted, the location used was `europe-west1` | step 2 and 3 |
| First `databases:create` failed with 403 (Firestore API not enabled); the retry of the identical command succeeded | step 3 |
| The Web API key was only available after registering a Web app (owner's report; not visible in the output) | step 5 |
| The key file downloaded as `<project>-firebase-adminsdk-fbsvc-<hex>.json` in `Downloads`, was moved, and `icacls` reported `Successfully processed 1 files; Failed processing 0 files` | step 6 |
| `certutil` printed the hash `15c46e35f234...` with no spaces on Windows 10.0.26200; `findstr` showed `maxSlots() { return 8; }` on line 19; `--dry-run` compiled the rules; the real deploy printed "released rules firestore.rules to cloud.firestore" | step 7 |
| `npm install` added 217 packages and printed deprecation warnings, "12 vulnerabilities (8 moderate, 4 high)" and a notice that two packages (`@firebase/util`, `protobufjs`) have install scripts not covered by `allowScripts`. Not investigated, and `npm audit fix` was not run; this is dev-only tooling that is deleted afterwards (step 9c) | step 8 |
| First `npm run check` aborted with `auth/api-key-not-valid` (placeholder left in `FIREBASE_API_KEY`); no step ran. Second run: 13 of 13 | step 8 |
| The pasted output was redacted by the owner (API key, e-mail, other project names) | whole output |

A possible hardening that I did **not** make (not asked for, and `prod_check.js` is unchanged): reject an obviously wrong API key (empty, contains `<` or the word `PASTE`) before signing in.

### Step 9. Clean up (in this order)

**9a. Revoke the key in Google Cloud IAM first.** Read the key ID and account without printing the private key:

```cmd
findstr "private_key_id client_email" "%USERPROFILE%\firebase-keys\deskbook-rules-check-key.json"
```

Console: https://console.cloud.google.com, select the throwaway project, IAM & Admin, Service accounts, open the `firebase-adminsdk-...` account, Keys tab: **Disable** the key whose ID equals `private_key_id`, then **Delete** it, and confirm that the list no longer shows it. If you have the gcloud CLI installed and signed in (optional, not required), the same with commands whose syntax comes from `gcloud ... --help`:

```cmd
gcloud iam service-accounts keys disable <private_key_id> --iam-account=<client_email> --project deskbook-rules-check-7k3q
gcloud iam service-accounts keys delete <private_key_id> --iam-account=<client_email> --project deskbook-rules-check-7k3q
```

**9b. Delete the local key file** (`del` does not use the Recycle Bin) and any stray copy:

```cmd
del "%USERPROFILE%\firebase-keys\deskbook-rules-check-key.json"
rmdir "%USERPROFILE%\firebase-keys"
dir /s /b "%USERPROFILE%\Downloads\*adminsdk*.json"
```

The last command should find nothing. Close the Command Prompt window used for step 8 so the variables are gone.

**9c. Delete the prod_check folder** (the docs keep the procedure):

```cmd
rmdir /s /q "%REPO%\firebase\prod_check"
```

**9d. Delete the throwaway project**: Firebase console, Project settings, General, Delete project (or Google Cloud console, IAM & Admin, Manage resources). With gcloud: `gcloud projects delete deskbook-rules-check-7k3q`. Check the project ID letter by letter before confirming. Whether a deleted project can be restored for a while is not something I verified.

### Step 10. Confirm the key was never committed

First check whether the repository is a Git repository:

```cmd
cd /d "%REPO%"
git rev-parse --is-inside-work-tree
```

If it prints `true`, run all of these; each should print nothing (or, for the first, only paths you recognise):

```cmd
git ls-files | findstr /i "adminsdk service-account .key.json credentials"
git status --short --ignored
git log --all --oneline -- "*adminsdk*.json" "*service-account*.json" "*.key.json"
git log --all --oneline -S"BEGIN PRIVATE KEY"
git log --all --oneline -S"private_key_id"
git stash list
```

The two `-S` commands search the content of every commit on every branch. Also search the working folder (this can take a while because of `node_modules`):

```cmd
findstr /s /m /i /c:"BEGIN PRIVATE KEY" "%REPO%\*"
```

Hits inside `node_modules` folders can be test files of libraries (some packages contain sample keys); investigate only hits outside `node_modules`.

If any of these finds the key in history, treat it as compromised: it is already disabled and deleted after step 9a, which is what makes it harmless; then tell me and we decide whether to clean the history. If you also pushed to a remote, check the remote's secret-scanning alerts.

If it is **not** a Git repository yet (an error such as `not a git repository`): nothing can be in history. Run these later, before the first commit: `git init`, then `git add -n .` (dry run: lists what would be added; no key or `.env` file may appear), and after the first commits repeat the `git log` commands above.

### Console steps: confirmed by the run, and still unverified

**Confirmed by the 2026-11-22 output (CLI and files, not console screens):** `firebase projects:create` works without a console step on that account; `firebase firestore:databases:create` needs the Firestore API enabled first; `firebase use`, `certutil`, `icacls`, `findstr`, `deploy --dry-run` and `deploy --only firestore:rules --project` behaved as described, with the wording shown in the notes above; the service-account key could be created on that account and the safeguards 1, 2, 3 and 4 let the run through. (Safeguard 5, the "nothing else in the database" check, passed on the empty project; it has not been shown to refuse a non-empty one.)

**Still unverified (I cannot open the consoles, and the pasted output does not show them):** the exact menu names and button labels in steps 2 to 6 and 9; whether enabling Authentication is strictly required for custom-token sign-in (the sign-in worked, but the output does not show whether step 4 was needed); how the Firestore API was enabled between the two `databases:create` attempts; the Web app registration screens; the IAM Keys tab with Disable and Delete; whether the `pc-*` cleanup emptied the collections (it prints nothing); project deletion and its recovery period. The command syntax of `gcloud ... keys disable/delete` and `projects delete` was read from `--help` output and not run.

Original statement, kept for the record: all of the above were written from general knowledge of the consoles and the CLI's own help before the run.
