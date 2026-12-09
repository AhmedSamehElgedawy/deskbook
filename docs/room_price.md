# Room price (step 28)

An owner can set an optional price per hour on a room. A room is a paid service, so 0 is not a price. The payment screen after "Continue to payment" is a demo: no money is taken.

| Question | Answer |
|---|---|
| Field | `price_per_hour` on the `rooms` document (Firestore), `Room.pricePerHour` (app) |
| Type and range | whole number (int), 1 to 100000 |
| Currency | EGP, a constant in `RoomPrice.currency`; it is not stored |
| 0 | not allowed (refused by the form and by the rules from v7). An old room that still has 0 is read as "no price" |
| Missing | no price set; nothing is shown. Rooms created before this step behave exactly as before |
| Rules | v5 added the field; v7 requires 1 or more (`firebase/firestore.rules`, deploy with `firebase deploy --only firestore:rules`) |
| Local database | version 4: `rooms_cache.price_per_hour INTEGER`, nullable. Upgrade is `ALTER TABLE ... ADD COLUMN`, so the cached rooms and favourites stay |
| Where the owner sets it | room form: "Price per hour (EGP, optional)"; empty clears it; the owner room list shows it in the subtitle |
| Where the user sees it | room card, room details, booking screen, booking details |
| Total | price x slots / 2 (a slot is 30 minutes): "Total" on the booking screen and the payment screen, "Estimated total (current price)" in the booking details |
| Payment | Priced room: Book screen -> demo payment screen (card form, nothing stored) -> booking is made -> completion screen with a receipt. Room without a price: Book -> completion screen |

## Estimated total

The total is only an estimate from the room's CURRENT price. It is not stored on the booking (the rules and the
booking data are unchanged), so if an owner changes the price later, an old booking shows its total at the new price.
Odd price and odd number of slots give half units (15 EGP for 30 minutes is "7.5 EGP"); the calculation uses whole
half-units, so there is no rounding.

## Saving

A room is saved by replacing the whole document, so removing the price (empty field) removes the field in Firestore.
The rules must be v5 or later before an app that writes a price is used; under v4 saving a room with a price is denied.
