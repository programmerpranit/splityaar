# CONTEXT: SplitYaar

Read this first. Update it at the end of every chat or session, in the same commit as
your work, so any surface can pick up from here.

## Snapshot (keep current, overwrite in place)
- **Name:** SplitYaar (store title: SplitYaar: Group Bills by UPI) · **Package id:** com.pranitpatil.splityaar
- **One line:** free bill splitter and group expense tracker for India; settle by any UPI app, payee confirms
- **Stage:** 8 Build done, waiting on Firebase setup (see TRACKER.md)
- **Stack:** Flutter + Riverpod · Firebase Firestore/Auth (Spark) · web, push and admin on Vercel Hobby · splityaar.pranitpatil.com
- **Repo:** github.com/programmerpranit/splityaar (private) · default branch `main`
- **Store status:** Play: none · App Store: none
- **Version:** 1.0.0+1

## Decisions (append, newest first; never rewrite history)
| Date | Decision | Why | Decided by |
|---|---|---|---|
| 2026-12-12 | All work commits straight to main: no PRs, no force-push | "Commit to main" | Pranit |
| 2026-12-12 | Tracker and context files go straight to main, no PR | Pranit's ask | Pranit |
| 2026-12 | Name SplitYaar (after chukta, then Yaartab) | Search and store fit | Pranit |
| 2026-12 | Firebase Spark + Vercel, no Cloud Functions; push via Vercel function | Free tiers | Pranit |
| 2026-12 | No pay button; UPI QR or copy ID, payee confirms | NPCI rules since 2024 | Pranit |

## Open questions (waiting on Pranit)
- [ ] Create the Firebase project and paste FIREBASE_SERVICE_ACCOUNT and ADMIN_UIDS in Vercel?
- [ ] Add the splityaar.pranitpatil.com CNAME at Namecheap?
- [ ] Make the repo public, as the README says open source?

## Links
| What | Where | Copy in repo |
|---|---|---|
| PRD (old name) | https://claude.ai/artifact/8hCbB3CWzxjQRXWnyifqAr | todo: docs/prd/PRD.md |
| Design canvas (says Yaartab) | https://claude.ai/artifact/FmsXezxvrLuMhcuwKdFLNv | todo: docs/design/ |
| Name & SEO plan | https://claude.ai/artifact/Le8EKFw5mMmXetiwCgLcHk | todo: docs/research/naming.md |
| App-building workflow | https://claude.ai/artifact/77nVLoNdUxq8yLAcNHbw15 | docs/WORKFLOW.md |
| Website (Vercel) | https://splityaar-jade.vercel.app | web/ |
| Firebase / Play Console / App Store Connect | (Pranit only) | |

## Session log (append, newest first, 3 to 6 lines each)
### 2026-12-12 13:20 IST · marathi-calendar channel (workflow thread)
- Did: added TRACKER.md, CONTEXT.md, CLAUDE.md and docs/WORKFLOW.md from the repo and the splityaar channel.
- Left open: Firebase setup, Vercel secrets, CNAME, repo visibility; PRD and design still carry old names.
- Next: Pranit does the Firebase steps; then run on a phone from the Mac.
