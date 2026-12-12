# Rules for Claude in this repo

1. Start every session by reading `CONTEXT.md` and `TRACKER.md`.
2. Before you finish (or before handing back to Pranit), update both: status, blocker and next action on every TRACKER row you touched (add rows for new work); refresh the CONTEXT Snapshot, append Decisions and a Session log entry.
3. Commit everything you produce, however small: docs, design exports, assets, notes. Nothing lives only in a chat.
4. Commit and push straight to `main` (Pranit's rule, 2026-12-12). No pull requests unless he asks for one; never force-push or rewrite history. Pull before you start and again before you push.
5. If the app name or a key decision changes, update every doc that mentions it in the same commit.
6. Golden tests and device runs belong to the Mac. In a cloud session, mark those rows `blocked` with "needs Mac".
7. Never commit secrets (keystores, service-account JSON, API keys, `.env`); write only their names.
8. Steps that are Pranit's (accounts, payments, terms, signing, store submission, DNS, repo visibility) go in TRACKER.md with owner `pranit`; do not attempt them.
9. The full workflow is in `docs/WORKFLOW.md`.
