# Forest Return — Whole-Codebase Architectural Review Plan & Coverage Tracker

**Repository Root:** `c:\Users\Albert\Documents\Projetos\ForestReturnPhoenixPlanning\`  
**Primary Runtime Project:** `forest-return/` (Godot `4.7.2`, `GL Compatibility`, `Jolt Physics`, Desktop / Web / Android)  
**Review Mode:** Read-only, architecture-level structural review (module, scene, autoload, and resource boundaries — not line-by-line review).  
**Last Verified Against Disk:** 2026-12-26

---

## 1. Phase Summary & Progress Rollup

This directory (`CodeReview/`) holds the master review plan, coverage tracking matrix, and structural review documents for the entire workspace. Phase 1 prioritizes the core gameplay loop and the systems/tooling directly wired into it; Phases 2 and 3 track every remaining subsystem, asset pipeline, design bible, and archive folder so nothing in the repository falls out of scope.

| Phase | Focus Area | Status | Deliverable / Target Queue |
| :--- | :--- | :--- | :--- |
| **Phase 1A** | **Playable Characters** (all 4 forms, form swapping, state machines, shared components, resources, player VFX/juice hooks) | **Reviewed** | [`01_Playable_Characters_Review.md`](01_Playable_Characters_Review.md) |
| **Phase 1B** | **Enemies & Bosses** (base enemy architecture, Floor 1–4 AI patterns, 33 enemy/boss subdirs, boss arenas, enemy VFX) | **Reviewed** | [`02_Enemies_And_Bosses_Review.md`](02_Enemies_And_Bosses_Review.md) |
| **Phase 1C** | **Tools & Tooling** (repo/engine/QA/build tooling vs. in-game power/charm/rat-hideout build tooling, test harness) | **Reviewed** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| **Phase 1D** | **Core Systems & Connecting Scenes** (autoloads, combat primitives, room/floor progression loop, camera, co-op spawning, playtest entrypoint, `GameUIController` boundary) | **Reviewed** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) |
| **Phase 1 Fixes** | **Phase 1 Architectural Improvements** (test runner, `TimeScaleCoordinator`, `CombatDelivery`, `ProjectileReflector`, `SharedFx`, `BeamFx`, `BossArenaController`, `PackPacing`) | **Completed & Verified (70/71)** | [`05_Architectural_Improvements_Log.md`](05_Architectural_Improvements_Log.md) |
| **Phase 2A** | **UI, HUD, Theme & Mobile Controls** (`scripts/ui/*`, `scenes/ui/*`, `resources/ui/*`, `DESIGN.md`) | **Reviewed** | [`06_UI_And_HUD_Review.md`](06_UI_And_HUD_Review.md) |
| **Phase 2B** | **Hub, Intro, Story, NPC & Rat Allies** (`scripts/{hub,intro,story,npc,allies}`, `scenes/{hub,intro,npc,allies}`, `resources/{intro,story,allies}`) | **Reviewed** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| **Phase 2C** | **Environment Mechanics & Audio Pipeline** (`scripts/{environment,audio}`, `scenes/environment/*`, `assets/audio/*`, `default_bus_layout.tres`) | **Reviewed** | [`08_Environment_And_Audio_Review.md`](08_Environment_And_Audio_Review.md) |
| **Phase 2D** | **Generator Kits & Doc-vs-Code Drift Audit** (`ClaudeModels/Source/*`, 35 root `*.md` bibles/trackers) | **Reviewed** | [`09_Generator_Kits_And_Docs_Drift_Review.md`](09_Generator_Kits_And_Docs_Drift_Review.md) |
| **Phase 3** | **Assets, 3D Source Models, Reference Media & Repo Hygiene** (`forest-return/assets/*`, `Models/`, `AudioBackup_Old/`, `EnemiesReference/`, `GameIntroductionConcept/`, `mobile-controls-1/`, `.agents/`, `Claude Setup.exe`) | **Reviewed** | [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |

---

## 2. Review Methodology (Architecture-Level, Not Line-by-Line)

Every completed review in `CodeReview/` (`01_`–`04_`) evaluates the codebase at module, scene-tree, autoload, and `.tres` resource boundaries rather than performing line-by-line stylistic nitpicks:

1. **Scope & Verified Inventory:** Exact directories, `.gd` scripts, `.tscn` scenes, and `.tres` resources verified directly on disk.
2. **Architectural Structure & Scene/Script Boundaries:** Inheritance hierarchies, composition contracts, state machine layout, and required child-node names/types.
3. **Key Components:** Verified `class_name` declarations, autoload singletons, scene entrypoints, and resource schemas.
4. **Cross-Module Dependencies & Data/Signal Flow:** Caller/callee relationships, signal wiring, scene-tree lookups, and static/global state flows.
5. **High-Level Issues, Coupling Smells & Architectural Risks:** Concrete structural risks (e.g., fragile base-class assumptions, reverse dependencies from core combat into enemy/UI code, static mutable globals, mixed scene-transition paths) backed by exact paths and symbols.
6. **Follow-Up Recommendations (Architectural Only):** Refactoring boundaries and decoupling options to guide future milestones without modifying runtime code during the audit.

---

## 3. Reviewed in Phase 1 — Core Gameplay & Connecting Systems

The four Phase 1 review documents are complete and cover the playable loop end to end:

- **[`01_Playable_Characters_Review.md`](01_Playable_Characters_Review.md)** — Covers `scripts/player/` (28 `.gd`), `scenes/player/` (4 `.tscn`), `resources/player/` (27 `.tres`), and player VFX/juice controllers under `scripts/vfx/combat_juice_controller.gd` + `scripts/vfx/{rose,sprout,stalker,tank}/`. Examines `PlayerTank`-as-base inheritance, `PlayerForms` runtime placeholder swapping, hybrid Tank/form state machines, and cross-domain reuse of `EnemyAnimationController` and `HitFlashController`.
- **[`02_Enemies_And_Bosses_Review.md`](02_Enemies_And_Bosses_Review.md)** — Covers `scripts/enemies/` (485 `.gd` across `enemy_base.gd`, `components/`, `resources/`, `state_machine/`, `conservatory/`, `false_desert/`, and all 33 enemy/boss subdirectories), `scenes/enemies/` (34 `.tscn`), `resources/enemies/` (69 `.tres`), and boss/trail VFX under `scripts/vfx/floor_ribbon_trail.gd` + `scripts/vfx/{centipede,harvester,sovereign}/`. Examines the Floor 1–2 `*AIController` + FSM architecture vs. Floor 3–4 direct state-driven enemies, Bosses B1–B3 (`HarvesterBoss`, `ConduitCentipedeBoss`, `SovereignGlasshouseBoss`), and cross-boundary coupling (`Hitbox3D` -> `AegisBarrier`, `EnemyTargetSensor` -> `PlayerTank`, static enemy state).
- **[`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md)** — Explicitly separates **Category A (Repo, Engine, QA & Build Tooling)**—`addons/smaller_textures/`, `tools/` (`make_symbol_font.py`, `record_shader_warmup.gd`), `export_presets.cfg`, `package_itchio_builds.bat`, `builds/`, `scripts/test/` (5 `.gd`), `scenes/test/` (10 `.tscn`), `resources/test/default_enemy_test_catalog.tres`, `resources/vfx/shader_warmup_set.tres`, debug overlays (`DevToolsOverlay`, `PowerTestPanel`, `AudioAuditPanel`, `StoryPanel`), and the 69 standalone `tests/test_*.gd` `SceneTree` scripts—from **Category B (In-Game Progression & Build Tooling)**—`scripts/powers/` (10 `.gd`), `resources/powers/` (16 `.tres`), and `scripts/rooms/hideout/` (`rat_deal.gd`, `rat_service_flow.gd`).
- **[`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md)** — Covers `project.godot` autoloads (`PerformanceDirector`, `CoopSessionManager`, `AudioMonitor`), `scripts/core/` (7 `.gd`), `scripts/camera/` (1 `.gd`), `scripts/combat/` (28 `.gd`), `scripts/rooms/` (17 non-hideout `.gd`, plus boundary integration with `RatServiceFlow`), `resources/rooms/` (33 `.tres`), `scenes/rooms/` (39 `.tscn`), `scenes/combat/` (4 `.tscn`), `scripts/temp_playtest/` & `scenes/temp_playtest/playtest_main_menu.tscn`, and boundary hosting of `scripts/ui/game_ui_controller.gd` and `scripts/ui/coop_disconnect_overlay.gd`.

---

## 4. Whole-Codebase Inventory & Coverage Tracking Matrix

### 4.1 Repository Root (`c:\Users\Albert\Documents\Projetos\ForestReturnPhoenixPlanning\`)

Every top-level folder and root file category present on disk is tracked below:

| Root Entry / Category | Verified Contents & Scale on Disk | Role in Project | Review Status | Target Phase / Doc |
| :--- | :--- | :--- | :--- | :--- |
| `forest-return/` | Godot 4.7.2 project (`project.godot`, 8 root dirs; see Sections 4.2–4.4) | Main game codebase, scenes, resources, tests, and imported assets | **Partially Reviewed (Phase 1 Core Complete)** | Phase 1 (`01_`–`04_`) + Phase 2/3 |
| `.agents/` | 2 files (`0.02 MB`) under `.agents/skills/godot-gdscript-patterns/` (`SKILL.md`, `resources/`) | Local GDScript coding-pattern skill reference for dev/agent tooling | **Reviewed (Phase 3)** | [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |
| `AudioBackup_Old/` | 392 files (`10.27 MB`) across `ambience/`, `bosses/`, `enemies_f1/`, `enemies_f2/`, `enemies_f3/`, `hub/`, `player/`, `shared/`, `ui/` | Pre-rebuild WAV audio archive kept outside Godot | **Reviewed (Phase 3)** | [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |
| `ClaudeModels/` | 679 files (`758.01 MB`) across `Backup_Original/`, `F1_Rooms/`–`F4_Rooms/`, `Hub/`, `Previews/`, and `Source/` (`__pycache__` + 24 generator kits incl. `b4_kit` & `ui_kit/build_theme.gd`) | Procedural Blender `.blend`/`.glb` exports and Python/GDScript generator kits | **Reviewed (Phase 2D & 3)** | [`09_Generator_Kits_And_Docs_Drift_Review.md`](09_Generator_Kits_And_Docs_Drift_Review.md) & [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |
| `EnemiesReference/` | 21 files (`8.55 MB`) (reference sheets, `TreeHouse.png`, `TreeHouse2.png`) | Visual concept reference for enemies and structures | **Reviewed (Phase 3)** | [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |
| `GameIntroductionConcept/` | 4 files (`5.04 MB`) (`Intro.md`, `CleanRobot.jpeg`, `FirstCharacter.jpeg`, `FirstUnlockCharacter.jpeg`) | Early intro sequence concepts and character reference art | **Reviewed (Phase 3)** | [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |
| `Models/` | 222 files (`71.66 MB`) across `Environment/` (`BaseHub/`, `Floor1/`, `Floor1_RatHideout/`, `Floor2/`), `Previews/`, and root `.blend` character/enemy rigs | Source Blender 3D models & environment kits | **Reviewed (Phase 3)** | [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |
| `mobile-controls-1/` | 1,435 files (`3.25 MB`) across `Sprites/`, `Spritesheets/`, `Vector/`, `License.txt`, `Preview.png`, `Sample.png` | Upstream Kenney mobile controls asset pack (subset imported into `forest-return/assets/third_party/kenney_mobile_controls/`) | **Reviewed (Phase 3)** | [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |
| Root `*.md` (35 files) | 35 design bibles, checklists, asset lists, and trackers (including `Floor4_BossSoundList.md`) | Design specification & historical production trackers | **Reviewed (Phase 2D)** | [`09_Generator_Kits_And_Docs_Drift_Review.md`](09_Generator_Kits_And_Docs_Drift_Review.md) |
| `Claude Setup.exe` | 1 binary (`7.85 MB`) | Standalone Windows installer binary at repo root (hygiene removal candidate) | **Reviewed (Phase 3)** | [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |

<details>
<summary>Verified list of all 34 root <code>*.md</code> planning, bible, and tracker files (Queued for Phase 2D drift audit)</summary>

- **Overview & Trackers (4):** `README.md`, `ideia.md`, `charactersIdeias.md`, `todolist.md`
- **Player Bibles (3):** `PlayerTankBible.md`, `PlayerBriarRoseBible.md`, `PlayerBambooStalkerBible.md`
- **Enemy Docs & Briefs (8):** `EnemyAnimationList.md`, `EnemyArtAndCombatBible.md`, `EnemyCombatAndAnimationGuide.md`, `EnemyImprovementsAndNewEnemies.md`, `EnemyModelingQueue.md`, `NewEnemyProposalsAndCombos.md`, `ArtistTest_Enemy04_ScrapIsopod_ArtBrief.md`, `ImplementedCharactersList.md`
- **Floor, Room & Hub Guides (10):** `BaseLevel_RatVillage_AssetList.md`, `Floor1_EnvironmentAnimationList.md`, `Floor1_LevelDesignAndAssetUsageGuide.md`, `Floor1_RatHideout_AssetPlan.md`, `Floor1_Trashbin_AssetBible.md`, `Floor2_Hydroponics_AssetBible.md`, `Floor3_Conservatory_AssetBible.md`, `Floor4_FalseDesert_AssetBible.md`, `HubGardenGuide.md`, `RatRoomsGuide.md`
- **Systems, Narrative & UI Guides (6):** `IntroGuide.md`, `PowersAndRewardsGuide.md`, `RatAlliesGuide.md`, `StoryGuide.md`, `UIAndHUDElementCatalog.md`, `VFXAndGameJuiceGuide.md`
- **Audio Guides & Checklists (3):** `MasterAudioAndSFXBible.md`, `ImplementedAudiosList.md`, `SA3AudioUpgradeChecklist.md`
- *(Total verified on disk: 4 + 3 + 8 + 10 + 6 + 3 = 34 `*.md` files.)*

</details>

---

### 4.2 `forest-return/` Root Configuration, Build & Design Files

| File | Verified Purpose | Phase 1 Status | Reference |
| :--- | :--- | :--- | :--- |
| `forest-return/project.godot` | Main scene (`res://scenes/temp_playtest/playtest_main_menu.tscn`), Godot `4.7` `GL Compatibility`, `Jolt Physics`, D3D12/ETC2+ASTC, 3 autoloads (`PerformanceDirector`, `CoopSessionManager`, `AudioMonitor`), enabled plugin (`res://addons/smaller_textures/plugin.cfg`), 8 input actions, 9 named 3D physics layers | **Reviewed** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) |
| `forest-return/export_presets.cfg` | Export presets for Desktop, Web, and Android targets | **Reviewed** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `forest-return/package_itchio_builds.bat` | Packaging & APK debug-signing script for Windows/Linux/Web/Android builds (enforces 200 MB Web `.pck` cap) | **Reviewed** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `forest-return/default_bus_layout.tres` | Master/bus audio routing configuration (8 buses, `-0.5 dB` Master limiter) | **Reviewed (Phase 2C)** | [`08_Environment_And_Audio_Review.md`](08_Environment_And_Audio_Review.md) |
| `forest-return/DESIGN.md` | UI/HUD design system spec (`InkPlate`, `UITokens`, `forest_return_theme.tres`, referencing `ClaudeModels/Source/ui_kit/build_theme.gd`) | **Reviewed (Phase 2A)** | [`06_UI_And_HUD_Review.md`](06_UI_And_HUD_Review.md) |
| `forest-return/.editorconfig`, `.gitattributes`, `.gitignore`, `icon.svg`, `icon.svg.import` | Repo formatting, LFS/line-ending, ignore rules, project icon, and Godot `.import` sidecar | **Accounted** | Checked as baseline project metadata |

---

### 4.3 `forest-return/` First-Level Directories

| Directory | Verified Scale on Disk | Coverage Status | Review Doc / Phase |
| :--- | :--- | :--- | :--- |
| `addons/` | 1 plugin: `smaller_textures/` (`plugin.cfg`, `plugin.gd`, `texture_exporter.gd`) | **Reviewed (Phase 1)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `tools/` | 2 offline/CLI scripts: `make_symbol_font.py`, `record_shader_warmup.gd` | **Reviewed (Phase 1)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `tests/` | 69 standalone `test_*.gd` headless `SceneTree` scripts | **Reviewed (Phase 1 — Harness & Coverage)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `builds/` | `.gdignore` + 5 target output folders: `android/`, `itchio/`, `linux/`, `web/`, `windows/` | **Reviewed (Phase 1 — Build Pipeline Target)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `scripts/` | 18 subdirectories (`allies`, `audio`, `camera`, `combat`, `core`, `enemies`, `environment`, `hub`, `intro`, `npc`, `player`, `powers`, `rooms`, `story`, `temp_playtest`, `test`, `ui`, `vfx`) — 674 `.gd` files | **Split: Core Reviewed (Phase 1); Remaining Queued (Phase 2)** | See Section 4.4 |
| `scenes/` | 12 subdirectories (`allies`, `combat`, `enemies`, `environment`, `hub`, `intro`, `npc`, `player`, `rooms`, `temp_playtest`, `test`, `ui`) — 159 `.tscn` files | **Split: Core Reviewed (Phase 1); Remaining Queued (Phase 2)** | See Section 4.4 |
| `resources/` | 10 subdirectories (`allies`, `enemies`, `intro`, `player`, `powers`, `rooms`, `story`, `test`, `ui`, `vfx`) — 182 `.tres` + 3 UI helper/shader files (`ink_plate.gd`, `ui_tokens.gd`, `sap_gauge.gdshader`) | **Split: Core Reviewed (Phase 1); Remaining Queued (Phase 2)** | See Section 4.4 |
| `assets/` | 9 subdirectories (`allies/rats/`, `audio/` [11 subdirs], `enemies/` [34 subdirs], `environment/` [8 subdirs], `npc/cleanup_robot/`, `player/` [4 subdirs], `third_party/kenney_mobile_controls/`, `ui/` [`fonts/`, `portraits/`], `vfx/` [7 subdirs]) — `711.54 MB` | **Reviewed (Phase 2C & 3)** | [`08_Environment_And_Audio_Review.md`](08_Environment_And_Audio_Review.md) & [`10_Assets_Models_And_Archive_Audit.md`](10_Assets_Models_And_Archive_Audit.md) |

> **Excluded from Code Review Scope:** `forest-return/.git/` (VCS metadata) and `forest-return/.godot/` (Godot editor/import cache) are excluded from the architectural review scope.

---

### 4.4 Granular Coverage Matrix: `scripts/*`, `scenes/*`, and `resources/*`

Every subdirectory under `scripts/`, `scenes/`, and `resources/` is listed below with its verified file counts and review status.

#### A. `scripts/*` (18 Subdirectories)

| Subdirectory | Sub-Folders / Key Contents | `.gd` Count | Status | Phase / Review Doc |
| :--- | :--- | :---: | :--- | :--- |
| `scripts/player/` | `player_forms.gd`, `player_tank.gd`, `components/` (2), `resources/` (2), `state_machine/` (2), `rose/` (2 + 3 states), `sprout/` (1), `stalker/` (2 + 2 states), `tank/states/` (10) | 28 | **Reviewed (Phase 1)** | [`01_Playable_Characters_Review.md`](01_Playable_Characters_Review.md) |
| `scripts/enemies/` | `enemy_base.gd`, `components/` (5), `resources/` (2), `state_machine/` (2), `conservatory/` (3), `false_desert/` (2), plus 33 enemy/boss subdirs (`aegis_canister` through `weed_wacker`) | 485 | **Reviewed (Phase 1)** | [`02_Enemies_And_Bosses_Review.md`](02_Enemies_And_Bosses_Review.md) |
| `scripts/vfx/` | `combat_juice_controller.gd`, `floor_ribbon_trail.gd`, player hooks (`rose/`, `sprout/`, `stalker/`, `tank/`), boss hooks (`centipede/`, `harvester/`, `sovereign/`) | 16 | **Reviewed (Phase 1)** | Player VFX in [`01_`](01_Playable_Characters_Review.md); Boss/Trail VFX in [`02_`](02_Enemies_And_Bosses_Review.md) |
| `scripts/powers/` | `bramble_patch.gd`, `player_powers.gd`, `power_catalog.gd`, `power_data.gd`, `power_tryout.gd`, `reward_pod.gd`, `run_charms.gd`, `run_powers.gd`, `run_rewards.gd`, `run_reward_flow.gd` | 10 | **Reviewed (Phase 1)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) (Category B: In-Game Build Tooling) |
| `scripts/test/` | `audio_test_lab.gd`, `enemy_test_arena_controller.gd`, `enemy_test_arena_ui.gd`, `enemy_test_catalog.gd`, `enemy_test_entry.gd` | 5 | **Reviewed (Phase 1)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `scripts/core/` | `coop_player_spawner.gd`, `coop_session_manager.gd`, `game_settings.gd`, `performance_director.gd`, `run_stats.gd`, `shader_warmup.gd`, `shader_warmup_set.gd` | 7 | **Reviewed (Phase 1)** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) |
| `scripts/camera/` | `isometric_follow_camera.gd` | 1 | **Reviewed (Phase 1)** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) |
| `scripts/combat/` | 7 core combat scripts + `hazards/` (8) + `projectiles/` (12) + `vfx/floating_damage_number_3d.gd` | 28 | **Reviewed (Phase 1)** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) |
| `scripts/rooms/` | 14 room/run/boss-arena scripts + `resources/` (3) + `hideout/` (`rat_deal.gd`, `rat_service_flow.gd`) | 19 | **Reviewed (Phase 1)** | 17 core/arena/resource scripts in [`04_`](04_Core_Systems_And_Scenes_Review.md); `hideout/` internals in [`03_`](03_Tools_And_Tooling_Review.md) |
| `scripts/temp_playtest/` | `playtest_main_menu.gd` | 1 | **Reviewed (Phase 1)** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) (and playtest tooling in [`03_`](03_Tools_And_Tooling_Review.md)) |
| `scripts/audio/` | `audio_monitor.gd` (Autoload), `enemy_audio_controller.gd`, `room_audio_director.gd`, `ui_audio_helper.gd` | 4 | **Reviewed (Phase 1 & 2C)** | [`03_`](03_Tools_And_Tooling_Review.md), [`04_`](04_Core_Systems_And_Scenes_Review.md), [`08_Environment_And_Audio_Review.md`](08_Environment_And_Audio_Review.md) |
| `scripts/ui/` | Root overlays/controllers (6: `audio_audit_panel.gd`, `coop_disconnect_overlay.gd`, `dev_tools_overlay.gd`, `game_ui_controller.gd`, `power_test_panel.gd`, `story_panel.gd`) + `components/` (9) + `mobile/` (3) + `screens/` (10) | 28 | **Reviewed (Phase 1 & 2A)** | [`03_`](03_Tools_And_Tooling_Review.md), [`04_`](04_Core_Systems_And_Scenes_Review.md), [`06_UI_And_HUD_Review.md`](06_UI_And_HUD_Review.md) |
| `scripts/hub/` | `hub_area.gd`, `hub_bed.gd`, `hub_garden.gd`, `hub_life.gd`, `hub_spot.gd`, `mother_tree.gd` | 6 | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `scripts/intro/` | 13 scripts (`captive_pod.gd`, `captive_room.gd`, `form_seed.gd`, `hub_travel.gd`, `intro_arrival.gd`, `intro_curtain.gd`, `intro_gate.gd`, `intro_pipe.gd`, `intro_run.gd`, `intro_state.gd`, `ordered_room_pool.gd`, `rescue_run.gd`, `seed_film.gd`) | 13 | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `scripts/story/` | `story_beat.gd`, `story_cast.gd`, `story_catalog.gd`, `story_condition.gd`, `story_director.gd`, `story_state.gd` | 6 | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `scripts/npc/` | `cleanup_robot.gd` | 1 | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `scripts/allies/` | `rats/` (6: `rat_character.gd`, `rat_gallery.gd`, `rat_kit.gd`, `rat_npc.gd`, `rat_outfit.gd`, `rat_prop.gd`) | 6 | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `scripts/environment/` | 10 scripts (`breakable_prop.gd`, `crusher_pit.gd`, `floor1_room.gd`..`floor4_room.gd`, `noon_cycle.gd`, `plant_experiments.gd`, `pressure_vent.gd`, `shade_cover.gd`) | 10 | **Reviewed (Phase 2C)** | [`08_Environment_And_Audio_Review.md`](08_Environment_And_Audio_Review.md) |

#### B. `scenes/*` (12 Subdirectories)

| Subdirectory | Sub-Folders / Key Contents | `.tscn` Count | Status | Phase / Review Doc |
| :--- | :--- | :---: | :--- | :--- |
| `scenes/player/` | `rose/player_rose.tscn`, `sprout/player_sprout.tscn`, `stalker/player_stalker.tscn`, `tank/player_tank.tscn` | 4 | **Reviewed (Phase 1)** | [`01_Playable_Characters_Review.md`](01_Playable_Characters_Review.md) |
| `scenes/enemies/` | 33 enemy & boss scene directories (`aegis_canister` through `weed_wacker`) | 34 | **Reviewed (Phase 1)** | [`02_Enemies_And_Bosses_Review.md`](02_Enemies_And_Bosses_Review.md) |
| `scenes/test/` | 10 test arena & lab scenes (`audio_test_lab.tscn`, `care_pod_test_arena.tscn`, `combat_playground.tscn`, `compactor_test_arena.tscn`, `enemy_test_arena.tscn`, `enemy_test_arena_ui.tscn`, `mulch_spitter_test_arena.tscn`, `power_test_arena.tscn`, `scrap_isopod_test_arena.tscn`, `weed_wacker_test_arena.tscn`) | 10 | **Reviewed (Phase 1)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `scenes/combat/` | `hazards/acid_moss_puddle.tscn`, `projectiles/` (`homing_scrap_missile.tscn`, `sludge_glob_projectile.tscn`, `thorn_seed_projectile.tscn`) | 4 | **Reviewed (Phase 1)** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) |
| `scenes/rooms/` | 9 root scenes (`base_level.tscn`, `floor1_run.tscn`, `floor1_boss_fight.tscn`, `floor2_run.tscn`, `floor2_boss_fight.tscn`, `floor3_run.tscn`, `floor3_boss_fight.tscn`, `floor4_run.tscn`, `floor4_noon_test.tscn`) + `floor1/` (9), `floor2/` (7), `floor3/` (7), `floor4/` (7) | 39 | **Reviewed (Phase 1)** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) |
| `scenes/temp_playtest/` | `playtest_main_menu.tscn` | 1 | **Reviewed (Phase 1)** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) |
| `scenes/ui/` | 5 root UI scenes (`coop_disconnect_overlay.tscn`, `dev_tools_overlay.tscn`, `game_ui.tscn`, `mobile_controls_overlay.tscn`, `ui_showcase.tscn`) + `components/` (11) + `screens/` (9) | 25 | **Reviewed (Phase 1 & 2A)** | [`03_`](03_Tools_And_Tooling_Review.md), [`04_`](04_Core_Systems_And_Scenes_Review.md), [`06_UI_And_HUD_Review.md`](06_UI_And_HUD_Review.md) |
| `scenes/hub/` | Empty directory on disk (`0` `.tscn` files; hub geometry/logic built via `scripts/hub/` & `scenes/rooms/base_level.tscn`) | 0 | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `scenes/intro/` | `captive_pod.tscn`, `intro_curtain.tscn`, `intro_pipe.tscn`, `intro_run.tscn`, `rescue_captive_room.tscn`, `rescue_run.tscn`, `seed_film.tscn` | 7 | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `scenes/npc/` | `cleanup_robot.tscn` | 1 | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `scenes/allies/` | `rats/` (`rat_anvil.tscn`, `rat_gallery.tscn`, `rat_npc.tscn`) | 3 | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `scenes/environment/` | `experiments/` (3), `floor1/` (5), `floor2/` (5), `floor3/` (5), `floor4/` (13) | 31 | **Reviewed (Phase 2C)** | [`08_Environment_And_Audio_Review.md`](08_Environment_And_Audio_Review.md) |

#### C. `resources/*` (10 Subdirectories)

| Subdirectory | Sub-Folders / Key Contents | Count | Status | Phase / Review Doc |
| :--- | :--- | :---: | :--- | :--- |
| `resources/player/` | `rose/` (8 `.tres`), `sprout/` (4 `.tres`), `stalker/` (8 `.tres`), `tank/` (7 `.tres`) | 27 `.tres` | **Reviewed (Phase 1)** | [`01_Playable_Characters_Review.md`](01_Playable_Characters_Review.md) |
| `resources/enemies/` | 33 enemy & boss resource directories (`aegis_canister` through `weed_wacker`) | 69 `.tres` | **Reviewed (Phase 1)** | [`02_Enemies_And_Bosses_Review.md`](02_Enemies_And_Bosses_Review.md) |
| `resources/powers/` | `power_catalog.tres` + 15 individual power `.tres` resources | 16 `.tres` | **Reviewed (Phase 1)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `resources/test/` | `default_enemy_test_catalog.tres` | 1 `.tres` | **Reviewed (Phase 1)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) |
| `resources/vfx/` | `shader_warmup_set.tres` | 1 `.tres` | **Reviewed (Phase 1)** | [`03_Tools_And_Tooling_Review.md`](03_Tools_And_Tooling_Review.md) & [`04_`](04_Core_Systems_And_Scenes_Review.md) |
| `resources/rooms/` | 5 room pools (`floor1_room_pool.tres`..`floor4_room_pool.tres`, `floor4_test_room_pool.tres`) + `encounters/` (28 `.tres`) | 33 `.tres` | **Reviewed (Phase 1)** | [`04_Core_Systems_And_Scenes_Review.md`](04_Core_Systems_And_Scenes_Review.md) |
| `resources/ui/` | `forest_return_theme.tres`, `ink_plate.gd`, `sap_gauge.gdshader`, `ui_tokens.gd`, `fonts/` (`bold.tres`, `label.tres`, `text.tres`, `title.tres`) | 5 `.tres` + 3 scripts/shaders | **Reviewed (Phase 2A)** | [`06_UI_And_HUD_Review.md`](06_UI_And_HUD_Review.md) |
| `resources/intro/` | `intro_again.tres`, `intro_captive.tres`, `intro_reveal.tres`, `intro_sprouting.tres`, `rescue/` (4 `.tres`) | 8 `.tres` | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `resources/story/` | 7 story beat `.tres` files (`beaten_harvester_1.tres`, `death_centipede_1.tres`, `death_first.tres`, `death_harvester_1.tres`, `death_harvester_3.tres`, `death_sovereign_1.tres`, `hub_after_harvester.tres`) | 7 `.tres` | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |
| `resources/allies/` | `rats/` (15 rat NPC/outfit `.tres` resources) | 15 `.tres` | **Reviewed (Phase 2B)** | [`07_Hub_Intro_Story_And_Allies_Review.md`](07_Hub_Intro_Story_And_Allies_Review.md) |

---

## 5. Recommended Order for Phase 2 & Phase 3 Follow-Up Reviews

Follow-up reviews should proceed in the order below so each phase resolves the boundary risks exposed by Phase 1:

1. **Phase 2A — UI, HUD, Theme & Mobile Controls (`scripts/ui/*`, `scenes/ui/*`, `resources/ui/*`, `DESIGN.md`)**
   - *Rationale & Dependencies:* Phase 1 (`04_Core_Systems_And_Scenes_Review.md`) identified `GameUIController` as a high-fan-out hub directly referencing 3 concrete boss arenas, `RunRewardFlow`, `RatServiceFlow`, `StoryDirector`, and debug overlays. Auditing `screens/`, `components/`, `mobile/`, and `resources/ui/` next clarifies how `HudScreen`, `BoonLiberationScreen`, `RatTradeScreen`, `PauseMenu`, `ReabsorbedSummaryScreen`, `MobileControlsOverlay`, and `UITokens`/`InkPlate` can decouple from concrete gameplay nodes.
2. **Phase 2B — Hub, Intro, Story, NPC & Rat Allies (`scripts/{hub,intro,story,npc,allies}`, `scenes/{hub,intro,npc,allies}`, `resources/{intro,story,allies}`)**
   - *Rationale & Dependencies:* Phase 1 (`01_Playable_Characters_Review.md` & `04_Core_Systems_And_Scenes_Review.md`) showed that `PlayerForms` directly queries `StoryState` and `IntroState` during runtime swaps, `scenes/hub/` is an empty directory while `scripts/hub/` drives `base_level.tscn`, and `PlaytestMainMenu` currently stands in as `run/main_scene`. Reviewing these modules maps the true campaign progression state machine (`IntroState`, `StoryState`, `HubArea`, `MotherTree`) vs. the playtest loop.
3. **Phase 2C — Environment Mechanics & Audio Pipeline (`scripts/{environment,audio}`, `scenes/environment/*`, `assets/audio/*`, `default_bus_layout.tres`)**
   - *Rationale & Dependencies:* Phase 1 (`04_Core_Systems_And_Scenes_Review.md`) noted floor-specific room branching (`Floor1Room` downcasting in `RoomRunManager`) and global `AudioMonitor` node-tree polling (`03_` & `04_`). Auditing `environment/` (`noon_cycle.gd`, `shade_cover.gd`, `crusher_pit.gd`, `pressure_vent.gd`, `breakable_prop.gd`) and `audio/` (`room_audio_director.gd`, `enemy_audio_controller.gd`, `ui_audio_helper.gd`) completes runtime coverage of every gameplay script inside `forest-return/scripts/`.
4. **Phase 2D — `ClaudeModels/Source/*` Generator Kits & Root `*.md` Doc-vs-Code Drift Audit**
   - *Rationale & Dependencies:* `forest-return/DESIGN.md` explicitly points to `ClaudeModels/Source/ui_kit/build_theme.gd` as the source of truth for `forest_return_theme.tres`, and 22 other kits in `ClaudeModels/Source/` generate scene/asset outputs. Auditing the generator scripts alongside the 34 root `*.md` bibles/checklists will surface stale specifications, undocumented implementations, and broken asset-regeneration workflows.
5. **Phase 3 — `forest-return/assets/*`, Source 3D Rigs, Reference Archives & Repo Hygiene**
   - *Rationale & Dependencies:* Once all code and generator scripts are reviewed, audit `forest-return/assets/*` (import settings, VRAM compression vs. `DESIGN.md` lossless UI rule, interaction with `addons/smaller_textures/`), `Models/`, `AudioBackup_Old/`, `EnemiesReference/`, `GameIntroductionConcept/`, `mobile-controls-1/`, `.agents/`, and root `Claude Setup.exe` for dead/orphaned files and repository size hygiene.
