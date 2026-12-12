# Assets

Made 2026-12-12 in a cloud session from the design tokens in docs/design/tokens.md.

| File | Use |
|---|---|
| icon/icon.svg | Master icon: yellow rubber-stamp ring with a rupee sign on ink green. Full-bleed square; stores and launchers mask the corners. Key shapes sit inside the central 66% for Android adaptive masks. |
| icon/icon-1024.png | App Store icon (RGB, no transparency) |
| icon/icon-512.png | Play Store icon |
| icon/icon-192.png | Web favicon (copied to web/public/favicon.png) |
| feature-graphic/feature-graphic.svg, .png | Play feature graphic, 1024 x 500 |

The same icon was written into app/android/.../mipmap-*/ic_launcher.png and
app/ios/Runner/Assets.xcassets/AppIcon.appiconset/ at their existing sizes.
No Android adaptive icon (foreground/background layers) yet; the legacy icon works on all versions.

To re-render after editing the SVGs (needs `pip install cairosvg pillow` and, for the feature
graphic, Schibsted Grotesk and IBM Plex Mono installed):

```
python3 -c "import cairosvg; cairosvg.svg2png(url='assets/icon/icon.svg', write_to='assets/icon/icon-1024.png', output_width=1024, output_height=1024)"
```

Then flatten to RGB (App Store rejects transparency). The rupee sign is a path taken from
Mukta ExtraBold (SIL Open Font License), so the icon SVG needs no fonts.

Screenshots are not here: they need the app running, see docs/store/listing.md and TRACKER T2.
