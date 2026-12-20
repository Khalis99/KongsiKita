# KongsiKita prototype

Flutter prototype of KongsiKita: split shared costs with housemates, trip friends and club members, see live balances, settle with the fewest transfers, and pay or remind through DuitNow and WhatsApp. KongsiKita only records and calculates; money moves directly between users' own bank accounts.

Group 10 · INFO 4303 Technopreneurship · IIUM

## Run it

```bash
flutter pub get
flutter run -d chrome        # quickest for a demo
flutter run                  # Android phone or emulator
```

Windows desktop builds need Developer Mode turned on (Settings → For developers), because Flutter plugins use symlinks.

On first launch the app loads three demo groups, one for each customer segment. To start over, use **Profile → Reset demo data**.

## What the prototype covers

| Feature | Where |
|---|---|
| Groups for house, trip and club | Home → New group |
| Expenses split equally, by exact amount, or by shares | Group → Add expense |
| Live balances per person | Group → Balances |
| Debt simplifier (fewest transfers) | Group → Settle up |
| DuitNow pay screen with QR, copy buttons, mark as paid | Settle up → Pay |
| Ready-made WhatsApp reminders, one person or the whole group | Settle up → Remind, Balances → Remind all |
| Premium fake-door test: receipt scanning, recurring bills, reports, plans | Gold PREMIUM tiles; taps are counted in Profile → Pilot stats |

Data is saved on the device with `shared_preferences`.

## Not in the prototype (planned for version 1)

- Firebase login, cloud sync between phones, push notifications
- Shared link so friends can see their balance and pay without installing the app
- Real DuitNow QR. The prototype's QR only encodes the DuitNow ID; version 1 shows the user's own saved DuitNow QR.
- Receipt scanning (Google ML Kit), recurring bills and report export, which are premium

## Code map

```
lib/
  models.dart            Member, Expense, Settlement, Group (money is stored in sen)
  state.dart             AppState: data, saving, demo data, premium tap counters
  theme.dart             Brand colours and shared widgets
  logic/split.dart       Equal and share splits, net balances, debt simplifier
  logic/money.dart       RM formatting and parsing
  logic/reminder.dart    WhatsApp reminder text and wa.me links
  screens/               Home, group, add expense, pay, premium, profile
test/                    Split-logic unit tests and widget tests at phone size
```

```bash
flutter test
```
