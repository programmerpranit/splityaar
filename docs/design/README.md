# Design: SplitYaar

- **Live canvas:** https://claude.ai/artifact/FmsXezxvrLuMhcuwKdFLNv ("SplitYaar UI design", renamed from Yaartab on 2026-12-12)
- **Copy in the repo:** [canvas/](canvas/) holds every artboard's source (`*.dc.html`) and the layout index (`canvas.json`), exported 2026-12-12. Edit the live canvas, then export again over these files.
- **Tokens:** [tokens.md](tokens.md), the same values the app uses in `app/lib/core/theme.dart`.
- **Screens as PNG:** not exported yet. The cloud session has no browser to render the artboards; take them from the canvas (Share > Export) or from the Mac. Tracked as D2 in TRACKER.md.

## The 19 screens

| # | Artboard | File |
|---|---|---|
| 1 | Welcome and UPI ID | canvas/Main.dc.html |
| 2 | No groups yet (empty state) | canvas/GroupsEmpty.dc.html |
| 3 | Groups | canvas/Groups.dc.html |
| 4 | Group balances | canvas/Group.dc.html |
| 5 | Add expense | canvas/AddExpense.dc.html |
| 6 | Settle up over UPI | canvas/SettleUp.dc.html |
| 7 | Payee confirms | canvas/Confirm.dc.html |
| 8 | Activity | canvas/Activity.dc.html |
| 9 | You and open source | canvas/Profile.dc.html |
| 10 | Join from the invite link, no app (invite state) | canvas/Join.dc.html |
| 11 | Expense detail, edit, delete, bill photo | canvas/Expense.dc.html |
| 12 | Group settings | canvas/Settings.dc.html |
| 13 | Simplify debts | canvas/Simplify.dc.html |
| 14 | Export to CSV | canvas/Export.dc.html |
| 15 | Trip abroad, other currency | canvas/Currency.dc.html |
| 16 | Error: wrong UPI ID | canvas/UpiEdit.dc.html |
| 17 | Error: payee has no UPI ID | canvas/NoUpi.dc.html |
| 18 | Error: no internet (offline state) | canvas/Offline.dc.html |
| 19 | Payee never confirms | canvas/Unconfirmed.dc.html |

Bill photos (screen 11) wait for Firebase Storage, which needs the paid Blaze plan.
The exchange rates on screen 15 are placeholders.
