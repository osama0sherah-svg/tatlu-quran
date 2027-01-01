# Tajweed integration spike — TATLU v2

## Decision

Use the Flutter-native `qvp_flutter` engine as the first implementation candidate for a one-page tajweed prototype. Do not attempt to paint tajweed colours onto the current SVG paths or ayah-level hit polygons.

The current app uses KFGQPC 1441 SVG page artwork. The quran-ws engine publishes a matching `hafs-kfgqpc-1441` page-data set and a separate tajweed draw file keyed to that edition. The Flutter wrapper exposes `QvpEngine.loadTajweed`, `QvpPage.styleTajweed`, and a scheme legend. This is a substantially safer route than translating character offsets into the app's current SVG geometry.

## Pinned upstream references

- quran-ws/quran-engine Flutter package: `qvp_flutter` (README documents Flutter support and the KFGQPC 1441 page data).
- quran-ws/quran-engine data guide: QVP pages contain vector outlines, word text/signs, ayah fragments and line geometry; 604 pages, 77,432 words, 6,236 ayahs.
- quran-ws/quran-engine Flutter changelog: tajweed support loads a `.qtd` scheme and styles the page's letter layer.
- quran-ws/quran-tajweed: `hafs-kfgqpc-1441` edition-specific draws; do not use the old app text file as an offset source.

## Prototype scope

1. Add the engine only on the redesign branch; leave `main` untouched.
2. Fetch one pinned KFGQPC 1441 QVP page and the matching `.qtd` scheme file. Verify both against their published manifest/digests.
3. Load the page and tajweed scheme in a small isolated Flutter prototype.
4. Display the page with the scheme legend and a tajweed on/off switch.
5. Verify Fatiha and at least one page with dense examples against an authorised printed reference, including letter/diacritic placement and dark mode.
6. Measure APK size, memory, first-load time and offline behavior.
7. Only after acceptance, plan the 604-page integration and local caching.

## Non-negotiable safeguards

- Keep the existing SVG Mushaf as the default/fallback during the prototype.
- Do not apply QTD offsets to `quran-uthmani.txt` or any other edition.
- Do not modify Quran text, page numbering, Tajawal/AmiriQuran fonts, AppColors, or the existing light/dark theme as part of this spike.
- Do not enable tajweed by default until visual review confirms the correct letters and marks.
- Pin upstream package/data versions and retain attribution/licence notices.
- Any failure to load the page data or scheme must fall back to the existing Mushaf, not a blank page.

## Current status

Research confirms a viable Flutter-native integration path. No tajweed colours have been enabled in the app yet. The next engineering task is a one-page proof of concept with verified data files; full-book rollout is explicitly out of scope until that passes.
