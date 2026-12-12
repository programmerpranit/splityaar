# App-building workflow

How Pranit's apps move from idea to store. Every stage writes its output into the app's repo, and every surface keeps `TRACKER.md` and `CONTEXT.md` current, so work can be picked up from a channel, a Claude Code cloud session, Claude Code on the Mac or Claude in Chrome.

**Owners:** `cloud` = Claude channel thread or Claude Code cloud session · `mac` = Claude Code on the MacBook · `chrome` = Claude in Chrome with Pranit present · `pranit` = Pranit himself.
**GATE** = Claude stops and waits for Pranit's yes.

## Stage map
| # | Stage | Main owner | Output in repo | Gate |
|---|---|---|---|---|
| 0 | Kickoff | cloud | repo from template, CONTEXT.md, TRACKER.md | Repo creation needs a channel that can reach GitHub |
| 1 | Idea research | cloud | docs/research/idea.md | Pranit picks the idea (skip if he named one, or said "don't ask") |
| 2 | Audience research and validation | cloud, then pranit | docs/research/audience.md, validation.md | Validate first or build now |
| 3 | Name, budget, hosting, stack | cloud | docs/research/naming.md, docs/decisions/0001-stack.md | Name and stack, any paid tier |
| 4 | PRD | cloud | docs/prd/PRD.md | None (review optional) |
| 5 | Design | cloud | docs/design/canvas.html, screens/, tokens.md | Design approval |
| 6 | Assets | cloud, mac | assets/icon, screenshots, feature-graphic | None |
| 7 | Store docs | cloud | docs/store/listing.md, privacy-policy.md, data-safety.md | Pranit adds contact email |
| 8 | Build | cloud | app/, tests, README | Pranit's look at the build |
| 9 | Device QA and builds | mac | goldens, signed AAB/IPA | None |
| 10 | Domain and web | cloud, pranit, chrome | web/, Vercel project, DNS | DNS, backend project, env vars |
| 11 | Publish | pranit, chrome, mac | release-checklist.md ticked | Every upload and submission |
| 12 | Post-launch | cloud | CONTEXT.md, new TRACKER rows | Releases |

## 0. Kickoff
- **Inputs:** Pranit's ask, in his words.
- **Do:** create a private repo `programmerpranit/<slug>` from the template (or copy `repo-template/`), fill the CONTEXT.md snapshot, seed TRACKER.md rows. Package id `com.pranitpatil.<slug>`, web at `<slug>.pranitpatil.com`.
- **Owner:** cloud. A channel's coordinator cannot attach repos, so the build thread (which can) or a Claude Code cloud session does it. If GitHub is out of reach, work in `/mnt/project-files/<slug>/` and push later.
- **Gate:** none for a private repo. Public repos are Pranit's switch.

## 1. Idea research
- **Inputs:** market (India or US), category, budget limits.
- **Do:** 5 to 10 ideas from 1 to 3 star reviews, store autocomplete, competitor installs and prices, regional-language gaps. Rank, then pick one with the reason.
- **Output:** docs/research/idea.md (and the Claude Doc link). Every number carries its source and date. Say clearly when search volume was not measured (no ASO tool so far).
- **Owner:** cloud. **Gate:** Pranit picks, unless he named the idea or said to go without asking.

## 2. Audience research and validation
- **Do:** personas, where they are, what they use now, what makes them switch. Optional validation kit: interview guide, scorecard, go bar, phone test.
- **Output:** docs/research/audience.md, validation.md.
- **Owner:** cloud writes, pranit runs interviews. **Gate:** "validate first or build now" (SplitYaar: he chose validate, then built).

## 3. Name, budget, hosting and stack
- **Do:** 20 to 50 names checked on Play, App Store, Google and a trademark source (say which; QuickCompany is not the official IP India search). Store title with keywords. Stack with free-tier limits and the cost at 1k and 10k users.
- **Defaults:** Flutter; Firebase Spark or no backend; Vercel Hobby for web and small functions (non-commercial only); `<slug>.pranitpatil.com`. Anything needing a card on file (Firebase Blaze, paid tiers) is his call.
- **Output:** docs/research/naming.md, docs/decisions/0001-stack.md, CONTEXT.md snapshot.
- **Owner:** cloud. **Gate:** name and stack.

## 4. PRD
- **Do:** problem, personas, metrics, Must/Should/Could, flows, non-goals, stack and costs, risks, store and legal needs (delete account, data export, DPDP).
- **Output:** Claude Doc for reading, exported to docs/prd/PRD.md and committed. Re-export when it changes.
- **Owner:** cloud.

## 5. Design
- **Do:** design canvas with every MVP screen plus empty, error, offline and invite states; light/dark as asked; no "made with AI" look; real copy in the app's languages.
- **Output:** canvas link plus docs/design/canvas.html export, screens/*.png, tokens.md.
- **Owner:** cloud. **Gate:** Pranit approves; his tweaks (e.g. "no border on selected date") go in CONTEXT.md decisions.

## 6. Assets
- **Do:** icon (SVG source plus sizes), feature graphic, screenshot captions. Real screenshots come from the running app.
- **Output:** assets/.
- **Owner:** cloud for icon and graphic, mac for real screenshots.

## 7. Store docs
- **Do:** listing copy (EN plus regional), privacy policy, data safety and App Privacy answers, permission reasons (e.g. exact alarm), release checklist.
- **Output:** docs/store/.
- **Owner:** cloud. Pranit adds his contact email.

## 8. Build
- **Do:** scaffold, features in PRD order, tests, analyzer clean, README run steps. Commit straight to `main` as you go (no PRs, no force-push), report what is built vs the PRD, then check the build screen by screen against the design.
- **Output:** app/, docs/design/review.md.
- **Owner:** cloud. **Gate:** Pranit's look at the build.

## 9. Device QA and builds
- **Do:** `flutter run` on phone and emulator, regenerate goldens, fix device-only bugs (permissions, notifications, fonts), signed AAB and IPA, fastlane lanes.
- **Owner:** mac. The cloud has no Android SDK or Xcode, and goldens rendered on the Mac fail in the cloud.

## 10. Domain and web
- **Do:** web/ with landing, /privacy, invite and app-link files; Vercel project linked to GitHub; add `<slug>.pranitpatil.com` in Vercel; CNAME at Namecheap; backend project (Firebase) and env vars.
- **Owner:** cloud builds web and sets up Vercel through the connector; pranit adds the CNAME; chrome (with Pranit present) or pranit creates the Firebase project and pastes secrets.
- **Gate:** DNS, backend project, secrets.

## 11. Publish
- **Do:** create the store app, upload to Play internal testing and TestFlight, fill data safety, content rating and permissions forms, run a closed test if the account needs it, submit for review.
- **Owner:** pranit (accounts, terms, signing, submitting), chrome for form filling with him present, mac for upload lanes.
- **Gate:** every step.

## 12. Post-launch
- **Do:** read reviews and crashes, ASO tweaks, regional variants, next version rows in TRACKER.md.
- **Owner:** cloud; releases go back through stages 9 to 11.

## What the last three apps taught us (Dec 9 to 12, 2026)
- **Marathi Calendar:** the channel could not open the repo (attaching it was refused), so a Claude Code cloud session did the code work through relays. Goldens failed in the cloud and needed the Mac. Festival dates were found wrong late because they were not in the reference check.
- **SplitYaar:** research, PRD, design, naming and build ran in one channel across 6 threads. The name changed three times (chukta, Yaartab, SplitYaar) and the PRD and design were left on old names. GitHub refused the visibility switch. Firebase setup through Claude in Chrome was started, then stopped for later.
- **Rounds:** one overnight thread did idea to repo end to end. It could not run the app or add an icon, and its report told Pranit to create Play and Apple accounts he already has.
- **Across all three:** PRDs and designs lived only as claude.ai links, search volumes were never measured, and every app ended with the same manual list (Firebase, Vercel env vars, CNAME, store forms, uploads).
