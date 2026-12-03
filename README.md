# Silk & Steel — Grand Caravan & Maritime Empire Idle

A portrait idle RPG for Android by **F7 Developer**: land Silk Road caravans, maritime spice convoys, artisan crafting, engineering and tactical siege — presented as *The Cartographer's Cabinet*, a merchant-prince's campaign table of carved miniature pieces, rendered in Blender.

## Principles
- Grounded history and craft only: no magic, mythology, idols, charms or fortune-telling.
- No faces on any figure; no musical audio (SFX and natural ambience only).
- Fair and halal economy: no gacha, no lootboxes, no chance-based purchases, no interest.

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
