# UI Overhaul — Baked Game Skin, Animated Activities, Battle Stage

User feedback (2026-12-03): the Material-styled shell "looks like a 1999 tools APK". Overhaul everything to premium idle-game quality (bar: Melvor Idle 2 on Steam, top Play idle games). **All backgrounds, panels, text boxes, buttons, frames are baked in Blender.** **Every skill activity and battle must show moving animation over a living background.**

## Deliverables
1. **UI kit (Blender, `art/blender/ui_kit.py` → `assets/ui/`)**: desk background (light + dark), parchment panel and leather panel (9-slice), walnut top beam, lacquer / brass / dim buttons (9-slice), icon well, progress track + fill (9-slice), leather tab (active/inactive), nav medallion (active/inactive), ornamental divider, level badge, drawer panel. Slice insets recorded in `assets/ui/ui_kit.json`.
2. **Activity scenes (Blender, `art/blender/scenes.py` → `assets/scenes/<scene>.webp`, animated WebP loops)**: mine, quarry, forest, fields, water, forge, furnace, vats, bench, loom, windmill, voyage, caravan, market, battle_land, battle_sea. Skill → scene map in `lib/features/skin/scene_map.dart`.
3. **Flutter skin (`lib/features/skin/`)**: `CabinetBackdrop` (baked bg + lamp flicker + dust motes), `ParchmentPanel`, `SkinButton`, `IconWell`, `ProgressTube`, `LeatherTabs`, `NavMedallion`, `Ornament`, `LevelBadge`, `ActivityStage` (animated scene + particles + floating gains), `BattleStage` (tokens, lunges, hits, damage numbers, HP bars).
4. **Shell redesign**: walnut top beam (silver, season, slots), bottom brass-medallion nav (Desk · Skills · Bank · Atlas · Force), leather drawer for everything else; Skills hub grid of plaques by pillar tabs.
5. **Restyle every screen** with the skin; no stock Material cards/buttons/chips visible.
6. Build APK, verify on emulator (adtest; restore `wm size 1920x1080` afterwards), send screenshots.

## Status
- [x] 1 UI kit (art/blender/ui_kit.py, art/ui_pack.py)
- [x] 2 scenes: art/blender/scenes.py — all 16 authored and baked (assets/scenes, ~2.4 MB); exteriors relit (Standard view, exposure −0.8), mine rebuilt as adit; re-bake via `blender -b -P art/blender/scenes.py -- --frames 32 --samples 24` then `python art/scenes_pack.py`
- [x] 3 skin widgets (lib/features/skin/)
- [x] 4 shell (top beam, bottom nav, leather drawer, backdrop)
- [x] 5 screens: desk, skills hub, skill, bank, onboarding redesigned; others inherit skin via LedgerCard/ProgressRail/BrassRule + themed buttons; settings/about/compendium framed
- [x] 6 verified on emulator (release APK): desk, skill, skills hub, bank, force battle, atlas, realm, drawer. Fixes found there: 9-slice min size for short panels, tube fill slice scale, banner space reserved up front (no nav jump → no accidental ad taps), drawer baked icons + parchment text, realm cards show faction captains.
