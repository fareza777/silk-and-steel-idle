# SILK & STEEL — Grand Caravan & Maritime Empire Idle — Design

Date: 2026-12-03 · Source spec: `SILK_AND_STEEL_Goldprint_Prompt.md` + `F7_DEVELOPER_STANDARDS.md`

## 1. Intent

A flagship F7 Developer idle RPG for Google Play (portrait, Android) that a player can keep growing for 2–5+ years without server or content updates. It must feel hand-made and premium ("AAA", not a template): one strong, coherent art direction and a UI that looks like it belongs to that world, not to Material defaults. It must fully respect Prinsip Salaf (no faces, no music, no shirk, no gambling/gacha, no riba).

## 2. Goals / Non-goals / Anti-goals

**Goals**
- Everything in the Goldprint counted and real: 48 skills (Lv 1–160, mastery 1–120, 144 specializations), 16 realms, 336 zones + infinite frontier, 800+ enemies across 7 factions + 32 affixes, 8,000+ items / 1,600+ blueprints (T1–T18), 650 doctrine nodes, 24 wonders × 25 stages, 750+ achievements, 4→20 parallel slots, 2→8 unit force with 18 slots each, IF/THEN battle orders, 12 presets.
- Deterministic offline progression for gathering, refining, crafting, caravans, fleets and combat.
- "Swimming pool → ocean": 32 skills playable on Day 1; layers 2–5 revealed by milestones.
- All F7 standards: dual splash, banner in SafeArea, interstitial with cooldown, opt-in rewarded, Remove Ads $4.99 + restore, settings, about, rate, share, daily ledger, themes, justified narrative text.

**Non-goals (this build)**
- No server, accounts, cloud save or multiplayer (JSON export/import is the backup).
- No iOS build (code stays portable, but only Android is built and tested).
- No localisation beyond English.

**Anti-goals (failure even if it "works")**
- Faces on any figure; musical audio; idols/shrines/charms/fortune-telling; chance-based purchases; interest mechanics.
- Placeholder content, `TODO` stubs, or generators that produce names without working stats.
- Tutorial walls or Day-1 lockouts.
- Generic Material-look UI or clip-art icons.

## 3. Art direction — "The Cartographer's Cabinet" (chosen by user)

The whole game is a merchant-prince's campaign cabinet: a walnut table under warm lamplight, a parchment atlas, and **carved miniature game pieces**.

- **Units & enemies** = carved tokens on turned bases (walnut, boxwood, ebony, ivory-tone bone, brass, enamel). Heads are helmets, hoods or a smooth finial — never faces. Faction = material + enamel colour + banner emblem on the base.
- **Ships** = model ships (dhow, baghlah, galley, junk-style trader) on brass stands.
- **Items** = museum-grade miniatures of the object, with tier shown by material (bronze → iron → crucible steel → pattern-welded → gilded/inlaid).
- **Realms** = 16 baked diorama tiles (dunes, cedar highlands, salt flats, … deep ocean) placed on the parchment atlas.
- **Wonders** = architectural maquettes that visibly build up across 25 stages (5 baked build-state renders each, interpolated in UI).
- **UI** = parchment, brass rules, wax-seal buttons, ledger columns; serif display face + clean sans body. Light theme "Parchment" default; "Obsidian Ledger" dark, "High-Contrast Ink", "Cedar Sepia".

### Blender pipeline
- Blender 4.5 LTS run headless (`blender -b -P art/blender/<script>.py`). All models are built **procedurally in Python** (lathe profiles, bevels, booleans, arrays) so every asset is reproducible and re-renderable.
- Shared studio scene: 3-point area lights + warm key, AO, filmic/AgX, Cycles on the GTX 1070, transparent background, baked contact shadow. Output PNG → converted to WebP for the app.
- Scale strategy: ~150–250 hero meshes; tier/faction/dye variants are **material swaps rendered in batch**, giving thousands of distinct icons from a finite mesh set while the APK stays small (target < 60 MB AAB). Items share icons per family×tier (e.g. "Scimitar, T7 crucible steel"); 8,000 items do not each need a unique render.
- App icon (adaptive, foreground + background layers) and the Silk & Steel emblem are also Blender renders.

## 4. Audio
No music. SFX and ambience are **synthesised offline in Python** (numpy → OGG): anvil strike, loom shuttle, coin stack, parchment, quill, bowstring, timber creak, sail snap, waves, desert wind, highland breeze. Separate SFX / Ambience / Haptics toggles. The F7 splash plays the **silent** video variant (its audio sting may be musical; silent is the safe choice).

## 5. Technical architecture

- **Stack:** Flutter 3.44 (Dart 3.12), Riverpod, Drift (SQLite), google_mobile_ads, in_app_purchase, video_player (F7 splash), share_plus, in_app_review, url_launcher. Portrait locked. App id `com.f7developer.silkandsteel`.
- **Folders:** `lib/core` (math, RNG, calendar, theme, audio, ads/iap), `lib/data` (generators, catalog models, Drift schema), `lib/engine` (tick loop, slot runner, artisan graph, combat + gambits, trade networks, contracts), `lib/features` (screens), `art/` (Blender + audio scripts, not shipped), `assets/` (baked output).
- **Content:** pure, seeded Dart generators build immutable catalogs (skills, actions, items, recipes, zones, enemies, affixes, doctrine nodes, wonders, achievements). On first launch / content-version change they are written to Drift content tables; the Compendium and screens query Drift. A unit test asserts every count in §2 and that every recipe input is obtainable (artisan graph has no dead ends).
- **Save:** player state as versioned, immutable Dart models, serialised to a Drift table; autosave every 30 s + on pause; atomic write; migration by version; JSON export/import via share sheet / file picker.
- **Simulation:** one fixed-step engine for online and offline. Offline uses **closed-form batching** (how many action completions fit in Δt given inputs/outputs) rather than per-tick loops, so 12 h of 20 slots resolves in milliseconds. Offline cap 12 h (+2 h per rewarded ad, max 24 h).
- **Combat:** deterministic seeded simulation (seed = zone + fight index). Online plays the fight visually; offline simulates up to N fights exactly, then extrapolates the measured rates (kills, drops, supplies used, retreats) for the remainder.
- **XP:** `XP(L) = Σ_{i=1}^{L-1} floor((i + 300·2^(i/7)) / 4)`; mastery uses the same curve, scaled.
- **Calendar:** `weekSeed = hash(year, isoWeek)`, `daySeed = hash(year, dayOfYear)`, season rotates every 7 days; 40+ weekly shifts and daily/weekly contracts generated from these.
- **Monetisation config:** one `ad_config.dart` with test vs production unit IDs (test IDs used until the user supplies real ones). Interstitial only on manual major transitions (e.g. leaving Atlas → Realm), ≥ 4 min cooldown, never during combat view. Remove Ads hides banner + interstitial; rewarded stays opt-in.

## 6. Delivery milestones (each ends with `flutter analyze` + `flutter test` green and a runnable APK)

1. **Foundation:** scaffold, theme system, core math, calendar, save system, git init.
2. **Content engine:** all generators + Drift content DB + count/graph tests.
3. **Simulation:** slot runner, artisan graph, offline batching, caravans/convoys, contracts, discovery layers.
4. **Combat:** force/formation, 18-slot gear, gambit editor, sieges, warlords, frontier.
5. **Art & audio:** Blender bake pipeline + all rendered assets, synthesised SFX/ambience, app icon.
6. **Shell & F7 standards:** splashes, drawer + ledger bar, all screens, ads/IAP, settings/about/rate/share, achievements, daily ledger; release AAB (signing key created locally, never committed).

This is a multi-session project; each milestone is usable on its own.

## 7. Decisions made by the builder (user may override)
- App id `com.f7developer.silkandsteel`; display name "Silk & Steel".
- Fonts: two OFL Google Fonts bundled in `assets/fonts` (serif display + sans body), no runtime downloads.
- F7 splash uses the silent portrait MP4.
- Item icons shared per family × tier (see §3), not one render per item.
- GitHub: local repo only; creating/pushing a remote waits for the user's go-ahead.
- Release signing keystore generated locally and git-ignored; real AdMob IDs supplied by the user before publishing.
