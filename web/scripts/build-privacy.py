#!/usr/bin/env python3
"""Rebuild web/public/privacy.html from docs/store/privacy-policy.md.

Run from the repo root after editing the policy:  python3 web/scripts/build-privacy.py
Handles the small markdown subset the policy uses: ## headings, paragraphs,
"- " lists (one nested level), tables, **bold** and bare https links.
"""
import html
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "docs/store/privacy-policy.md"
OUT = ROOT / "web/public/privacy.html"
MARK = "Last updated: "


def inline(t):
    t = html.escape(t, quote=False)
    t = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", t)
    t = re.sub(r"(https://[^\s,)]+[^\s,).])", r'<a href="\1">\1</a>', t)
    t = t.replace("[SUPPORT EMAIL]", '<span class="mono">[support email coming soon]</span>')
    return t.replace("[FIRESTORE REGION]", "set at launch")


def convert(body):
    out = []
    for block in re.split(r"\n\s*\n", body.strip()):
        lines = block.split("\n")
        if lines[0].startswith("## "):
            out.append(f"<h2>{inline(lines[0][3:])}</h2>")
        elif lines[0].startswith("|"):
            rows = [[c.strip() for c in l.strip().strip("|").split("|")]
                    for l in lines if not set(l.replace("|", "").strip()) <= set("-")]
            out.append('<div class="card"><table><thead><tr>'
                       + "".join(f"<th>{inline(c)}</th>" for c in rows[0]) + "</tr></thead><tbody>")
            out += ["<tr>" + "".join(f"<td>{inline(c)}</td>" for c in r) + "</tr>" for r in rows[1:]]
            out.append("</tbody></table></div>")
        elif lines[0].startswith("- "):
            items = []
            for l in lines:
                m = re.match(r"^(\s*)- (.*)", l)
                if m:
                    items.append([len(m.group(1)) // 2, m.group(2)])
                else:
                    items[-1][1] += " " + l.strip()
            res, lvl = ["<ul>"], 0
            for lv, t in items:
                if lv > lvl:
                    res[-1] = res[-1][:-5]
                    res.append("<ul>")
                elif lv < lvl:
                    res.append("</ul></li>")
                lvl = lv
                res.append(f"<li>{inline(t)}</li>")
            if lvl > 0:
                res.append("</ul></li>")
            res.append("</ul>")
            out += res
        else:
            out.append(f"<p>{inline(' '.join(l.strip() for l in lines))}</p>")
    return out


def main():
    md = SRC.read_text()
    date_line = next(l for l in md.splitlines() if l.startswith(MARK))
    body = md.split(date_line, 1)[1]
    page = OUT.read_text()
    page = re.sub(r'<p class="muted">Last updated: [^<]*</p>',
                  f'<p class="muted">{html.escape(date_line)}</p>', page)
    start = page.index('  <main class="doc">\n') + len('  <main class="doc">\n')
    end = page.index("  </main>")
    page = page[:start] + "\n".join("    " + l for l in convert(body)) + "\n" + page[end:]
    OUT.write_text(page)
    print(f"wrote {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
