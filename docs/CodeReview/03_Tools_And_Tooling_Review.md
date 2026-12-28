# Tools & Tooling Architectural Review

**Scope:** Phase 1 Core Review — Tools & Tooling (`forest-return/`)  
**Review Level:** Architecture, module, and scene-boundary structural review (not line-by-line)  
**Primary Distinction:** Explicitly separates **Category A — Repo, Engine, Export, QA & Test Tooling** (developer/build/QA infrastructure) from **Category B — In-Game Build, Progression & Service Tooling** ("gameplay tools": run powers, charms, reward flow, and rat hideout services).

---

## 1. Scope & Reviewed Inventory

### Category A — Repo, Engine, Export, QA & Test Tooling
- **Editor & Export Pipeline:**
  - `forest-return/addons/smaller_textures/` (`plugin.cfg`, `plugin.gd`, `texture_exporter.gd`)
  - `forest-return/export_presets.cfg`, `forest-return/package_itchio_builds.bat`, `forest-return/builds/` (`.gdignore`, `android/`, `itchio/`, `linux/`, `web/`, `windows/`)
  - `forest-return/project.godot` (plugin enablement, autoloads, main scene configuration)
- **Offline & CLI Generation / Recording Tools:**
  - `forest-return/tools/make_symbol_font.py` (outputs `forest-return/assets/ui/fonts/ui_symbols.ttf`)
  - `forest-return/tools/record_shader_warmup.gd` and `forest-return/resources/vfx/shader_warmup_set.tres` (paired with runtime `forest-return/scripts/core/shader_warmup.gd` and `shader_warmup_set.gd`)
- **Interactive Test Arenas & Catalogs:**
  - `forest-return/scripts/test/` (`audio_test_lab.gd`, `enemy_test_arena_controller.gd`, `enemy_test_arena_ui.gd`, `enemy_test_catalog.gd`, `enemy_test_entry.gd`)
  - `forest-return/resources/test/default_enemy_test_catalog.tres`
  - `forest-return/scenes/test/` (all 10 `.tscn` scenes: `audio_test_lab.tscn`, `care_pod_test_arena.tscn`, `combat_playground.tscn`, `compactor_test_arena.tscn`, `enemy_test_arena.tscn`, `enemy_test_arena_ui.tscn`, `mulch_spitter_test_arena.tscn`, `power_test_arena.tscn`, `scrap_isopod_test_arena.tscn`, `weed_wacker_test_arena.tscn`)
- **In-Game Debug & QA Overlays (Boundary Hosts Included):**
  - `forest-return/scripts/ui/dev_tools_overlay.gd` (`forest-return/scenes/ui/dev_tools_overlay.tscn`)
  - `forest-return/scripts/ui/power_test_panel.gd`
  - `forest-return/scripts/ui/audio_audit_panel.gd`
  - `forest-return/scripts/ui/story_panel.gd`
  - Boundary hosts inspected: `forest-return/scripts/ui/game_ui_controller.gd` (`forest-return/scenes/ui/game_ui.tscn`), `forest-return/scripts/audio/audio_monitor.gd`, `forest-return/scripts/temp_playtest/playtest_main_menu.gd`
- **Headless Automated Test Suite:**
  - `forest-return/tests/` (69 standalone `test_*.gd` scripts + 69 `.uid` files = 138 files total; structural pattern, execution model, and runner coverage audited)

### Category B — In-Game Build, Progression & Service Tooling ("Gameplay Tools")
- **Run Powers, Charms & Reward Flow:**
  - `forest-return/scripts/powers/` (`power_data.gd`, `power_catalog.gd`, `run_powers.gd`, `player_powers.gd`, `run_rewards.gd`, `run_charms.gd`, `run_reward_flow.gd`, `reward_pod.gd`, `power_tryout.gd`, `bramble_patch.gd`)
  - `forest-return/resources/powers/` (`power_catalog.tres` + 15 power `.tres` resources: `bramble_blow.tres`, `caustic.tres`, `deep_roots.tres`, `hungry_thorns.tres`, `last_breath.tres`, `quick_growth.tres`, `root_grip.tres`, `rooting_spores.tres`, `sap_harvest.tres`, `slick_step.tres`, `swamp_briar.tres`, `sweet_escape.tres`, `thorn_step.tres`, `thornskin.tres`, `wall_bloom.tres`)
- **Hideout Economy & Rat Service Internals:**
  - `forest-return/scripts/rooms/hideout/` (`rat_deal.gd`, `rat_service_flow.gd`)
  - Boundary consumers inspected: `forest-return/scripts/player/player_tank.gd`, `forest-return/scripts/rooms/room_run_manager.gd`, `forest-return/scripts/ui/game_ui_controller.gd`, `forest-return/scripts/allies/rats/rat_npc.gd`

---

## 2. Architectural Structure & Scene/Script Boundaries

### Category A — Repo, Engine, Export, QA & Test Tooling
Category A spans five distinct operational tiers, each with separate entry points and lifecycles:

1. **Build & Export Optimization Layer (`addons/smaller_textures/` + `export_presets.cfg` + `package_itchio_builds.bat`):**
   - `addons/smaller_textures/plugin.gd` (`EditorPlugin`) registers the `EditorExportPlugin` from `addons/smaller_textures/texture_exporter.gd` (preloaded as `Exporter` in `plugin.gd`) when enabled in `project.godot`.
   - During export of `Web` or `Android`, `texture_exporter.gd` intercepts `CompressedTexture2D` assets, reads the `.import` `[remap]` path (`path.etc2` or `path.s3tc`), parses the `.ctex` (`GST2`) binary header, and slices off top mipmap levels until dimensions fit within `LIMITS` (`1280` color / `640` normal) without recompressing.
   - `export_presets.cfg` defines four runnable presets (`Web`, `Windows Desktop`, `Linux`, `Android`), all filtering out `tests/*` (`exclude_filter="tests/*"`).
   - `package_itchio_builds.bat` post-processes `builds/` into `builds/itchio/`, rejecting Web builds whose `builds/web/index.pck` exceeds 200 MiB (`209715200` bytes) and debug-signing unsigned Android APKs via `apksigner.jar`.

2. **Offline / CLI Asset & Shader Generators (`tools/`):**
   - `tools/make_symbol_font.py` is a zero-dependency Python TrueType builder generating `assets/ui/fonts/ui_symbols.ttf` so Web exports do not miss UI glyphs (`←`, `→`, `↑`, `↓`, `↔`, geometric markers).
   - `tools/record_shader_warmup.gd` (`extends SceneTree`) drives `scenes/test/enemy_test_arena.tscn` across all four forms in `PlayerForms.ORDER` and every enemy/move in `EnemyTestArenaController`, scanning `GeometryInstance3D` nodes and `res://assets/vfx/` `.gdshader` files to persist a deduplicated `ShaderWarmupSet` into `res://resources/vfx/shader_warmup_set.tres`. Supports sharded execution (`-- <part> <parts> <file.tres>`) and merging (`-- merge ...`).

3. **Interactive Test Arenas (`scenes/test/` & `scripts/test/`):**
   - **Legacy Standalone Arenas (6 scenes):** `care_pod_test_arena.tscn`, `compactor_test_arena.tscn`, `mulch_spitter_test_arena.tscn`, `scrap_isopod_test_arena.tscn`, `weed_wacker_test_arena.tscn`, and `combat_playground.tscn`. The first five use a bare `DummyPlayer` (`Node3D` in group `player` with `Hurtbox3D`) and a static `Camera3D`; `combat_playground.tscn` instantiates `player_tank.tscn`, five Floor 1 enemies, and `game_ui.tscn`.
   - **Catalog-Driven Unified Arena (`enemy_test_arena.tscn` + `power_test_arena.tscn`):** `EnemyTestArenaController` loads `EnemyTestCatalog` (`default_enemy_test_catalog.tres`, 33 enemy/boss entries) and `floor_pools: Array[FloorRoomPool]`, embeds a `RoomWaveDirector`, spawns/replaces enemies in a ring, triggers arbitrary `EnemyStateMachine` states, and binds `EnemyTestArenaUI` (`enemy_test_arena_ui.tscn`). `power_test_arena.tscn` inherits `enemy_test_arena.tscn`, disables auto-spawn, folds `EnemyTestArenaUI`, and sets `GameUI.open_power_panel = true`.
   - **Audio Soundboard (`audio_test_lab.tscn`):** Self-contained `Control` (`AudioTestLab`) that recursively scans `res://assets/audio/` for `.wav` / `.wav.import` files, exposes category/subgroup/search filters, runs concurrent SFX + Ambience + Music bed players, and provides a live `AudioServer` bus mixer (restoring initial bus state on `_exit_tree()`).

4. **Always-Present In-Game QA Overlays (`scripts/ui/`):**
   - Four `CanvasLayer` debug overlays (`layer = 49..50`) live inside runtime gameplay scenes rather than being stripped or isolated to test scenes:
     - `DevToolsOverlay` (`F1` / `` ` ``) — instanced inside `scenes/ui/game_ui.tscn` (every playable room, boss arena, and test arena).
     - `PowerTestPanel` (`F2`) and `StoryPanel` (`F3`) — dynamically instantiated by `GameUIController._ready()`.
     - `AudioAuditPanel` (`F4`) — dynamically instantiated by the `AudioMonitor` autoload (`scripts/audio/audio_monitor.gd`), available globally across menus, intro, hub, rooms, and test labs.

5. **Headless Automated Test Suite (`tests/`):**
   - 69 independent scripts (`tests/test_*.gd`), every single one extending `SceneTree` (`_init()` -> deferred test coroutine -> `quit(0 | 1)`).
   - No shared test-runner base class or batch orchestrator exists in `tests/`; each script implements its own `_assert` / `_check` / `_step` helpers and is invoked individually via `godot --headless --path forest-return --script res://tests/<name>.gd` (with some long tests like `test_run_powers.gd` and `test_rat_services.gd` accepting `OS.get_cmdline_user_args()` shards).

### Category B — In-Game Build, Progression & Service Tooling ("Gameplay Tools")
Category B is split cleanly into **data definitions**, **static run state**, **scene-scoped flow coordinators**, and **player-attached runtime execution**:

1. **Data Catalog Layer (`Resource` subclasses):**
   - `PowerData` (`resources/powers/*.tres`) defines a power's `id`, `family` (`thorn`, `sludge`, `sap`, `spore`, `root`), optional `second_family` (combined/duo powers), `values: Array[float]` (whose length defines `max_level()`), `needs_any`, and `forms_without_needs` (e.g., forms that bypass prerequisite checks).
   - `PowerCatalog` (`resources/powers/power_catalog.tres`) caches all 15 `PowerData` resources in a `static var _loaded`.
   - `RunRewards` and `RunCharms` (`RefCounted` registries) hold constant metadata dictionaries (`INFO`) mapping reward families (`thorn`, `sludge`, `sap`, `spore`, `root`, `heartwood`, `growth`) and 5 charms (`whetstone`, `tar_bark`, `oiled_roots`, `magnet`, `second_life`) to icons, colors, prices, caps, and descriptions.

2. **Cross-Scene Static Run State (`RunPowers` + `RunStats`):**
   - `RunPowers` (`extends RefCounted`) acts as the in-memory run inventory across scene transitions: per-player power levels (`_owned: [{}, {}]`), per-player `_bonus_health`, per-player `_charms`, shared `scrap`, shared `seeds`, `unclaimed` reward pods, and a monotonic `revision` counter used for polling-based UI/charm sync.
   - `RunPowers.start_new_run()` coordinates cross-system reset (`HubGarden.end_run()`, `RunStats.clear()`, clearing `unclaimed`, `scrap`, `seeds`, and `_owned`/`_charms` unless `keep_between_runs` is true).

3. **Runtime Execution Layer (`PlayerPowers` + `BramblePatch`):**
   - `PlayerTank._ready()` dynamically attaches `PlayerPowers.new()` as a child `Node`.
   - `PlayerPowers` reacts to `PlayerTank` signals (`attack_landed`, `combat_vfx_event`, `perfect_dodge_performed`, `health.damaged`), polls enemy deaths/slows/root-binds every `0.1 s` (`SCAN_INTERVAL`), applies `RunCharms` modifiers (`OILED_ROOTS`, `TAR_BARK`) whenever `RunPowers.revision` changes, and emits `power_triggered(id)` (consumed by `PowerTestPanel` / `test_run_powers.gd`).
   - `BramblePatch` (`Node3D` in group `&"bramble_patch"`, capped at `MAX_PATCHES = 6`) is spawned into the current room node (`_host()`) so floor hazards despawn when rooms unload.

4. **Scene-Scoped Flow Coordinators (`RunRewardFlow` & `RatServiceFlow`):**
   - `GameUIController._ready()` instantiates one `RunRewardFlow` and one `RatServiceFlow` per gameplay scene (`process_mode = PROCESS_MODE_ALWAYS`).
   - **Reward Loop:** `RoomRunManager` clears a room -> calls `GameUIController` / `RunRewardFlow.add_reward(...)` -> spawns `RewardPod` (`Area3D`) -> player overlap emits `claimed` -> `RunRewardFlow.open_reward(...)` pauses `SceneTree`, iterates `CoopPlayerSpawner.get_all_players(self)` sequentially, presents `BoonLiberationScreen`, writes pick to `RunPowers`, and unpauses.
   - **Hideout Service Loop:** `RatServiceFlow` polls `get_tree().get_nodes_in_group(RatNpc.SERVICE_GROUP)` every physics frame, toggles `player.input_controller.interact_ready`, caches per-rat/per-player `Array[RatDeal]` (`_deals[rat.get_instance_id() * 2 + player.player_index]`) for the hideout visit, refreshes stale deals (`RatDeal.is_stale`), pauses the tree, and drives `RatTradeScreen` through `SHOP` (scrap), `REST` (one-per-visit heal/tonic), and `TRADE` (seeds/swaps/graft/sell).

---

## 3. Key Components

### Category A — Repo, Engine, Export, QA & Test Tooling

| Component / Artifact | Type / `class_name` | Verified Path | Responsibility |
| :--- | :--- | :--- | :--- |
| Smaller Textures Plugin | `EditorPlugin` + `EditorExportPlugin` (`"SmallerTextures"`) | `forest-return/addons/smaller_textures/plugin.gd`, `texture_exporter.gd` | Strips top `.ctex` (`GST2`) mip levels during `Web`/`Android` exports (`1280` color, `640` normal). |
| Symbol Font Generator | Python CLI (`build()`) | `forest-return/tools/make_symbol_font.py` | Generates `assets/ui/fonts/ui_symbols.ttf` for Web/desktop glyph parity. |
| Shader Warmup Recorder | `SceneTree` script + `ShaderWarmupSet` | `forest-return/tools/record_shader_warmup.gd`, `resources/vfx/shader_warmup_set.tres` | Drives `EnemyTestArenaController` across all forms/enemies/moves and scans `assets/vfx/` to build `ShaderWarmupSet`. |
| Export & Itch Packager | Config + Batch script | `forest-return/export_presets.cfg`, `package_itchio_builds.bat`, `builds/` | Configures 4 platform exports (`exclude_filter="tests/*"`); packages `builds/itchio/`, enforces 200 MB Web `.pck` limit, debug-signs APK. |
| Enemy Test Arena | `EnemyTestArenaController`, `EnemyTestArenaUI`, `EnemyTestCatalog`, `EnemyTestEntry` | `forest-return/scripts/test/enemy_test_arena_controller.gd`, `enemy_test_arena_ui.gd`, `enemy_test_catalog.gd`, `enemy_test_entry.gd`, `resources/test/default_enemy_test_catalog.tres`, `scenes/test/enemy_test_arena.tscn` | Spawns 33 cataloged enemies/bosses, runs `FloorRoomPool` encounters via `RoomWaveDirector`, triggers enemy FSM states on demand. |
| Power Test Arena | Inherited `.tscn` (`PowerTestArena`) | `forest-return/scenes/test/power_test_arena.tscn` | Extends `enemy_test_arena.tscn` with `auto_spawn_first_enemy = false` and `open_power_panel = true`. |
| Audio Test Lab | `AudioTestLab` (`Control`) | `forest-return/scripts/test/audio_test_lab.gd`, `scenes/test/audio_test_lab.tscn` | Auto-discovers `.wav` assets in `res://assets/audio/`, tests loops/pitch/bus routing, live 8-bus mixer. |
| Legacy Per-Enemy Arenas | 6 `.tscn` scenes | `forest-return/scenes/test/{care_pod,compactor,mulch_spitter,scrap_isopod,weed_wacker}_test_arena.tscn`, `combat_playground.tscn` | Early isolated test rooms predating `EnemyTestArena`. |
| DevTools Overlay | `DevToolsOverlay` (`CanvasLayer`, `F1` / `` ` ``) | `forest-return/scripts/ui/dev_tools_overlay.gd`, `scenes/ui/dev_tools_overlay.tscn` | Instant heal/kill/win/lose, room reroll/advance, and direct Floor 1–3 / Boss scene jumps. |
| Power Test Panel | `PowerTestPanel` (`CanvasLayer`, `F2`) + `PowerTryout` | `forest-return/scripts/ui/power_test_panel.gd`, `scripts/powers/power_tryout.gd` | Sets power levels, spawns test dummies to trigger any power, drops rewards, grants scrap/seeds/charms, triggers `HubLife`/`HubGarden` cheats. |
| Audio Audit Panel | `AudioAuditPanel` (`CanvasLayer`, `F4`) | `forest-return/scripts/ui/audio_audit_panel.gd`, `scripts/audio/audio_monitor.gd` | Displays live per-clip play counts tracked by `AudioMonitor`, exports coverage report, previews clips with `audio_monitor_ignore` metadata. |
| Story Panel | `StoryPanel` (`CanvasLayer`, `F3`) | `forest-return/scripts/ui/story_panel.gd` | Inspects `StoryState` facts, replays/forgets `StoryBeat`s via `StoryDirector`, triggers seed films. |
| Headless Tests | 69 `SceneTree` scripts (`test_*.gd`) | `forest-return/tests/test_*.gd` | Standalone headless simulation & regression checks covering enemies, players, rooms, UI, audio, powers, rat services, and shader warmup. |

### Category B — In-Game Build, Progression & Service Tooling

| Component / Artifact | Type / `class_name` | Verified Path | Responsibility |
| :--- | :--- | :--- | :--- |
| Power Definition & Catalog | `PowerData`, `PowerCatalog` (`Resource`) | `forest-return/scripts/powers/power_data.gd`, `power_catalog.gd`, `resources/powers/power_catalog.tres` + 15 `.tres` | Declarative stats, level arrays, family/duo tags, and dependency rules (`needs_any`, `forms_without_needs`). |
| Run Inventory State | `RunPowers` (`RefCounted`) | `forest-return/scripts/powers/run_powers.gd` | Static per-player powers, bonus HP, charms, shared scrap/seeds, unclaimed pods, offer/upgrade/swap rolling. |
| Power Execution Engine | `PlayerPowers` (`Node`), `BramblePatch` (`Node3D`) | `forest-return/scripts/powers/player_powers.gd`, `bramble_patch.gd` | Event-driven + `0.1 s` polling executor for all 15 powers and passive charm modifiers. |
| Reward & Charm Registries | `RunRewards`, `RunCharms` (`RefCounted`) | `forest-return/scripts/powers/run_rewards.gd`, `run_charms.gd` | Metadata tables, door reward rolling (`roll_for_doors`), and charm stacking rules. |
| Reward Delivery Flow | `RunRewardFlow` (`Node`), `RewardPod` (`Area3D`) | `forest-return/scripts/powers/run_reward_flow.gd`, `reward_pod.gd` | World pod spawning, persistence across rooms via `RunPowers.unclaimed`, co-op sequential `BoonLiberationScreen` flow. |
| Hideout Deals & Flow | `RatDeal` (`RefCounted`), `RatServiceFlow` (`Node`) | `forest-return/scripts/rooms/hideout/rat_deal.gd`, `rat_service_flow.gd` | Generates/validates `SHOP`/`REST`/`TRADE` offers (`Kind` enum of 15 deal types), manages proximity prompts and `RatTradeScreen`. |

---

## 4. Cross-Module Dependencies & Data/Signal Flow

### Category A — Build, Warmup & QA/Test Tooling Flow
```
[Editor / CLI Build Pipeline]
  tools/make_symbol_font.py ──────────────────────► assets/ui/fonts/ui_symbols.ttf (loaded by Theme / PerformanceDirector)
  tools/record_shader_warmup.gd ──(runs)──► scenes/test/enemy_test_arena.tscn + PlayerForms.ORDER
                                └──(writes)─► resources/vfx/shader_warmup_set.tres ──► PerformanceDirector / ShaderWarmup
  addons/smaller_textures/ ──(export hook)──► export_presets.cfg (Web/Android) ──► builds/*
  package_itchio_builds.bat ──(validates Web <= 200 MB, signs APK)──► builds/itchio/*

[Runtime QA Overlays & Menus]
  PlaytestMainMenu (main_scene) ──(sets PlayerForms.story_locks=false)──► Floor 1–4 / Bosses / EnemyTestArena / PowerTestArena / AudioTestLab
  GameUIController (every gameplay & test arena scene)
     ├── DevToolsOverlay (F1/`): calls RoomRunManager / PlayerTank / EnemyBase / get_tree().change_scene_to_file(...)
     ├── PowerTestPanel (F2): mutates RunPowers, drives PowerTryout (spawns Compactor dummies), calls HubLife/HubGarden
     └── StoryPanel (F3): mutates StoryState/IntroState, drives StoryDirector
  AudioMonitor (Autoload)
     └── AudioAuditPanel (F4): listens to tree.node_added, ignores AudioTestLab & AuditPreviewPlayer
```

### Category B — In-Game Powers, Rewards & Hideout Flow
```
  RoomRunManager (room cleared / enemy killed)
     ├── RunPowers.find_scrap(...) / RunStats.kills += 1
     ├── RunRewards.roll_for_doors(...) ──► RoomExitDoor.set_reward(...) / HIDEOUT_SIGN
     └── GameUIController ──► RunRewardFlow.add_reward(id)
                                 └──► RewardPod (in current_room_instance)
                                        └──[claimed]──► RunRewardFlow.open_reward()
                                                           └──► BoonLiberationScreen ──► RunPowers.set_level(...)
                                                                                           │ (revision++)
  PlayerTank._ready() ──► PlayerPowers (child Node) ◄──────────────────────────────────────┘
     ├── signals: attack_landed / combat_vfx_event / perfect_dodge_performed / health.damaged
     ├── spawns: BramblePatch, AcidMossPuddle (MulchSpitterAttackData), RootBindEffect, CentipedeFx
     └── mutates: EnemyBase.health.set_damage_modifier(...), PlayerTank.movement.speed_bonus

  RatNpc (group &"rat_service") ◄──(0..N in hideout room)── RatServiceFlow (on GameUIController)
     └──[interact_pressed]──► RatDeal.make / is_stale / take ──► RunPowers (scrap, seeds, _owned, _charms, _bonus_health)
                                                              └──► RatTradeScreen (via await deal_picked)
```

**Key Boundary Contracts:**
- `PlayerTank` directly consumes `RunPowers` and `RunCharms.SECOND_LIFE` on death (`_use_second_life()`), and `PlayerTank.damage_bonus()` queries `RunCharms.WHETSTONE` via `RunPowers`, while `PlayerPowers` accesses private/internal fields on `PlayerTank` (`player._special_cooldown_remaining`) and `EnemyBase` (`movement.get_slow_multiplier()`).
- `GameUIController` acts as the scene glue between `RoomRunManager`, `RunRewardFlow`, `RatServiceFlow`, `PowerTestPanel`, `DevToolsOverlay`, `StoryPanel`, and HUD/summary screens.

---

## 5. High-Level Issues, Coupling Smells & Architectural Risks

### Category A — Repo, Engine, Export, QA & Test Tooling

1. **Web Build Exceeds Itch.io Size Gate Despite `SmallerTextures`:**
   - `forest-return/builds/web/index.pck` on disk is **250.05 MB**, exceeding `package_itchio_builds.bat`'s 200 MiB (`209715200` bytes) check, so `forest-return-web.zip` is missing from `builds/itchio/` (which currently contains only Android, Linux, and Windows packages).
   - Contributing structural causes visible in config: `export_presets.cfg` only excludes `"tests/*"` (leaving `tools/` and `scenes/test/` in exports unless referenced/unreferenced filtering strips them, and `export_filter="all_resources"` packs all assets including `scenes/test/`), while `addons/smaller_textures/texture_exporter.gd` caps textures at `1280`/`640` with `VERSION := 1`.
2. **Production Runtime Coupling to Dev/QA Overlays & Playtest Entry:**
   - `project.godot` points `run/main_scene` to `res://scenes/temp_playtest/playtest_main_menu.tscn`, which exposes Floor jumps and test arenas directly on the title screen.
   - `scenes/ui/game_ui.tscn` unconditionally includes `DevToolsOverlay` (`F1`), and `GameUIController._ready()` unconditionally instantiates `PowerTestPanel` (`F2`) and `StoryPanel` (`F3`). Similarly, `AudioMonitor` autoload unconditionally attaches `AudioAuditPanel` (`F4`) and scans every `node_added` in the `SceneTree` in all builds (Desktop, Web, Android).
   - `DevToolsOverlay` scene-jump methods (`load_floor2_scene`, `load_floor3_scene`, `load_boss_scene`, etc.) call `get_tree().change_scene_to_file(...)` directly, bypassing `PerformanceDirector.change_scene(...)` (and thus bypassing `LoadingScreen` and `ShaderWarmup`).
3. **Tooling Drift Across Floors & Legacy Arenas:**
   - `scenes/test/enemy_test_arena.tscn` wires `floor_pools` for Floors 1–3 (`floor1_room_pool.tres`, `floor2_room_pool.tres`, `floor3_room_pool.tres`) but omits `floor4_room_pool.tres`, even though Floor 4 enemies (`Cholla-Burr`, `Tumble-Drone`, `Saguaro-Bruiser`, `Night-Cereus`) are present in `resources/test/default_enemy_test_catalog.tres`.
   - `EnemyTestArenaController`'s header comment still documents "all 16 implemented enemies & bosses" while `default_enemy_test_catalog.tres` has grown to 33 entries.
   - `DevToolsOverlay` exposes hardcoded scene buttons only through Floor 3 (`FLOOR3_RUN_SCENE`, `FLOOR3_BOSS_SCENE`), with no Floor 4 entry.
   - Six legacy standalone test arenas (`care_pod_test_arena.tscn`, `compactor_test_arena.tscn`, `mulch_spitter_test_arena.tscn`, `scrap_isopod_test_arena.tscn`, `weed_wacker_test_arena.tscn`, `combat_playground.tscn`) duplicate camera/floor/dummy-player setup instead of sharing `EnemyTestArena`, creating maintenance drift if player/hurtbox contracts change.
4. **No Unified Test Runner & Boilerplate Duplication Across 69 Headless Tests:**
   - All 69 scripts in `forest-return/tests/` are standalone `extends SceneTree` entrypoints with duplicated assertion/frame-stepping helpers and no manifest, tag filter, or batch runner script in `tests/` or root.
   - Because tests share global static state (`RunPowers`, `RunStats`, `PlayerForms`, `StoryState`, `HubGarden`) within a single process if ever combined, they currently rely on process-per-file isolation.
5. **Dual Audio Scanning Logic:**
   - Both `AudioTestLab.rescan_audio()` (`scripts/test/audio_test_lab.gd`) and `AudioMonitor.rescan_catalog()` (`scripts/audio/audio_monitor.gd`) independently walk `res://assets/audio/` with slightly different rules (e.g., `AudioTestLab` checks `.wav` and `.wav.import` via `DirAccess`; `AudioMonitor` checks `.wav` only, which can diverge in exported PCKs where raw `.wav` files are replaced by `.import`/remapped files).

### Category B — In-Game Build, Progression & Service Tooling

1. **Global Static Mutable Singletons Without Formal Run-State Ownership:**
   - `RunPowers` (`_owned`, `_bonus_health`, `_charms`, `scrap`, `seeds`, `unclaimed`, `keep_between_runs`) and `RunStats` store all run state in `static var`s on `RefCounted` classes.
   - Resetting a run is implicitly triggered by `RoomRunManager._ready()` only when `get_floor_code() == "FL-01"` (`RunPowers.start_new_run()`), which tightly couples run-state lifecycle to Floor 1's room scene name and forces tests/playtest jumps to manually clear `RunPowers.clear_all()` / `RunPowers.scrap` / `PlayerForms.story_locks`.
2. **Cross-Domain Coupling to Boss VFX & Enemy Attack Resources:**
   - `PlayerPowers`, `RewardPod`, `BramblePatch`, and `RatServiceFlow` all call `CentipedeFx.shockwave(...)` and `CentipedeFx.burst(...)` (`scripts/vfx/centipede/`), binding core player powers, room rewards, and hideout services to a Floor 2 boss VFX script.
   - `PlayerPowers` preloads `res://resources/enemies/mulch_spitter/mulch_spitter_lob.tres` (`MulchSpitterAttackData`) to feed `AcidMossPuddle.spawn(...)` for the `slick_step` power, coupling a player boon to a specific Floor 1 enemy's attack resource.
   - `PowerTryout` (`scripts/powers/power_tryout.gd`) hardcodes `res://scenes/enemies/compactor/compactor.tscn` as its dummy target and reaches directly into `player._special_cooldown_remaining` and `player.state_machine.transition_to(...)` using hardcoded Tank-derived state names (`&"Idle_Combat"`, `&"Heavy_ReleaseSlam"`, `&"Dash_RootStep"`, `&"Special_RootSlam"`, `&"Combo_Attack"`).
3. **Private-Field & Implicit-Contract Coupling in `PlayerPowers`:**
   - `PlayerPowers` mutates `player._special_cooldown_remaining` directly (`quick_growth`) and relies on `PlayerTank` state names (`&"Heavy_ReleaseSlam"`, `&"Special_RootSlam"`) and `RootBindEffect.NODE_NAME` rather than a dedicated cooldown/ability API on `PlayerTank` or `PowerData`.
   - `PlayerPowers._host()` walks `player.get_parent()` checking `is RoomRunManager` to parent `BramblePatch` and `AcidMossPuddle` onto `current_room_instance`, duplicating the room-hosting pattern also used in `RunRewardFlow._spawn_pod()`.
4. **Polling & Signal-Connection Patterns in `RatServiceFlow` & `PlayerPowers`:**
   - `RatServiceFlow._physics_process()` iterates `CoopPlayerSpawner.get_all_players(self)` every physics tick and conditionally calls `player.input_controller.interact_pressed.connect(_on_interact.bind(player))` using `is_connected(_on_interact)`—note that in Godot 4, `sig.is_connected(callable)` vs `sig.is_connected(callable.bind(arg))` can create duplicate connections or fail the `is_connected` check if the bound callable differs from the unbound method reference.
   - `PowerTestPanel` (`scripts/ui/power_test_panel.gd`) directly references `HubLife` (`get_tree().get_first_node_in_group(&"hub_life")`) and `HubGarden` static methods, mixing gameplay power testing with hub progression state.

---

## 6. Follow-Up Recommendations (Architectural Only)

1. **Gate Dev/QA Overlays & Playtest Entry Behind Build Features or a Debug Module:**
   - Keep `DevToolsOverlay`, `PowerTestPanel`, `StoryPanel`, and `AudioAuditPanel` out of release exports (or gate instantiation behind `OS.is_debug_build()` / feature tags), and add `scenes/test/*` and `tools/*` to `export_presets.cfg` `exclude_filter` when building release Web/Android packages.
   - Route `DevToolsOverlay` scene transitions through `PerformanceDirector.change_scene(...)` so QA testing exercises the real `LoadingScreen` and `ShaderWarmup` path.
2. **Resolve the Web Export 200 MB Cap & Unify Test Assets:**
   - Audit `builds/web/index.pck` (250.05 MB) to determine whether excluding `scenes/test/*` and `tools/*` from `export_presets.cfg` plus tighter `SmallerTextures` limits (e.g. `1024`/`512` or `Web`-specific audio compression) brings `index.pck` below 200 MiB so `package_itchio_builds.bat` can produce `forest-return-web.zip`.
   - Wire `floor4_room_pool.tres` into `scenes/test/enemy_test_arena.tscn` (and Floor 4 into `DevToolsOverlay` if retained), and deprecate or archive the 6 legacy per-enemy test arenas now superseded by `EnemyTestArena`.
3. **Add a Lightweight Headless Test Runner:**
   - Add a single CLI runner script (e.g., `tools/run_tests.py` or a PowerShell/batch entrypoint outside `tests/` or excluded by `export_presets.cfg`) that invokes `godot --headless` across all 69 `tests/test_*.gd` scripts, aggregates pass/fail counts, and returns a non-zero exit code on failure.
   - Share `.wav` discovery between `AudioMonitor` and `AudioTestLab` (or have `AudioTestLab` read `AudioMonitor.catalog`) and make sure export-mode `.import` / `ResourceLoader.list_directory()` scanning is consistent.
4. **Encapsulate Run State & Decouple Gameplay Powers from Boss/Enemy Internals:**
   - Replace static fields on `RunPowers` and `RunStats` with an explicit `RunSession` / `RunState` object owned by the run/floor coordinator (reset explicitly at run start rather than implicitly on `"FL-01"`).
   - Extract shared burst/shockwave VFX (`CentipedeFx.shockwave`/`burst`) and player puddle attack data (`MulchSpitterAttackData`) into shared `scripts/vfx/` / `resources/combat/` modules so `scripts/powers/` and `scripts/rooms/hideout/` have zero dependency on specific enemies or Floor 2 boss scripts.
   - Expose explicit methods on `PlayerTank` (e.g., `refund_special_cooldown(seconds)`) and bind `RatServiceFlow` to `CoopPlayerSpawner` / player signals cleanly at bind time rather than checking bound callables every `_physics_process`.
