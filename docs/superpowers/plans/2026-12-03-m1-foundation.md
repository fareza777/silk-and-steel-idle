# Milestone 1 — Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A compiling, tested Flutter Android project with the core math, deterministic RNG, calendar/season engine, theme system and save system every later milestone builds on.

**Architecture:** Pure Dart core (`lib/core`) with no Flutter imports where possible so it is unit-testable and reusable by the offline simulator. Persistence via Drift with a single versioned save table. Riverpod providers wire core services into the widget tree.

**Tech Stack:** Flutter 3.44 / Dart 3.12, flutter_riverpod, drift + drift_flutter + build_runner, path_provider.

**Spec:** `docs/superpowers/specs/2026-12-03-silk-and-steel-design.md`

## Global Constraints
- App id `com.f7developer.silkandsteel`, Dart package `silk_and_steel`, Android only, portrait locked.
- Default language English; default theme "Parchment" (light); themes: Parchment, Obsidian Ledger, High-Contrast Ink, Cedar Sepia.
- Narrative text uses `TextAlign.justify`.
- XP curve: `XP(L) = Σ_{i=1}^{L-1} floor((i + 300·2^(i/7)) / 4)`, skill max level 160, mastery max level 120.
- Season rotates every 7 real days; `weekSeed = hash(year, isoWeek)`, `daySeed = hash(year, dayOfYear)`.
- Autosave every 30 s and on app pause; JSON export/import.
- No `TODO` placeholders; immutable models (`copyWith`).

## Review Focus
- XP lookup at exactly a level boundary (xp == threshold) must return the new level, and xp beyond Lv160 must clamp to 160 → test in Task 2.
- ISO week at year boundaries (e.g. 2026-12-31 is ISO week 53 of 2026; 2027-01-01 is week 53 of 2026) → test in Task 4.
- Season must be identical for every device for the same UTC instant (no local-timezone drift) → test in Task 4.
- Corrupt/foreign JSON on import must be rejected without overwriting the current save → test in Task 6.
- Save from an older version must migrate, not crash → test in Task 6.

---

### Task 1: Scaffold project, repo, lints

**Files:** Create via `flutter create`; modify `pubspec.yaml`, `analysis_options.yaml`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`; create `README.md`, `.gitignore` additions, `lib/main.dart`, `lib/app.dart`.

- [ ] `flutter create --org com.f7developer --project-name silk_and_steel --platforms android .`
- [ ] Add deps; set `minSdk 23`, portrait `screenOrientation` in manifest and `SystemChrome.setPreferredOrientations([portraitUp])` in `main`.
- [ ] `flutter analyze` → "No issues found!"; `git init`, commit `chore: scaffold Silk & Steel project`.

### Task 2: XP & mastery curves — `lib/core/math/xp_curve.dart`

**Produces:** `const int kMaxSkillLevel = 160; const int kMaxMasteryLevel = 120;` `int xpForLevel(int level)`, `int levelForXp(int xp, {int maxLevel = kMaxSkillLevel})`, `double progressToNext(int xp, {int maxLevel})`.

- [ ] Tests (`test/core/xp_curve_test.dart`): `xpForLevel(1)==0`, `xpForLevel(2)==83`, `xpForLevel(99)==13034431`, strictly increasing to 160; `levelForXp(83)==2`, `levelForXp(82)==1`, `levelForXp(1<<62)==160`, `levelForXp(xpForLevel(120), maxLevel:120)==120`.
- [ ] Implement with a lazily built table (binary search for `levelForXp`). Tests pass. Commit.

### Task 3: Deterministic RNG & hashing — `lib/core/rng/seeded_rng.dart`

**Produces:** `int hash32(List<int> parts)` (FNV-1a over 32-bit words + avalanche), `class SeededRng { SeededRng(int seed); int nextInt(int max); double nextDouble(); T pick<T>(List<T>); bool chance(double p); SeededRng fork(int salt); }` (mulberry32, all arithmetic masked to 32 bits).

- [ ] Tests: same seed ⇒ same 1,000-value sequence; different seeds differ; `nextInt(10)` always in `[0,10)` and every bucket hit in 10,000 draws; `hash32([2026, 49]) == hash32([2026, 49])` and `!= hash32([2026, 50])`.
- [ ] Implement; pass; commit.

### Task 4: Calendar & seasons — `lib/core/calendar/game_calendar.dart`

**Produces:** `enum Season { spring, summer, autumn, winter }`, `class CalendarStamp { int year; int isoWeek; int isoWeekYear; int dayOfYear; int weekSeed; int daySeed; Season season; int seasonDayIndex; }`, `CalendarStamp stampFor(DateTime instant)` (converts to UTC first). Season = `((daysSinceEpoch(2026-01-05 UTC Monday)) ~/ 7) % 4`.

- [ ] Tests: `stampFor(DateTime.utc(2026,12,31)).isoWeek==53`, `stampFor(DateTime.utc(2027,1,1)).isoWeekYear==2026`; same instant expressed in UTC+7 and UTC gives same stamp; season changes exactly every 7 days and cycles through all 4.
- [ ] Implement; pass; commit.

### Task 5: Theme system — `lib/core/theme/`

**Files:** `palettes.dart` (`enum ThemeChoice { parchment, obsidianLedger, highContrastInk, cedarSepia }`, `class CabinetPalette` with ink, paper, paperDeep, brass, brassDeep, lacquer, verdigris, danger, success fields), `app_theme.dart` (`ThemeData buildTheme(ThemeChoice)`), `typography.dart` (display serif + body sans from `assets/fonts`).

- [ ] Widget test: each `ThemeChoice` builds a `ThemeData` whose brightness matches (obsidian = dark, others light), and body text/background contrast ≥ 4.5:1.
- [ ] Download OFL fonts (Cormorant Garamond, Inter) into `assets/fonts`; implement; pass; commit.

### Task 6: Save system — `lib/data/db/`, `lib/core/save/`

**Produces:** Drift `AppDatabase` with table `SaveSlots(id int pk, version int, json text, updatedAt dateTime)`; `class SaveRepository { Future<void> write(Map<String,Object?> json); Future<Map<String,Object?>?> read(); String exportJson(); Future<ImportResult> importJson(String raw); }`; `const int kSaveVersion = 1;` `Map<String,Object?> migrate(Map<String,Object?> raw)`.

- [ ] Tests with `NativeDatabase.memory()`: write→read roundtrip; import of `"{"`, `"[]"`, and `{"version":999}` returns failure and leaves existing save intact; a `version:0` fixture migrates to `kSaveVersion`.
- [ ] Implement (writes in a transaction); `dart run build_runner build`; pass; commit.
