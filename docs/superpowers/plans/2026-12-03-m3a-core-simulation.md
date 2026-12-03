# Milestone 3a — Core Simulation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A pure-Dart, deterministic engine that advances a player's state by any duration (online tick or 12 h offline) across up to 20 parallel slots of gathering and crafting, with levels, mastery, specializations, quality and an offline report.

**Architecture:** Immutable `PlayerState` (JSON round-trip, versioned through the M1 save codec). `BonusTable` aggregates every modifier source into `key → percent`. `SimulationEngine.advance(state, untilMs)` splits time into 60 s global chunks; within a chunk each slot is resolved in closed form, slots ordered by pillar (harvest → refining → crafting → …) so producers feed consumers. Chance effects use per-slot fractional carry accumulators instead of random rolls, so results are deterministic and independent of how often the app ticks.

**Tech Stack:** Dart only (no Flutter imports in `lib/engine`).

**Spec:** `docs/superpowers/specs/2026-12-03-silk-and-steel-design.md`

## Global Constraints
- 4 parallel slots at start, max 20.
- Offline cap 12 h base; +2 h per rewarded-ad token; hard max 24 h.
- Mastery 1–120 per action/recipe; mastery pool checkpoints at 10 / 25 / 50 / 95 %.
- Specializations auto-unlock at skill Lv 50 / 100 / 150.
- Recipe/action requires `level ≤ skill level` and (for exclusive resources) realm access.
- No `DateTime.now()` inside `lib/engine` — time is passed in.

## Review Focus
- Gathering-only state advanced as 3 h + 9 h must equal 12 h in one call (exact) → `engine_test`.
- A crafter whose inputs run out mid-window stops and reports why; it never drives the bank negative → `engine_test`.
- Clock going backwards (device time changed) must not lose or duplicate progress: negative duration is a no-op → `engine_test`.
- Offline beyond the cap is clamped, and the report states the clamp → `offline_test`.
- A save from before M3a (empty `data`) loads into a valid fresh `PlayerState` → `player_state_test`.

---

### Task 1: PlayerState + JSON — `lib/engine/state/player_state.dart`
`SlotState { index, kind (ActivityKind idle|gather|craft|combat|caravan|convoy), targetId?, progressMs, carry: Map<String,double>, stopReason? }`; `PlayerState { lastSimMs, silver, skillXp, masteryXp, masteryPool, bank, slots, unlockedSlots, counters, flags, rewardedOfflineTokens }` with `copyWith`, `toJson`, `PlayerState.fromJson` (tolerates missing keys), `PlayerState.fresh(nowMs)` (silver 250, 4 idle slots).
- Tests: fresh state has 4 slots and 250 silver; JSON round-trip equality; `fromJson({})` yields a fresh-equivalent state.

### Task 2: Bonuses — `lib/engine/bonuses.dart`
`BonusTable.compute(PlayerState, GameContent, {Season? season, List<String> shiftEffects})` → `double pct(String key)`; sources: unlocked specializations (`<bonusKey>.<skillKey>`), mastery pool checkpoints. Helpers `actionSpeedMultiplier`, `xpMultiplier`, `doubleChance`, `preserveChance`, `qualityOdds(masteryLevel)`.
- Tests: Lv 49 skill has no spec bonus, Lv 50 has +10% `speed`; speed multiplier combines skill + pillar + all.

### Task 3: Slot runner (gather + craft) — `lib/engine/runners.dart`
`SlotOutcome runGather(...)`, `SlotOutcome runCraft(...)` resolving a slot over `dtMs` in closed form, segmenting at level-ups; craft limited by inputs, applies preserve and quality carries.
- Tests: exact completions for a 3 s action over 30 s; double-chance carry yields exactly 10 extra over 100 completions at 10 %; craft stops with `stopReason: 'Out of Copper Ore'`.

### Task 4: Engine + offline — `lib/engine/simulation_engine.dart`, `lib/engine/offline.dart`
`AdvanceResult advance(PlayerState, int untilMs, GameContent)` with 60 s chunks and pillar ordering; `OfflineReport` (elapsed, simulated, clamped, xp per skill, levels gained, items delta, stopped slots). `startActivity(state, slot, kind, targetId)` validates level/realm/slot unlocked.
- Tests: Review Focus 1–4; gather feeding a craft slot in the same window produces bars.
