# CONTEXT: SplitYaar

Read this first. Update it at the end of every chat or session, in the same commit as
your work, so any surface can pick up from here.

## Snapshot (keep current, overwrite in place)
- **Name:** SplitYaar (store title: SplitYaar: Group Bills by UPI) · **Package id:** com.pranitpatil.splityaar
- **One line:** free bill splitter and group expense tracker for India; settle by any UPI app, payee confirms
- **Stage:** 8 Build done; store docs, icon and feature graphic ready for review; waiting on Firebase setup (see TRACKER.md)
- **Stack:** Flutter + Riverpod · Firebase Firestore/Auth (Spark) · web, push and admin on Vercel Hobby · splityaar.pranitpatil.com
- **Repo:** github.com/programmerpranit/splityaar (private) · default branch `main`
- **Store status:** Play: none · App Store: none
- **Version:** 1.0.0+1

## Decisions (append, newest first; never rewrite history)
| Date | Decision | Why | Decided by |
|---|---|---|---|
| 2026-12-12 | Fonts ship inside the app (google_fonts removed); Google Fonts taken out of the privacy policy | Privacy and offline first launch | Pranit ("Yes, bundle the fonts") |
| 2026-12-12 | Icon: yellow stamp ring with a rupee sign on ink green; feature graphic on paper with the stamp | Matches the "rupee note print" design | Claude picked, open for Pranit's review (A2) |
| 2026-12-12 | Privacy policy and delete-account page on the website; privacy link in the app's Profile | Both stores need them | Claude |
| 2026-12-12 | PRD and design canvas renamed to SplitYaar and exported into docs/ | One name everywhere | Claude |
| 2026-12-12 | All work commits straight to main: no PRs, no force-push | "Commit to main" | Pranit |
| 2026-12-12 | Tracker and context files go straight to main, no PR | Pranit's ask | Pranit |
| 2026-12 | Name SplitYaar (after chukta, then Yaartab) | Search and store fit | Pranit |
| 2026-12 | Firebase Spark + Vercel, no Cloud Functions; push via Vercel function | Free tiers | Pranit |
| 2026-12 | No pay button; UPI QR or copy ID, payee confirms | NPCI rules since 2024 | Pranit |

## Open questions (waiting on Pranit)
- [ ] Create the Firebase project and paste FIREBASE_SERVICE_ACCOUNT and ADMIN_UIDS in Vercel?
- [ ] Add the splityaar.pranitpatil.com CNAME at Namecheap?
- [ ] Make the repo public, as the README says open source? (Store listing says open source too; remove those lines if it stays private.)
- [ ] Which support email goes on the stores, privacy policy and delete-account page? (T3)
- [ ] Do the icon and feature graphic work for you? (A2)

## Links
| What | Where | Copy in repo |
|---|---|---|
| PRD | https://claude.ai/artifact/8hCbB3CWzxjQRXWnyifqAr | docs/prd/PRD.md |
| Design canvas | https://claude.ai/artifact/FmsXezxvrLuMhcuwKdFLNv | docs/design/ (canvas files, tokens; PNG screens todo, D2) |
| Name & SEO plan | https://claude.ai/artifact/Le8EKFw5mMmXetiwCgLcHk | docs/research/naming.md |
| App ideas (where the splitter came from) | https://claude.ai/artifact/CTW7bhSaQuRQuyZoycdvPC | docs/research/idea.md |
| Store docs | | docs/store/ |
| Privacy policy / account deletion (live once W2 CNAME exists) | https://splityaar.pranitpatil.com/privacy, /delete-account | web/public/ |
| App-building workflow | https://claude.ai/artifact/77nVLoNdUxq8yLAcNHbw15 | docs/WORKFLOW.md |
| Website (Vercel) | https://splityaar-jade.vercel.app | web/ |
| Firebase / Play Console / App Store Connect | (Pranit only) | |

## Session log (append, newest first, 3 to 6 lines each)
### 2026-12-12 · Claude Code on the Mac (status check)
- Did: status check only. Repo clean and up to date with origin/main.
- Found: Flutter 3.44.2 is installed on the Mac; app/lib/firebase_options.dart is still the placeholder that throws, so B2 is not done yet.
- Changed: no TRACKER rows.
- Next: Mac can run Q3 (`flutter analyze && flutter test`) and D2 now; Q1 waits on B2.
### 2026-12-12 ~14:55 IST · splityaar channel (app-builder thread)
- Did: bundled Schibsted Grotesk, Mukta and IBM Plex Mono in app/assets/fonts with OFL.txt, removed google_fonts, Mukta now the fallback for Devanagari on English screens, stamp text uses IBM Plex Mono. Removed Google Fonts from the privacy policy; added web/scripts/build-privacy.py to rebuild /privacy from the markdown.
- Left open: not compiled here; pubspec.lock still lists google_fonts until `flutter pub get` on the Mac (Q3).
### 2026-12-12 ~14:10 IST · splityaar channel (app-builder thread)
- Did: renamed PRD and design canvas to SplitYaar and exported both, plus idea, audience, naming and stack notes, into docs/. Wrote docs/store/ (listing EN/HI/MR + App Store, privacy policy, data safety, release checklist). Added /privacy and /delete-account pages and a favicon to the website, and a privacy link in Profile. Made the icon (written into Android and iOS icon sets) and the Play feature graphic.
- Changed: TRACKER P1, D1 done; T1, A2 review; new rows D2, T3, B6, B7, Q3, N3.
- Left open: Firebase (B2, B3), CNAME (W2), repo public (W3), support email (T3). The Profile change was not compiled (no Flutter in the cloud), see Q3.
- Next: Pranit's gates; Mac runs Q1/Q3; cloud can do B6 (bundle fonts) now.
### 2026-12-12 13:20 IST · marathi-calendar channel (workflow thread)
- Did: added TRACKER.md, CONTEXT.md, CLAUDE.md and docs/WORKFLOW.md from the repo and the splityaar channel.
- Left open: Firebase setup, Vercel secrets, CNAME, repo visibility; PRD and design still carry old names.
- Next: Pranit does the Firebase steps; then run on a phone from the Mac.
