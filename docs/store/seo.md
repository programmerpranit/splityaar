# SEO for SplitYaar

What was done on 2026-12-12, and what is left. Keyword ideas and the full plan are in
[docs/research/naming.md](../research/naming.md) ("Keywords and demand signals" and "Web SEO").
Search volumes were never measured (no keyword tool), so every target below is a guess until
Search Console and Play Console show real queries.

## Website (splityaar.pranitpatil.com)

| Page | Target searches | Done |
|---|---|---|
| / | splityaar, split yaar, split bills app india, upi expense splitter, splitwise alternative | Title, description, canonical, Open Graph + Twitter card, MobileApplication, WebSite and FAQPage structured data, 8-question FAQ |
| /trip-expense-calculator | trip expense calculator, who owes who, goa trip split | Working calculator (fewest payments), WhatsApp share |
| /rent-split-calculator | rent split calculator, split rent flatmates by room size | Calculator with room size, AC and bath weights, WhatsApp share |
| /splitwise-alternative | splitwise alternative, free splitwise, splitwise alternative india | What SplitYaar offers; no claims about Splitwise beyond the trademark note |
| /privacy, /delete-account | (needed by the stores) | Canonical, in sitemap |

- `robots.txt` blocks /admin, /api/, /j/ and /join; `sitemap.xml` lists the six public pages.
- /admin and invite pages also send `noindex` (meta tag and X-Robots-Tag header).
- Link preview image `og.png` (1200 x 630, source in assets/og/og.svg) shows on WhatsApp, X and
  LinkedIn for every page, including invite links.
- Calculators run in the browser (web/src/calculators.js, tested in web/test/calculators.test.js).

## Left for Pranit

1. **Google Search Console:** add a Domain property for `pranitpatil.com` (covers every
   subdomain). Google gives a TXT record to add at Namecheap. Then submit
   `https://splityaar.pranitpatil.com/sitemap.xml`. (TRACKER S3)
2. **GitHub About box** (GitHub refused settings changes from Claude's session). In the repo, click
   the gear next to About and paste:
   - Description: `SplitYaar: free, open-source bill splitter and group expense tracker for India. Split rent, trips and bills with friends and settle with any UPI app. Splitwise alternative, no daily limits. Flutter + Firebase.`
   - Website: `https://splityaar.pranitpatil.com`
   - Topics: `splitwise-alternative expense-splitter bill-splitter expense-tracker group-expenses upi india flutter firebase dart open-source hindi marathi android ios`
   - Topics and description only show to others once the repo is public (TRACKER W3).
3. **Bing Webmaster Tools** (optional): import the site from Search Console.

## Next SEO work (cloud)

- Link SplitYaar from pranitpatil.com (Projects list, footer, a Notes write-up on the UPI handoff).
- More calculators from the plan: electricity bill split, PG/hostel expenses, trip pages with real
  numbers (Goa, Manali), and Hindi/Marathi versions with hreflang.
- After launch: store badges and app links on the home page, `sameAs` links to the store pages in
  the structured data, and listing on AlternativeTo as a Splitwise alternative.
- A month after launch: read Search Console and Play Console search terms and adjust titles.
