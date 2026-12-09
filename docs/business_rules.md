# Business rules

Updated after Phase B to match the final project decisions. "Rules" means `firebase/firestore.rules`; "domain" means the Dart domain layer
(written in Phase C). Where a rule is enforced in both places, the rules are the security boundary and the
Flutter check only gives a faster, friendlier message.

## Bookings and slots

| Rule | Enforced in |
|---|---|
| Time is stored in UTC. `SLOT_MINUTES = 30`; start and end are on :00/:30 with seconds, milliseconds and sub-millisecond parts zero. | rules + domain |
| Duration is a whole number of slots, minimum 1, maximum 8 (4 hours). | rules + domain |
| `start_time` is in the future (`request.time` in the rules); `end_time > start_time`. | rules + domain |
| A booking covers whole slots; each slot is a document with ID `{roomId}_{slotStartUtcMillis}`. Slots are create-only. | rules |
| No overlap: a slot ID that already exists makes the whole batch fail. Back-to-back bookings share no slot and are allowed. | rules (database) |
| The room exists, is active, and its `office_id` equals the booking's `office_id`. | rules + domain |
| `user_id` is the caller, `status` is `confirmed`, `cancelled_at` is `null` on create. | rules |
| Opening and closing hours: the office's opening/closing times are read as device-local `HH:mm`; the office `time_zone` field is ignored. | **domain only**; rules cannot check opening hours |
| Time handling: store UTC, show device-local time. No `timezone` package. | domain + presentation |

## Cancellation (Option C, approved)

- The booking's user may cancel only while `start_time` is in the future.
- The owner of the booking's office (`offices.owner_id == uid`) may cancel until `end_time` has passed, so in-progress bookings can be cancelled.
- Cancelling sets `status = cancelled` and `cancelled_at` (must be a valid timestamp; equality with the server time is not required) and deletes **all** of the booking's slot documents in the same batch. Nothing else may change.
- The record is kept. A cancelled booking cannot be changed again.

## Rooms, offices, users

- Offices are created and edited by their owner in the app (rules v4, deployed 2026-12-02): name, address, opening and closing time; the creator becomes `owner_id`, which can never change. Only the owner can delete his office (rules v7, see below). Offices made earlier by hand in the Firebase console keep working. Owner authorization is per office; the `owner` role alone grants nothing. Changing the opening or closing time does not touch existing bookings or slots (they are stored in UTC); the new hours apply only to new bookings and to the availability grid.
- An owner creates or edits a room only in an office they own. A room's `office_id` never changes. A room can be switched off (`is_active = false`) or deleted by the owner of its office (rules v7).
- Deleting (rules v7, edit screen, red button, always behind a confirmation box): a room is deleted alone; an office is deleted together with all its rooms (rooms first, at most 10 documents per write because the room delete rule makes one `get(office)` lookup and a write may make 20; the office last, so a failed delete can be run again). The app refuses while a confirmed booking of that room/office has not ended (the rules cannot check this). Bookings and slots are never deleted: past and cancelled bookings stay readable by the user who made them, and a user's list shows a deleted room as just "Room". The office owner no longer sees bookings of a deleted office.
- Room `type` values used by the rules: `desk` or `meeting_room` (fixed by the frozen rules).
- Users create their own profile with `role = user` or `role = owner` (rules v4; the role is only a choice of screens, the security boundary is `offices.owner_id`). Nobody can change a role from the app. An owner signs up as an owner and adds his own offices; no console step is needed.

## Reads

- Signed-in users read offices, rooms and slots (slots are needed to show busy times).
- A booking can be read by its user or by the owner of its office. Queries must filter by `user_id` or `office_id`.
- A user can read only their own `users` document.

## Booker details (decided: Option 0)

- Owners see the booker as a short user ID, with a fallback label when it is missing. The formatting lives in one small formatter so a name can be added later.
- Option D (a `bookers` subcollection with the name) is shelved in `docs/shelved_option_d_booker_names.md`; it is not applied and `firestore.rules` stays frozen.

## Known trade-off

- Slot documents contain `user_id` and are readable by all signed-in users. This is the trade-off for availability.
