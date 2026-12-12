> Copy of the live Claude Doc https://claude.ai/artifact/CTW7bhSaQuRQuyZoycdvPC, exported 2026-12-12. Pranit picked idea 2, the group expense splitter that settles over UPI, which became SplitYaar.

# App ideas with a real market gap

Dec 11, 2026 · @Pranit Patil

## Top picks

1. **Regional calendar family (Gujarati, Kannada, Telugu, Hindi):** reuses the engine you are shipping for the Marathi calendar, needs no backend, and the current apps are old and full of ads. People search for next year's calendar every December and January, so this is the fastest traffic you can get.
2. **Group expense splitter that settles over UPI:** Splitwise now caps free users at a few expenses a day, and no splitting app settles in UPI inside the app. Every group invites 3 to 8 people, so it spreads by itself.
3. **Learn Marathi (then Kannada) for people who moved there:** Duolingo teaches neither, the existing apps are tiny, and Maharashtra made basic Marathi mandatory for public transport drivers in 2026.

The rest are ranked below. Each idea has the evidence, competitors, how it gets traffic, money, a free-tier stack, build size and the main risk.

## Ranked shortlist

| # | Idea | Angle | Build | Traffic engine |
| --- | --- | --- | --- | --- |
| 1 | Regional calendars | Indian languages | Small per language | Yearly ASO, festivals |
| 2 | UPI group splitter | Review gaps | Medium | Group invites |
| 3 | Learn Marathi / Kannada | Indian languages | Medium (content) | ASO, news, reels |
| 4 | No-watermark scanner with form tools | Review gaps | Small | ASO long tail |
| 5 | Ad-free aarti companion | Both | Small | Festival spikes |
| 6 | Medicine reminder with family check-in | Both | Medium | ASO, word of mouth |
| 7 | Marathi / Hindi daily word game | Indian languages | Small | WhatsApp sharing |
| 8 | Offline Marathi / Hindi voice notes | Indian languages | Medium to large | ASO |

## Part 1: Gaps from 1 to 3 star reviews

### Group expense splitter that settles over UPI (pick 2)

**The idea:** split trip, flat and office costs with friends, with no daily cap, and settle each debt with a UPI link that opens GPay or PhonePe with the amount filled in.

**Evidence:** Splitwise has a 2.0 TrustScore on Trustpilot (72 reviews). One-star reviews from March 2025 to August 2026 complain of a limit of 2 to 4 expenses a day, a 10-second countdown before adding an expense, ads and upsell pop-ups. A competitor's August 2026 roundup (Finny) adds that receipt scanning, itemized splits, charts and currency conversion moved to Pro. tricount's own India blog says neither tricount nor Splid can settle in UPI inside the app.

**Competitors and their weak spot:** Splitwise (daily cap, ads), tricount (needs an account, no UPI), Splid (lose the group code and you lose the data), Settle Up (ads, paid tier), Spliit (open source, plain), Splitkaro (small, 62 ratings on iOS, UPI only in older release notes).

**Traffic:** each group brings in its members, shared over WhatsApp. ASO on "split bill", "trip expense", "Splitwise alternative". An SEO page on "Splitwise alternative with no limit".

**Money:** free core with no caps. A one-time Pro for receipt scan, charts and export.

**Free-tier stack:** Flutter, Supabase free tier (Postgres, auth, realtime sync), on-device receipt OCR with ML Kit, UPI intent links. No money passes through you, so no payments licence is needed.

**Build:** medium, because of sync, offline edits and conflicts.

**Main risk:** Splitwise's network effect. UPI links can't confirm payment, so settling stays a manual "mark as paid".

### Free, no-watermark scanner with India form tools (pick 4)

**The idea:** a scanner that needs no sign-in, adds no watermark and saves on the phone, plus Indian extras: Aadhaar or PAN front and back on one page, compress a photo or PDF to an exact size in KB for government and exam forms, and mask the Aadhaar number before sharing.

**Evidence:** Microsoft retired Lens in 2026: retirement began Jan 9, it left the stores Feb 9, and scanning stopped Mar 9 (Microsoft support page). Lens had 92.3 million downloads since 2017 and about 322,000 in a single month in 2025 (Appfigures, reported by TechCrunch, Aug 2025). Microsoft points users to OneDrive, which can't save scans to the phone. A May 2026 review analysis (Unstar) found CamScanner adds a watermark to free exports, shows unskippable video ads and paywalls OCR, Adobe Scan forces sign-in and Acrobat upsells, and SwiftScan caps free scans.

**Competitors and their weak spot:** built-in scanners (iOS Notes, Google Drive), Genius Scan, CamScanner, Adobe Scan. The paid ones push sign-in, cloud or subscriptions.

**Traffic:** ASO on long-tail terms ("scanner no watermark", "Microsoft Lens alternative", "compress photo to 50 KB"), plus SEO pages per exam or form.

**Money:** one-time Pro (batch scans, OCR export). Banner ads only away from the scan flow.

**Free-tier stack:** Flutter, Google ML Kit document scanner on Android and VisionKit on iOS, both on-device and free. ML Kit text recognition handles Devanagari. No backend.

**Build:** small.

**Main risk:** "scanner" is one of the most crowded keywords, and built-in scanners are good enough for many people. The India form tools are what set it apart.

### Medicine reminder with family check-in, in Indian languages (pick 6)

**The idea:** a loud voice reminder in the parent's own language, one big "Taken" button, and an alert on the son's or daughter's phone when a dose is missed.

**Evidence:** Medisafe capped its free plan at 2 medicines in October 2024, then moved to trial-then-pay at $4.99 a month in January 2026 (per two competitors' blogs, Wellnest and Pillo, so treat as their claims). Caregivers asking how to confirm a parent took their medicine is a recurring theme in caregiver forums (summarised by PainPointMap).

**Competitors and their weak spot:** Pillo, MyTherapy and many small apps globally. India: Care4Parents and a few caregiver apps. Most are English-only, and family alerts are often paid.

**Traffic:** ASO on "medicine reminder" in Hindi and Marathi, and children installing it for parents.

**Money:** free for one parent, one-time unlock for more family members.

**Free-tier stack:** Flutter, local notifications, Firebase (Spark plan) for family pairing and push alerts.

**Build:** medium. Alarms must survive the battery savers on Xiaomi, Vivo and Oppo phones.

**Main risk:** missed alarms on Indian Android phones would break trust. Health data needs careful privacy handling.

## Part 2: Indian and regional-language apps

The IAMAI and Kantar Internet in India 2024 report counted 886 million active users, and 98% of them used content in Indian languages (reported by Business Standard, Jan 2025). Most everyday utility apps still treat Indian languages as an afterthought.

### Regional calendar family (pick 1)

**The idea:** Gujarati, Kannada, Telugu and Hindi calendar 2027 apps built on your Marathi calendar engine and design.

**Evidence:** the leading App Store listings are year-named apps that people re-download every year: "Kannada Calendar 2027" has 4.4 stars from 367 ratings and "Gujarati Calendar 2026" has 4.6 from 368. Reviews complain that "too frequent ads" made one user uninstall in 15 minutes, and that the Gujarati app was crashing as of August 2025. One developer runs many of these across languages with old interfaces and heavy ad tracking.

**Competitors and their weak spot:** the year-named calendar apps above (dated design, ads), Drik Panchang (broad but dense), Kalnirnay for Marathi.

**Traffic:** ASO on "Gujarati calendar 2027", "Kannada calendar 2027" and festival names. Demand peaks in December and January, then again before each big festival. Web pages per festival date help SEO.

**Money:** banner ads (no full-screen ads), a one-time "remove ads", and festival reminder widgets.

**Free-tier stack:** Flutter, a bundled JSON file per year so it works offline, your existing admin on Vercel, Firebase Cloud Messaging for festival pushes. No backend.

**Build:** small per language once the engine is shared.

**Main risk:** each region counts its year differently (Gujarati new year after Diwali, Ugadi for Telugu and Kannada, solar months for Tamil), so each language needs its own date checks. Your Marathi data already needed festival date fixes. 2027 apps are live now, so shipping by early January matters.

### Learn Marathi, then Kannada, for people who moved there (pick 3)

**The idea:** short spoken lessons for daily life (auto, shop, housing society, office), taught in Hindi or English. Hindi speakers already read Devanagari, which makes Marathi easy to start.

**Evidence:** Duolingo offers neither Marathi nor Kannada (Ling's own guides say so, and a January 2026 petition asks Duolingo to add Marathi, though it has very few signatures). In June 2026 Maharashtra's transport department made Marathi training mandatory for non-Marathi public transport drivers, with an August 15 deadline and more than 4,500 teachers mobilised (Free Press Journal). In Bengaluru, migrants learn Kannada through paid tutors at about ₹450 an hour and YouTube, and tutors say learners lack a clear path; no dedicated app was named (ThePrint, Sep 2026). One "Learn Marathi" app on Play has about 1,200 installs and no ratings (AppGoblin).

**Competitors and their weak spot:** Ling, uTalk, "50 languages" style phrasebooks and small apps. English-only, word lists rather than real conversations, no Hindi medium.

**Traffic:** ASO on "learn Marathi", "Hindi to Marathi", "Marathi speaking". Spikes when language rules hit the news. Short phrase reels fit your reels pipeline.

**Money:** first units free, one-time unlock around ₹199 to ₹299. Later, sell to fleets and companies relocating staff.

**Free-tier stack:** Flutter, lessons as JSON, audio bundled or on Cloudflare R2's free tier. No backend.

**Build:** medium, and most of it is content. AI can draft lessons, but a native speaker must review them.

**Main risk:** content quality, and the topic is politically sensitive. Keep the tone welcoming and practical.

### Ad-free aarti and stotra companion (pick 5)

**The idea:** aartis and stotras with large lyrics, transliteration and offline audio that never stop for an ad, linked to your calendar ("today is Sankashti, here is the aarti") with a Ganeshotsav mode for the 10 days.

**Evidence:** the "Aarti Sangrah" app on iOS has 3.4 stars. Reviewers say it stopped in the middle of an aarti to ask for money, and that an ad pops over every aarti.

**Competitors and their weak spot:** many aarti apps and YouTube. Ads during prayer, weak audio, little offline use.

**Traffic:** spikes at Ganeshotsav, Navratri and Diwali. ASO on "Ganpati aarti" and "Marathi aarti". Cross-promotion from your calendar app.

**Money:** banners only on browse screens, a one-time "support" purchase.

**Free-tier stack:** Flutter, bundled text, audio on Cloudflare R2. No backend.

**Build:** small.

**Main risk:** audio rights. Traditional lyrics are free to use, but recordings are not, so record your own or license them.

### Marathi and Hindi daily word game (pick 7)

**The idea:** one daily word puzzle in Marathi or Hindi with a shareable result grid for WhatsApp.

**Evidence:** small games exist but none has broken out: "WordGuess - Marathi" launched in October 2025 and has no ratings yet, and Hindi has Word Yaari and Paheli. Wordle showed how well a daily shared grid spreads.

**Traffic:** WhatsApp sharing and a daily habit. A web version also brings search traffic.

**Money:** ads and paid archive access. Thin.

**Free-tier stack:** a static web build on Vercel or Cloudflare Pages plus a Flutter shell. No backend.

**Build:** small. The hard part is a keyboard that handles matras well.

**Main risk:** going viral is luck, and the money is small.

### Offline voice notes to text in Marathi and Hindi (pick 8)

**The idea:** record a thought in Marathi or Hindi and get text on the phone, with no internet.

**Evidence:** Marathi speech-to-text exists only as cloud services (ElevenLabs, Deepgram, AssemblyAI) and Soniox's cloud app. Community Marathi Whisper models exist on Hugging Face. I found no well-known offline Marathi notes app. Demand evidence here is the weakest of the eight.

**Free-tier stack:** a small quantized Whisper model running on the phone (whisper.cpp). No backend. It doubles as practice for your LLMOps goal.

**Build:** medium to large.

**Main risk:** small models may be too inaccurate in Marathi, and Gboard voice typing may be good enough for most people.

## Ideas I dropped

- **Electricity bill calculators:** Bajaj Finserv, Housing.com and many small sites already rank for MSEDCL bill searches.
- **Indian baby names:** dozens of apps already compete.
- **Exam photo and signature resizers:** Testbook and many free web tools already do it.
- **SMS expense trackers for India:** many new apps launched in 2025 and 2026.
- **Pocket replacement:** Pocket closed in 2025 and the press has covered the alternatives well.
- **Google Fit replacement:** Google Fit is moving into Google Health, but the date is still unclear (9to5Google, May 2026). Worth watching.
- **CricHeroes alternative:** CricHeroes holds 4.7 stars on iOS, and others are already building alternatives.

## What I couldn't check

- Exact search volumes, since I have no keyword tool. Ask an ASO tool (AppTweak, Appfigures or AppGoblin) for the top 3 picks before you build.
- Play Store install counts for most competitors.
- Individual Reddit threads. Some complaint themes come from third-party summaries, and some claims come from competitors' blogs, which the text names.
