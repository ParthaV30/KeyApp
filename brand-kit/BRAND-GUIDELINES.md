# keymachinesales — Brand & Logo Guidelines

> Concise production guide for engineering, mobile app releases, web storefronts, and print.

## 1. The Logo
- **Idea**: A precision-chamfered smart-fob silhouette with a negative-space **K** whose upper arm echoes the fob's 45° automotive bevel — modern car-key identity with zero traditional saw-tooth key clichés.
- **Versions**:
  - **Primary Horizontal** (`source/keymachinesales-horizontal-color.svg`) — website headers, documents, email signatures.
  - **Stacked** (`source/keymachinesales-stacked-color.svg`) — square placements, packaging tops, posters.
  - **Symbol Only** (`source/keymachinesales-symbol-color.svg`) — mobile app icon, favicons, avatars, product embossing.
  - **Wordmark Only** (`source/keymachinesales-wordmark-color.svg`) — ultra-wide horizontal bars where the symbol already appears nearby.
- **Files**:
  - `source/*.svg` — Master outlined vector artwork (no live `<text>`, no rasters, no filters).
  - `digital/*` — Ready-to-use transparent PNGs, 1024 px app icon, Android adaptive foreground/monochrome layers, `favicon.ico`, PWA icons, and `site.webmanifest`.
  - `social/*` — Circle-safe 512 px profile avatar.

## 2. Clear Space
Keep a clear zone equal to **1 × the width of the `K` vertical stem** (32 units on a 256-unit symbol canvas, matching the horizontal gap between the symbol and wordmark scaled cleanly) around all sides of the mark. Never place text, borders, or UI badges inside this zone.

## 3. Minimum Size
| Version | Screen | Print | Notes |
|---|---|---|---|
| Horizontal lockup | 160 px wide | 40 mm wide | Below 160 px, switch to the stacked or symbol mark. |
| Stacked lockup | 120 px wide | 30 mm wide | Keeps the lowercase `i` tittle crisp. |
| Symbol only | 16 px (`favicon.svg` / `favicon-16.png`) | 6 mm | Use `keymachinesales-symbol-small.svg` at 16–32 px. |

## 4. Colour Palette
| Role | Name | HEX | RGB | CMYK (approx.) | Pantone (approx.) | Contrast Check |
|---|---|---|---|---|---|---|
| Primary | Petrol Teal | `#183B4B` | `24, 59, 75` | `85 52 38 42` | `547 C` | `11.89:1` on `#FFFFFF` |
| Accent (Light) | Signal Copper | `#B5532A` | `181, 83, 42` | `20 71 84 12` | `7578 C` | `4.96:1` on `#FFFFFF` · `4.51:1` on `#F6F4EF` |
| Accent (Dark) | Champagne Gold | `#D8B66F` | `216, 182, 111` | `14 25 60 2` | `7502 C` | `6.14:1` on `#183B4B` · `8.28:1` on `#0D242E` |
| Neutral Ink | Midnight Ink | `#0D242E` | `13, 36, 46` | `88 60 44 65` | `546 C` | `16.04:1` on `#FFFFFF` |
| Neutral Light | Warm Paper | `#F6F4EF` | `246, 244, 239` | `2 2 4 1` | — | Light surface ground |

*(Pantone matches are approximate; always proof against physical swatch books before offset print production.)*

**Approved logo / background pairs**:
- **Light backgrounds (`#FFFFFF`, `#F6F4EF`)**: Full-colour (`-color`), Petrol Teal mono (`-mono-183B4B`), or one-colour black (`-black`).
- **Dark backgrounds (`#183B4B`, `#0D242E`, `#111111`)**: `-on-dark` lockup (white symbol + white `key` + Champagne Gold `machinesales`) or one-colour reversed white (`-white`, thinned ~3% to prevent irradiation bloat).
- **Photography / busy surfaces**: Place the reversed white mark inside the `#183B4B` rounded tile (`keymachinesales-app-icon.svg`) or choose a calm, high-contrast corner.

## 5. Typography
- **Wordmark**: Custom-spaced **Manrope** (`key` Bold · `machinesales` Regular), converted permanently to outlined vector paths in all master SVG files.
- **UI & Marketing Headlines**: Manrope (`700` / `600`). **Body Copy**: Manrope (`400` / `500`). **Fallback stack**: `system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif`.
- **Licence**: Manrope is licensed under the SIL Open Font License (`OFL-Manrope.txt`), permitting commercial logo and application use.

## 6. Mobile App & Web Integration Notes
- **iOS / Store Icon**: `digital/keymachinesales-app-icon-1024.png` (or full-bleed `digital/icon-512.png` scaled cleanly; iOS applies its own corner mask).
- **Android Adaptive Icon**: Set `android.adaptiveIcon.foregroundImage` to `digital/keymachinesales-adaptive-foreground-1024.png` (mark sized inside the inner 66% safe zone), `monochromeImage` to `digital/keymachinesales-adaptive-monochrome-1024.png`, and `backgroundColor` to `#183B4B`.
- **Web Favicons & PWA**: Copy `digital/favicon.ico`, `digital/favicon.svg`, `digital/favicon-*.png`, `digital/apple-touch-icon.png`, `digital/icon-*.png`, `digital/maskable-512.png`, and tags from `digital/head-snippet.html`.

## 7. Don'ts
Don't stretch or squash · don't recolour outside the palette · don't rotate · don't add drop shadows, outer strokes, or gradients to the master mark · don't rearrange or resize parts of a lockup · don't use the light-mode copper `#B5532A` wordmark directly on dark `#183B4B` backgrounds (use `-on-dark` with `#D8B66F`) · don't recreate the wordmark by typing it in a different font.

## 8. Test Summary & Open Items
- **Passed checks**:
  - `svg_audit.py`: **100/100** across all symbol SVGs (`keymachinesales-symbol-color/black/white/small/mono`), **100/100** on `favicon.svg`, **99/100** on tile/avatar SVGs (`on-tile` info expected), and **91–92/100** on outlined horizontal/wordmark lockups (complex-point info only from 15 outlined glyphs; zero `<text>`, zero rasters, zero near-miss angles).
  - Optical adjustments applied: cubic squircle corner easing (`s=46`), `48×48` 45° top-right chamfer, 32-unit K stem alignment, irradiation-thinned `-white` geometry (`~3%`), and widened 16 px counter cut (`-small`).
- **Recommended next checks before launch**: Perform a formal trademark and reverse-image search in target regions; verify physical Pantone ink proofs for any print packaging.
