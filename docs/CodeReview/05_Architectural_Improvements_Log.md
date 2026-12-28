# 05 — Phase 1 Architectural Improvements Log

**Date:** 2026-12-26  
**Project:** `forest-return/` (Godot `4.7.2`, `GL Compatibility`, `Jolt Physics`)  
**Source Audits:** `01_Playable_Characters_Review.md`, `02_Enemies_And_Bosses_Review.md`, `03_Tools_And_Tooling_Review.md`, `04_Core_Systems_And_Scenes_Review.md`

---

## 1. Summary of Architectural Refactors Completed

Every high-impact structural issue identified across the four Phase 1 reviews was addressed without breaking backwards compatibility or existing scenes:

### 1.1 Unified Headless Test Runner & Regression Suite (`03_` Issue #4)
- **Added `forest-return/tools/run_tests.py`:** Zero-dependency Python 3 parallel test runner (`--filter`, `--jobs`, `--timeout`, `--godot`, `--verbose`) discovering and executing all `tests/test_*.gd` `SceneTree` scripts with aggregated pass/fail summary and non-zero exit on failure.
- **Added `forest-return/tests/test_architectural_improvements.gd`:** Targeted regression test covering co-op hitbox isolation, priority-based `TimeScaleCoordinator`, generic `&"attack_barriers"` interception, `&"reflectable_projectiles"` + `reflect_from_slam()`, `SharedFx` / `BeamFx`, `PackPacing` resets, and `BossArenaController` polymorphism.
- **Fixed `forest-return/tools/make_symbol_font.py` & `assets/ui/fonts/ui_symbols.ttf`:** Added multi-contour glyph support and the missing `●` (`U+25CF`) and `○` (`U+25CB`) glyphs used by `audio_audit_panel.gd`, fixing `test_ui_symbols.gd`.

### 1.2 Co-op Safety, `Engine.time_scale` Ownership & Signal Binding (`01_` 5.3/5.6, `02_` 5.3, `03_` B.4)
- **Centralized `Engine.time_scale` via `TimeScaleCoordinator` (`forest-return/scripts/core/time_scale_coordinator.gd`):** Priority-based, keyed lock registry (`request(key, scale, priority)`, `release(key)`, `clear_all()`).
  - Migrated `PerformanceDirector` (`shader_warmup`, priority `100`), `SovereignVfxController` (`sovereign_slow_*`, priority `50`), and `CombatJuiceController` (`combat_juice_*`, priority `20`/`10`) so co-op players, boss slow-motion, and shader warmup never overwrite or strand `Engine.time_scale`.
- **Isolated `BoxShape3D_maul` Per Player Instance:** Enabled `resource_local_to_scene = true` on `BoxShape3D_maul` in `player_tank.tscn`, `player_sprout.tscn`, and `player_rose.tscn`, plus defensive shape duplication in `PlayerTank._ensure_local_maul_shape()` so same-form co-op players never mutate each other's weapon hitboxes in `fit_hitbox()`.
- **Fixed `RatServiceFlow` Bound-Callable Signal Check (`forest-return/scripts/rooms/hideout/rat_service_flow.gd`):** Replaced `is_connected(_on_interact)` + `connect(_on_interact.bind(player))` with a matched bound callable `var cb := _on_interact.bind(player); if not sig.is_connected(cb): sig.connect(cb)`.

### 1.3 Core Combat Dependency Inversion (`02_` 5.1/5.3, `04_` 5.3/5.4)
- **Decoupled `Hitbox3D` from `AegisBarrier` via `CombatDelivery` (`forest-return/scripts/combat/combat_delivery.gd`):**
  - `Hitbox3D._is_stopped_by_barrier()` now delegates to `CombatDelivery.is_stopped_by_barrier(...)`, which queries nodes in `&"attack_barriers"` calling `intercepts_hit(attacker, hurtbox, hit_data)` — zero import of `AegisBarrier` in `scripts/combat/`.
  - `AegisBarrier` implements `intercepts_hit(...)` while preserving `AegisBarrier.intercepts(...)` as a backwards-compatible wrapper.
- **Explicit `ProjectileReflector` Contract (`forest-return/scripts/combat/projectile_reflector.gd`):**
  - Replaced hardcoded 8-class checks, tree-wide parent child scans, and private `_`-field `get()`/`set()` mutations with group `ProjectileReflector.REFLECTABLE_GROUP` (`&"reflectable_projectiles"`) and explicit `reflect_from_slam(player, origin)` / `send_back(player, push)` methods across all 8 reflectable projectiles (`ThornSeedProjectile`, `WoodSplinterProjectile`, `CyanNeedleProjectile`, `HomingScrapMissile`, `ToxicDropletProjectile`, `PollenSeedOrbProjectile`, `SludgeGlobProjectile`, `ChollaBurrProjectile`).
- **Capability Flags on `EnemyStats` / `EnemyBase`:**
  - Added `is_boss`, `immune_to_root_bind`, and `audio_archetype_id` exports to `EnemyStats`, and `is_boss()` / `is_immune_to_root_bind()` methods to `EnemyBase` (overridden as `true` on `HarvesterBoss`, `ConduitCentipedeBoss`, `SovereignGlasshouseBoss`, and `OasisEngineBoss`).
  - Eliminated hardcoded boss class checks from `RootBindEffect`, `LotusTenderEnemy`, `DevToolsOverlay`, and `EnemyAudioController`.

### 1.4 Shared VFX Extraction & Power Decoupling (`01_` 5.4, `02_` 5.1, `03_` B.2/B.3, `04_` 5.3)
- **Extracted `SharedFx` (`forest-return/scripts/vfx/shared_fx.gd`):** Moved all generic one-shot particle/shockwave/telegraph/lane/puddle/column/slash/arc primitives out of Boss 2's `CentipedeFx`. `CentipedeFx` now `extends SharedFx` for 100% backwards compatibility while `PlayerPowers`, `RewardPod`, `BramblePatch`, and `RatServiceFlow` depend directly on `SharedFx`.
- **Extracted `BeamFx` (`forest-return/scripts/vfx/beam_fx.gd`):** Moved shared rail/floor shaders and `strip_mesh()` out of Floor 2's `ThornRailSight`, eliminating Floor 3's `LightPainter` dependency on Floor 2 enemy scripts.
- **Decoupled `PlayerPowers` & `PlayerTank`:**
  - Added `PlayerTank.refund_special_cooldown(seconds) -> bool` so `PlayerPowers` no longer mutates private `player._special_cooldown_remaining`.
  - Created dedicated `forest-return/resources/powers/slick_step_puddle.tres` so `PlayerPowers` no longer preloads Floor 1 enemy `mulch_spitter_lob.tres`.
  - Routed `PlayerTank._use_second_life()` VFX through `emit_vfx_event(&"second_life_revive", ...)` handled by `CombatJuiceController`.

### 1.5 Polymorphic Boss Arenas, Unified Scene Transitions & Tooling Hygiene (`02_` 5.3, `03_` A.1–A.5, `04_` 5.1/5.2/5.5)
- **Introduced `BossArenaController` (`forest-return/scripts/rooms/boss_arena_controller.gd`):**
  - All 4 boss arena controllers (`HarvesterBossArenaController`, `ConduitCentipedeArenaController`, `SovereignGlasshouseArenaController`, `OasisEngineArenaController`) now extend `BossArenaController`, exposing uniform `boss_fight_started` / `boss_fight_completed` signals, HUD binding, titles, prompts, and `PerformanceDirector`-routed `_transition_to_scene()`.
  - Simplified `GameUIController` (`-103/+28` lines), removing 4 duplicated boss fields and 8 duplicated handlers and fixing missing parent-fallback detection for Floors 3–4.
- **Standardized Scene Transitions:** Routed `RoomRunManager._on_door_chosen()` (boss transition), all 4 `BossArenaController` exits, and all `DevToolsOverlay` scene jumps through `PerformanceDirector.change_scene(...)` (with headless fallback).
- **Removed Floor-Specific Hardcoding in `RoomRunManager`:**
  - Added `FloorRoomPool.resets_run_state` (enabled on `floor1_room_pool.tres`) instead of checking `get_floor_code() == "FL-01"`.
  - Replaced `current_room_instance is Floor1Room` downcasting with duck-typed `on_wave_started()` hook implemented on `Floor1Room`.
- **Preloaded Sub-Actors & Fixed Audio/Export Tooling:**
  - Preloaded `sovereign_tendril.tscn` on `SovereignGlasshouseBoss` to eliminate mid-fight runtime `load()` hitches.
  - Updated `EnemyAudioController._detect_archetype()` to prefer `EnemyStats.audio_archetype_id` before substring scanning.
  - Updated `AudioMonitor._walk_audio_dir()` to recognize `.wav.import` entries for export parity with `AudioTestLab`.
  - Wired `floor4_room_pool.tres` into `scenes/test/enemy_test_arena.tscn`.
  - Updated `export_presets.cfg` `exclude_filter` across all 4 export presets to exclude `tests/*,tools/*,scenes/test/*,scripts/test/*,resources/test/*`.

### 1.6 Scoped Enemy Pack Pacing & Centralized Run Resets (`02_` 5.3, `03_` B.1, `04_` 5.6)
- **Introduced `PackPacing` (`forest-return/scripts/enemies/components/pack_pacing.gd`):** Replaced scattered `static var _last_*_frame` counters across all 11 enemy/AI scripts (`BioVatSentinelEnemy`, `ChollaBurrEnemy`, `CompactorAIController`, `CrateDropperAIController`, `JunkHermitAIController`, `MirrorLilyAIController`, `ScrapMagpieAIController`, `ThumperPylonAIController`, `TumbleDroneEnemy`, `ValveMonkAIController`, `WeedWackerAIController`) with a single resettable registry.
- **Centralized Reset:** Wired `PackPacing.reset()` into `RoomRunManager.load_room()` and both `PackPacing.reset()` + `ClingingBurrs.reset_hints()` into `RunPowers.start_new_run()`.

---

## 2. Verification Results

- **Godot Class Cache & Import Check:** `godot.exe --headless --import` succeeded cleanly with all new global classes (`TimeScaleCoordinator`, `CombatDelivery`, `SharedFx`, `BeamFx`, `BossArenaController`, `PackPacing`) registered.
- **Full Headless Test Suite (`python tools/run_tests.py --jobs 6`):**
  - **70 / 71 tests PASSED** (including `test_architectural_improvements.gd`, `test_ui_symbols.gd`, all 4 player form tests, all 4 boss tests, `test_aegis_canister.gd`, `test_run_powers.gd`, `test_rat_services.gd`, `test_game_ui.gd`, `test_dev_tools.gd`, `test_local_coop.gd`, and all floor 1–4 room/enemy tests).
  - **1 pre-existing failure (untouched code):** `test_magnet_wench.gd` (`"The tripod stays put while the winch turns"` — pre-existing `Skeleton3D` base-bone rotation assertion in `MagnetWench`, unrelated to this refactor).

---

## 3. Phase 2A & 2B Architectural Refactors Completed

### 3.1 Phase 2A — UI, HUD, Theme & Mobile Controls (`06_UI_And_HUD_Review.md`)
- **Public Cooldown API & Form Portraits:** Added `PlayerTank.get_special_cooldown_remaining()` (migrated `HudScreen` and `MobileControlsOverlay` off private `_special_cooldown_remaining`) and centralized `PlayerForms.PORTRAITS` / `PlayerForms.portrait_id()` (migrated `HudScreen`, `StoryCast`, and aliased `FormSelectButton.PORTRAITS`).
- **Decoupled `HudScreen` from Concrete Bosses:** Added generic `HudScreen.bind_boss_guard(...)` and removed `bind_centipede`, `bind_sovereign`, and `bind_oasis`; `ConduitCentipedeArenaController`, `SovereignGlasshouseArenaController`, and `OasisEngineArenaController` now bind directly via `bind_boss()` + `bind_boss_guard()`.
- **Unified Mobile Settings & Fixed Icon/Screen Edge Cases:**
  - Moved `mobile_controls/button_scale` persistence into `GameSettings` (`user://settings.cfg`) with one-time migration from legacy `user://temp_config.cfg`.
  - Updated `MobileControlsOverlay.bind_player()` to apply weapon icon consistently to `btn_heavy` as well as `btn_attack`.
  - Guarded `RatTradeScreen.show_deals()` against empty `deals`, scoped `StoryScreen._unhandled_input()` `set_input_as_handled()` to handled actions only, and added `FLOOR_4_FALSE_DESERT` to `UITokens.FloorTheme`.

### 3.2 Phase 2B — Hub, Intro, Story, NPC & Rat Allies (`07_Hub_Intro_Story_And_Allies_Review.md`)
- **Unified Safe Persistence (`SafeConfig` in `forest-return/scripts/core/safe_config.gd`):** Extracted atomic `.tmp` save, `.broken` quarantine, and headless-script test isolation used by both `HubGarden` and `StoryState`.
- **Shared 3D Sign Helper (`WorldSign3D` in `forest-return/scripts/rooms/world_sign_3d.gd`):** Extracted billboard icon/label builders out of `RewardPod` (forwarding `RewardPod.make_icon`/`make_label`) and migrated `HubSpot` and `RatNpc` to `WorldSign3D`.
- **Hardened Intro/Cutscene Lifecycle & Floor 4 Story Support:**
  - Updated `HubTravel.go()` to use `TimeScaleCoordinator.clear_all()` and null-safe `PerformanceDirector` lookup.
  - Connected `finished.connect(sound.queue_free)` on one-shot `AudioStreamPlayer`s in `IntroArrival._sound()`, `RescueRun._clunk()`, and `SeedFilm._sound()`.
  - Added `oasis_engine` to `StoryCast.INFO`, added `oasis_engine,FL-04` to `StoryBeat.about`, and updated `StoryDirector.on_room_loaded()` to respect `FloorRoomPool.resets_run_state`.

### 3.3 Phase 2A & 2B Verification
- `godot.exe --headless --import`: Passed cleanly (`SafeConfig`, `WorldSign3D`, and all edited global classes registered).
- Targeted regression suite (19 tests via `tools/run_tests.py --jobs 6`): **19 / 19 PASSED (0 failed)** in `85.18s` (`test_architectural_improvements`, `test_game_ui`, `test_ui_screens`, `test_ui_symbols`, `test_mobile_controls`, `test_mobile_rats`, `test_hub_garden`, `test_intro`, `test_rescue`, `test_seed_film`, `test_story`, `test_rat_services`, `test_rat_allies`, `test_rat_hideout`, `test_local_coop`, `test_base_level_flow`, `test_harvester_arena`, `test_conduit_centipede_boss`, `test_sovereign_glasshouse`).

---

## 4. Phase 2C & 2D Architectural Refactors Completed

### 4.1 Phase 2C — Environment Mechanics & Audio Pipeline (`08_Environment_And_Audio_Review.md`)
- **Hardened Environment Timers & Preloaded Spill Resource:**
  - Replaced unguarded `get_tree().create_timer()` calls in `CrusherPit._crush()` and `PressureVent._settle()` with node-bound `create_tween().tween_interval(...)` so room unloads never fire callbacks on freed nodes.
  - Replaced runtime `load("res://resources/enemies/mulch_spitter/mulch_spitter_lob.tres")` in `BreakableProp` with preloaded `SPILL_DATA` (`res://resources/powers/slick_step_puddle.tres`), connected `finished.connect(player.queue_free)` in `BreakableProp._play()`, and migrated all 9 environment scripts (`BreakableProp`, `CrusherPit`, `PressureVent`, `NoonCycle`, `ShadeCover`, `Floor1Room`–`Floor4Room`) from `CentipedeFx` to `SharedFx`.
- **Extracted `AudioUtil` & Gated `AudioMonitor`:**
  - Created `forest-return/scripts/audio/audio_util.gd` (`AudioUtil.ensure_wav_loop()`) and replaced the 4x duplicated `AudioStreamWAV` `LOOP_FORWARD` + `loop_end` blocks in `RoomAudioDirector`, `EnemyAudioController`, `MotherTree`, and `CombatJuiceController`.
  - Gated `AudioMonitor` per-frame `SceneTree` polling behind debug/editor/headless checks (`enabled` export) so release exports incur zero polling overhead.

### 4.2 Phase 2D — Root Documentation Sync (`09_Generator_Kits_And_Docs_Drift_Review.md`)
- Updated root `README.md` dashboard and folder map to match disk reality (`343 / 343` SA3-upgraded WAVs, Floor 4 + B4 Oasis Engine, 35 root docs, `CodeReview/`, `ClaudeModels/`, `tools/run_tests.py`, 71 headless tests).
- Updated `ImplementedCharactersList.md` to include `P0` (`PlayerSprout`) and corrected the total roster count (`38` implemented).

### 4.3 Phase 2C & 2D Verification
- `godot.exe --headless --import`: Passed cleanly (`AudioUtil` and all edited classes registered).
- Targeted regression suite (11 tests via `tools/run_tests.py --jobs 6`): **11 / 11 PASSED (0 failed)** in `66.46s` (`test_architectural_improvements`, `test_audio_monitor`, `test_audio_test_lab`, `test_floor1_rooms`, `test_floor2_rooms`, `test_floor3_rooms`, `test_floor4_rooms`, `test_hub_garden`, `test_noon`, `test_plant_experiments`, `test_valve_monk`).
