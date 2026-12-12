# Design tokens: SplitYaar

The "rupee note print" look: paper and ink, the ₹200-note yellow for the main action, and a
rupee-note tint per group. Source of truth in code: `app/lib/core/theme.dart`; web:
`web/public/assets/style.css`.

## Colours

| Token | Hex | Use |
|---|---|---|
| paper | #F4F3EE | Screen background |
| ink | #10231A | Text, 2 px borders, hard shadows |
| muted | #5A6660 | Secondary text, mono labels |
| card | #FFFFFF | Cards, inputs |
| yellow | #FFCB2F | Primary buttons, the app icon's stamp |
| green | #0A7A4A | "You get back", settled stamp |
| red | #C2381F | "You owe", awaiting stamp, errors |
| dash | #DEDCD3 | Dashed row dividers |

## Group colours (each from a rupee note)

| Key | Label | Tint | Accent |
|---|---|---|---|
| teal | ₹10 teal | #DCF2F7 | #7ED3E6 |
| magenta | ₹2000 magenta | #FBE1ED | #E0428F |
| olive | ₹20 green | #EEF3D2 | #C9D86B |
| peach | ₹50 peach | #FCE6DD | #F6B39C |
| stone | ₹500 stone | #F1E5DB | #C9B39E |
| yellow | ₹200 yellow | #FFF1C4 | #FFCB2F |

## Type

| Role | Font | Notes |
|---|---|---|
| UI and headings (English) | Schibsted Grotesk 500 to 900 | Headings 900 with tight letter spacing (about -0.04em) |
| Hindi and Marathi | Mukta 700 to 800 | Covers Devanagari |
| Labels, amounts in stamps, codes | IBM Plex Mono 600 | Uppercase, letter spacing about 0.08em |
| Big amounts | Schibsted Grotesk 900, tabular figures | |

## Shapes

- Cards: white, 2 px ink border, 16 to 18 px radius, hard shadow 0 4 to 5 px ink.
- Buttons: yellow, 2 px ink border, 14 px radius, 0 4 px ink shadow that disappears on press.
- Guilloche wave lines behind cards, in the group's accent colour.
- Round rubber stamps for payment states: SETTLED (green), AWAITING (red), RECEIVED.
- Touch targets at least 48 px tall.
