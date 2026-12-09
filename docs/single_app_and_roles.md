# One app, two sides (replaces the user and owner flavors)

Status: written 2026-11-30, **not yet verified on a device** (see the device test list at the end).

## What changed
- One Android app, package `com.example.deskbook`, one launcher icon, one entry point `lib/main.dart`.
  The `user` and `owner` flavors, `main_user.dart`, `main_owner.dart` and `FlavorConfig` are gone.
- After sign-in the auth gate opens the owner side for an account whose `users/{uid}.role` is `owner`, and the
  user side for every other account.
- One role per account, picked at sign-up ("Book rooms" = `user`, "Manage rooms" = `owner`). There is no "both".
- Firebase: the single app uses the Firebase Android app that was registered for package `com.example.deskbook`
  (the former user app). The Android app `com.example.deskbook.owner` is no longer used.

## Roles
- The role is the string field `role` on `users/{uid}` ("user" or "owner"). It already existed.
- **Default for old accounts:** a missing, unknown or wrongly typed `role` is read as `user` (least privilege).
- The role cannot be changed from the app (rules: only `name` and `email` may change).
- Rules v3 (deployed, hash prefix `4ba0c64b945f`) only accept `role == 'user'` at sign-up, so an owner **sign-up is refused by
  the server** until the rules are changed. That change is a separate proposal and needs approval.

## Security: what the role does and does not protect
- Showing the owner screens only to `owner` accounts is a **screen choice**, not a security boundary.
- The real protection is in the rules and does not depend on the role field: a room can only be written, and bookings
  of an office can only be cancelled by an owner, when `offices.owner_id == uid`. Offices are created in the console only.
  A `user` account, or an `owner` account without an office, cannot write rooms or cancel other people's bookings.
- Adding a role check to those rules would need one more `get()` per request and the owner cancel is already at 9 of 10
  lookups, so it is not proposed.

## Local database and favourites
- The sqflite database is at version 5. The rooms cache is still per device. Favourites are now per account: the `favourites`
  table has `user_id`, `room_id`, `note` with the primary key `(user_id, room_id)`, and every read, write and delete is
  limited to the signed-in user's id. Before version 5 the table had no user id, so every account on the same device saw the
  same favourites and notes.
- Upgrade from version 4: the table is rebuilt and the old rows are copied with the empty user id. No account has an empty id,
  so nobody sees them, and nothing is deleted. Favourites still live only on the device, not on the server.

## Android files
- Changed: `android/app/build.gradle.kts` (the `flavorDimensions` and `productFlavors` block is removed by `android/remove_flavors.js`).
- New: `android/app/src/main/res/values/strings.xml` (`app_name` = DeskBook; the manifest label already uses `@string/app_name`).
- Deleted: `android/app/src/user/` and `android/app/src/owner/` (only held the two flavor `strings.xml` files).
- No `google-services.json` is used in the project (Firebase is initialised from the generated, gitignored
  `lib/firebase_options_app.dart`). No SHA-1 key is needed for Email/Password sign-in.

## Device verification (reported by the project owner, 2026-12-02; Android emulator, rules v3 deployed)
Step 24 (single app with roles) was installed and all 7 device checks passed:
1. Sign-up as a user: opens the user side.
2. Owner login (existing owner account): opens the owner side.
3. User login (existing user account): opens the user side.
4. Account with no `role` field: opens the user side (default `user`).
5. A user account has no "Manage rooms" entry; owner screens are not reachable.
6. Owner sign-up showed "Not allowed" under rules v3 (expected at that time: v3 only allowed role `user` at sign-up; rules v4, deployed 2026-12-02, allow `owner`).
7. Picture regression: pictures, gallery and limits behave as before.

Not part of this verification (still pending, not yet run): offline room covers on the device (sqflite cache with
pictures) and the 8-slot booking and cancel on production with a large gallery. The pasted analyze and test output of the
final step 25 run is not recorded here.

## Step 26: owners add and edit their own offices (reported by the project owner, 2026-12-03; Android emulator, rules v4 deployed)

Step 26 (office screens in the owner side) was installed and all 9 device checks passed:
1. New owner sign-up opens the owner side.
2. Office form validation (empty name, opening not before closing) refuses bad input; defaults save.
3. A new office appears in the list and can be edited (name, address, opening and closing time).
4. An office made by hand in the console keeps `owner_id` and `time_zone` after an edit.
5. Adding a room in the new office works.
6. A user books 8 slots in the new office's room and cancels.
7. The old console-made owner account still works and sees its offices.
8. Saving an office in airplane mode shows an error.
9. Picture regression: pictures, gallery and limits behave as before.

Still pending (not run): offline room covers on the device and the 8-slot production booking and cancel on a room with
5 large pictures. The analyze and test output of step 26 is not recorded here.

## Step 27 part A: log-out confirmation, room details, booking details (reported by the project owner, 2026-12-03; Android emulator, rules v4 deployed)

All 9 device checks passed:
1. Log-out confirmation on both sides (Cancel stays signed in, Log out goes to sign-in).
2. Room details: gallery, name, type, capacity, amenities, office name, address and hours, picture viewer.
3. "No amenities listed", with a console-made office and an app-made one.
4. Details, Book this room, "Booking confirmed", the booking appears in Bookings.
5. Booking details show all fields; date and time match the list.
6. Cancel from the details (Keep it changes nothing, confirm closes the screen, the list shows Cancelled).
7. A cancelled or finished booking has no Cancel button and shows the right status.
8. Airplane mode: the office shows an error with Retry, the room fields still show.
9. Owner Bookings tab lists room names and owner cancel works.

`flutter test` (reported): 59 passed, 1 failed: `room_details_page_test.dart`, "details: when the office cannot be loaded, Retry loads it".
Cause: the test, not the screen. In the small test window the Retry button is below the visible part of the list, so the tap
missed it (the screen itself worked on the device, check 8). The test now scrolls to the button first. After the test fix the project owner reported `flutter analyze`: "No issues found!" and `flutter test`: 60 passed, all tests passed (reported 2026-12-03; the earlier 59 passed / 1 failed is fixed and re-run).

Not changed by part A: `firestore.rules`, the gallery, the picture limits, the room data format, the local database.
Still pending (not run): offline room covers on the device and the 8-slot production booking and cancel on a room with
5 large pictures.
