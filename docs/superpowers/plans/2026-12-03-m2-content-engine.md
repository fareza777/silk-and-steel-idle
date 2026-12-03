# Milestone 2 — Parametric Content Engine Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pure, seeded Dart generators that produce every catalog in the Goldprint with real, playable stats, plus a Drift content database the Compendium can query.

**Architecture:** `lib/data/content/` holds immutable model classes and one generator file per catalog. Curated vocabularies (real historical materials, crafts, place-name roots, faction unit names) live in `lib/data/content/lexicon/` — this is authored content, not placeholder. `buildGameContent()` assembles everything into one `GameContent` object (built once at start, < 300 ms). `ContentSeeder` writes it to Drift `ContentEntries` when the content hash changes.

**Tech Stack:** Dart, Drift.

**Spec:** `docs/superpowers/specs/2026-12-03-silk-and-steel-design.md` (counts from Goldprint §3).

## Global Constraints
- Same seed ⇒ byte-identical catalogs (no `DateTime.now`, no `Random()`; use `SeededRng`, master seed `0x51C5`).
- Ids are stable strings (`skill.highland_mining`, `item.ore.t03`, `zone.r01.patrol.07`) — saves reference them.
- No magic/myth/idol/charm/fortune vocabulary anywhere in generated text (test greps a banned-word list).
- Tiers 1–18; skill levels 1–160; mastery 1–120.

## Skill discovery split (ruling — see ledger)
- **Day 1 (32):** all 7 Harvest, all 7 Refining, all 7 Crafting, Apothecary & Field Medicine, Market Economics, Guild Archives & Research, Caravanserai Management, Deep-Sea Trawling & Pearl Diving, Hull & Mast Shipbuilding, Heavy Shield & Vanguard, Scimitar & Bladework, Polearms & Lancers, Composite Archery, Grand Command.
- **Layer 2 (11):** Land Caravan Logistics, Cartography & Surveying, Salvage & Reclaiming, Imperial Taxation & Ledger, Masonry & Fortification, Hydraulics & Qanat Irrigation, Siege & Mechanical Engineering, Road & Bridge Building, Wind & Water-Mill Automation, Metallurgy Lab, Sailmaking & Rigging.
- **Layer 3 (4):** Hydrography & Monsoon Navigation, Port & Drydock Management, Naval Convoy Logistics, Naval Broadside & Boarding Defense.
- **Layer 4 (1):** Siege Artillery.
- Layer 2 gate: Caravanserai Management Lv 25 + craft Reinforced Wagon + clear all four Realm-1 Pass Gauntlets.

## Review Focus
- A recipe whose input can never be obtained (dead end in the artisan graph) → `artisan_graph_test` asserts every input is produced by some gathering action or recipe of lower-or-equal tier.
- Two catalog entries sharing an id → uniqueness test across all catalogs.
- Generator output changing between runs or platforms → golden hash test of the serialised catalog.
- Enemy stats that make a zone unwinnable or trivial relative to its level band → monotonicity test (zone power strictly rises with zone level; each zone's enemies are within ±15% of the band's reference power).
- Banned vocabulary leaking into names → lexicon test.

---

### Task 1: Models + stats — `lib/data/content/models/*.dart`
Immutable classes: `SkillDef`, `SpecializationDef`, `ItemDef`, `ItemStack`, `GatherActionDef`, `RecipeDef`, `RealmDef`, `SettlementDef`, `ZoneDef`, `EnemyDef`, `AffixDef`, `DoctrineNodeDef`, `WonderDef`, `WonderStageDef`, `AchievementDef`, `WeeklyShiftDef`; enums `Pillar`(7), `SkillKind`{gathering, artisan, combat, logistics}, `ItemCategory`, `GearSlot`(18, Goldprint order), `Quality`{standard, fine, masterwork}, `Stat`, `ZoneType`{patrol, gauntlet, siege, defense, stronghold}, `CombatRole`{vanguard, skirmisher, polearm, archer, cavalry, siege, vessel}, `Faction`(7). Each has `toJson()`.
- Test: `GearSlot.values.length == 18`, `Pillar.values.length == 7`, `Faction.values.length == 7`.

### Task 2: Skills & specializations — `skills_catalog.dart`
`List<SkillDef> buildSkills()` — 48 skills with pillar, kind, layer per split above, 3 specializations each at Lv 50/100/150 with concrete bonuses.
- Tests: 48 skills; per-pillar counts 7,7,7,7,6,7,7; 144 specs; Day-1 count 32; unique ids.

### Task 3: Lexicon + items & recipes — `lexicon/*.dart`, `items_catalog.dart`
Raw resources (18 per gathering skill), refined goods (18 per refining skill), crafted families × 18 tiers × 3 qualities, components, trade goods, supplies. Gathering actions and recipes reference only items that exist.
- Tests: ≥ 8,000 items; ≥ 1,600 recipes (blueprints); every recipe input obtainable (artisan graph); every gear slot has items at every tier; unique ids.

### Task 4: Realms, settlements, zones — `world_catalog.dart`
16 realms (10 land, 6 sea, Goldprint names), 25 settlements each (400), 21 zones each (12 patrol, 4 gauntlet, 3 siege, 1 defense, 1 stronghold = 336), seasonal hazards per realm, regional resource exclusivity.
- Tests: counts; settlement names unique; zone level bands strictly increase by realm order.

### Task 5: Factions, enemies, affixes — `enemies_catalog.dart`
7 factions; 560 regular/veteran/elite units, 128 captains, 96 siege bosses/fortifications, 16 warlords with 4 sub-targets each; 32 affixes. Combat triangle encoded in `CombatRole` advantage table.
- Tests: per-faction counts (6×115 + 110 = 800), composition counts, 64 warlord modules, 32 affixes, power monotonicity per zone level.

### Task 6: Doctrine web, wonders, achievements, weekly shifts — `meta_catalog.dart`
650 doctrine nodes (connected graph from a root, 7 branches), 24 wonders × 25 stages with item costs drawn from ≥ 40 distinct skills, ≥ 750 achievements each with a permanent micro-bonus, ≥ 40 weekly shifts.
- Tests: counts; doctrine graph connected and acyclic in prerequisites; every wonder stage cost references existing items.

### Task 7: Assembly, determinism, Drift seeding — `game_content.dart`, `content_seeder.dart`
`GameContent buildGameContent()`; `String contentHash(GameContent)`; Drift table `ContentEntries(id pk, kind, name, tier, skillId, realmId, searchText, json)` (schema v2 migration); `ContentSeeder.ensureSeeded()`.
- Tests: two builds give equal hash; global id uniqueness; banned vocabulary; build time < 1 s; seeding writes all entries and is skipped when hash unchanged.
