# Silk & Steel — Grand Caravan & Maritime Empire Idle

A portrait idle RPG for Android by **F7 Developer**: land Silk Road caravans, maritime spice convoys, artisan crafting, engineering and tactical siege — presented as *The Cartographer's Cabinet*, a merchant-prince's campaign table of carved miniature pieces, rendered in Blender.

## Principles
- Grounded history and craft only: no magic, mythology, idols, charms or fortune-telling.
- No faces on any figure; no musical audio (SFX and natural ambience only).
- Fair and halal economy: no gacha, no lootboxes, no chance-based purchases, no interest.

## What is in the game
- **48 skills** (Lv 1–160, mastery 1–120, 144 specializations) across 7 pillars; 32 open on Day 1.
- **8,064 items, 2,574 blueprints** (18 tiers × 4 qualities), all generated from an authored lexicon of real materials.
- **16 realms, 400 settlements, 336 zones** (patrols, gauntlets, sieges, bastion defenses, strongholds) and an **infinite frontier**.
- **800 enemies** in 7 factions + 64 warlord modules, **32 affixes**, a combat triangle, and **IF/THEN battle orders**.
- **Expedition force** of 2 → 8 units with **18 gear slots** each and consumable supply bays.
- **Automated caravans and convoys** (honest spot arbitrage), **650-node Doctrine Web**, **24 Grand Wonders × 25 stages**, **759 achievements**, 42 weekly shifts, daily/weekly contracts, the **Daily Caravan Ledger**.
- **4 → 20 parallel slots**, deterministic **offline progression** (12 h cap, +2 h rewarded tokens, 24 h max) and five **discovery layers**.
- **Batches and work queues** per slot (×10/×50/×100/×500 or endless, up to 5 queued tasks, resolved on the same deterministic grid offline).
- **Guild Charter**: 15 fixed first tasks with plain silver rewards that teach gather → refine → craft → equip → march → sell.
- **Exact battle forecasts and battle logs** for every zone, force power vs. toughest encounter, and **3 saved formations**.
- **Dynasty Legacy**: hand the house to an heir for permanent +2% XP / +1% speed per Legacy point (achievements kept, no chance, no interest).
- **Local reminders** (workshop stopped, offline cap reached, daily ledger), House & Legacy records with a next-hour projection, weekly price trends in the Bazaar.
- **1,158 Blender-baked icons**, a baked emblem and adaptive launcher icon; synthesised SFX and ambience (no music).

## Art pipeline
```
dart run tool/export_art_manifest.dart                       # what to render, from the content catalogs
blender -b -P art/blender/batch.py -- items --size 320 --samples 48
blender -b -P art/blender/batch.py -- units --size 320 --samples 48
blender -b -P art/blender/emblem.py -- 1024
blender -b -P art/blender/realms.py -- --size 320 --samples 64   # 16 realm dioramas
blender -b -P art/blender/wonders.py -- --size 384 --samples 40  # 24 wonders x 5 build states
python art/realms_pack.py                                    # realm + wonder WebPs
python art/finalize.py                                       # WebP icons, skill medallions, launcher icons
python art/audio/synth.py                                    # SFX + ambience
```

## Tech
Flutter (Dart) · Riverpod · Drift (SQLite) · google_mobile_ads · in_app_purchase

```
lib/core      math, RNG, calendar/seasons, theme, audio, save, monetization
lib/data      parametric content generators, Drift schema
lib/engine    tick loop, parallel slots, artisan graph, combat & battle orders, trade networks
lib/features  screens
art/          Blender + audio generation scripts (not shipped)
assets/       baked renders, fonts, sfx, brand
docs/         design spec and implementation plans
```

## Build
```
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter build apk --release        # test APK
flutter build appbundle --release  # Play Store AAB
```

Release signing: create `android/key.properties` (git-ignored) with `storeFile`, `storePassword`, `keyAlias`, `keyPassword`. Without it, release builds are debug-signed.

AdMob: test unit IDs are used until production IDs are set in `lib/core/monetization/ad_config.dart` and the `APPLICATION_ID` meta-data in `android/app/src/main/AndroidManifest.xml`.

© F7 Developer
