# Core Systems & Connecting Scenes — Structural Architectural Review

**Phase:** Phase 1 — Core Gameplay & Connecting Systems (Milestone M4b)  
**Project:** `forest-return/` (Godot `4.7.2`, `GL Compatibility`, `Jolt Physics`)  
**Scope Focus:** Global autoloads, runtime/co-op/camera infrastructure, combat primitives (`HitData`/`Hitbox3D`/`Hurtbox3D`/`HealthComponent`/hazards/projectiles), room/wave/boss orchestration, and the entry/UI coordinator boundaries connecting playable characters, enemies, and tools.

---

## 1. Scope & Reviewed Inventory

All files below were verified directly on disk under `forest-return/`:

| Domain | Verified Paths & Counts | Boundary Notes |
| :--- | :--- | :--- |
| **Project Config & Main Entry** | `forest-return/project.godot`, `forest-return/scripts/temp_playtest/playtest_main_menu.gd`, `forest-return/scenes/temp_playtest/playtest_main_menu.tscn` | `project.godot` defines main scene, 3 autoloads, 8 base input actions, 9 physics layers, `Jolt Physics`, and `GL Compatibility`. |
| **Autoloads & Boundary Overlays** | `forest-return/scripts/core/performance_director.gd` (`PerformanceDirector`), `forest-return/scripts/core/coop_session_manager.gd` (`CoopSessionManager`), `forest-return/scripts/audio/audio_monitor.gd` (`AudioMonitor`), `forest-return/scripts/ui/coop_disconnect_overlay.gd`, `forest-return/scenes/ui/coop_disconnect_overlay.tscn`, `forest-return/scripts/ui/audio_audit_panel.gd` (boundary) | Full audio pipeline (`enemy_audio_controller.gd`, `room_audio_director.gd`, `ui_audio_helper.gd`) and full `AudioAuditPanel` / UI screens belong to Phase 2 UI/Audio reviews; reviewed here at autoload host boundaries. |
| **Core Runtime Helpers** | `forest-return/scripts/core/coop_player_spawner.gd`, `game_settings.gd`, `run_stats.gd`, `shader_warmup.gd`, `shader_warmup_set.gd` | Static/RefCounted session utilities and level-entry `ShaderWarmup` Node3D runner. |
| **Camera** | `forest-return/scripts/camera/isometric_follow_camera.gd` | Single isometric camera controller shared across hub, runs, bosses, and test arenas. |
| **Combat Primitives, Hazards & Projectiles** | `forest-return/scripts/combat/` (`hit_data.gd`, `hitbox_3d.gd`, `hurtbox_3d.gd`, `health_component.gd`, `projectile_reflector.gd`, `root_bind_effect.gd`, `clinging_burrs.gd`, `vfx/floating_damage_number_3d.gd`), `forest-return/scripts/combat/hazards/` (8 scripts), `forest-return/scripts/combat/projectiles/` (12 scripts), `forest-return/scenes/combat/` (4 `.tscn` scenes: 1 hazard, 3 projectiles) | Shared hit-delivery, status, hazard, and projectile layer between players and enemies. |
| **Room Loop & Boss Arenas** | `forest-return/scripts/rooms/` (`room_run_manager.gd`, `floor_room_pool.gd`, `room_wave_director.gd`, `enemy_ceiling_drop_spawner.gd`, `room_exit_door.gd`, `base_level_exit.gd`, `form_pedestal.gd`, `pickup_drop.gd`, `floor_draw_order.gd`, `harvester_boss_arena_controller.gd`, `harvester_arena_dressing.gd`, `conduit_centipede_arena_controller.gd`, `centipede_arena_dressing.gd`, `sovereign_glasshouse_arena_controller.gd`) + `scripts/rooms/resources/` (`room_encounter_config.gd`, `enemy_wave_config.gd`, `enemy_wave_entry.gd`) | `scripts/rooms/hideout/` (`rat_deal.gd`, `rat_service_flow.gd`) internals are reviewed in `03_Tools_And_Tooling_Review.md`; `RatServiceFlow` is reviewed here only at its `RoomRunManager` / `GameUIController` boundary. |
| **Room Resources & Scenes** | `forest-return/resources/rooms/` (`floor1_room_pool.tres`, `floor2_room_pool.tres`, `floor3_room_pool.tres`, `floor4_room_pool.tres`, `floor4_test_room_pool.tres`, and 28 `encounters/f*_encounter_*.tres` files); `forest-return/scenes/rooms/` (9 root scenes + `floor1/` [9], `floor2/` [7], `floor3/` [7], `floor4/` [7]) | Covers hub (`base_level.tscn`), Floor 1–4 run scenes, Floor 1–3 boss fight scenes, Floor 4 noon test scene, and 30 floor/hideout/boss room subscenes. |
| **UI Wiring Boundary** | `forest-return/scripts/ui/game_ui_controller.gd`, `forest-return/scenes/ui/game_ui.tscn` | Reviewed strictly as the scene-level runtime coordinator connecting rooms, players, bosses, rewards, story, and HUD. |

---

## 2. Architectural Structure & Scene/Script Boundaries

### 2.1 Global Autoload & Boot Layer
`forest-return/project.godot` boots into `res://scenes/temp_playtest/playtest_main_menu.tscn` with three `PROCESS_MODE_ALWAYS` autoload singletons:
1. **`PerformanceDirector`** (`scripts/core/performance_director.gd`) owns cross-scene loading (`LoadingScreen`), global `ThemeDB.fallback_font` override, Android mobile GPU downgrades (disabling light shadows and `WorldEnvironment` glow via `SceneTree.node_added`), and post-load `ShaderWarmup` execution.
2. **`CoopSessionManager`** (`scripts/core/coop_session_manager.gd`) owns local 1P/2P slot state, synthesizes `p1_*` and `p2_*` `InputMap` actions from `project.godot`'s 8 base actions (`move_up`, `move_down`, `move_left`, `move_right`, `attack_light`, `attack_heavy`, `dash`, `special`), and hosts `CoopDisconnectOverlay` (`scenes/ui/coop_disconnect_overlay.tscn`).
3. **`AudioMonitor`** (`scripts/audio/audio_monitor.gd`) attaches to `SceneTree.node_added` to track every `AudioStreamPlayer*` playback ID across scenes and hosts the `F4` `AudioAuditPanel` overlay.

Alongside these three `project.godot` autoloads, several session/run state stores are implemented as **static-state `RefCounted` classes** (`GameSettings`, `RunStats`, and boundary-adjacent `PlayerForms`, `RunPowers`, `IntroState`) rather than autoload nodes.

### 2.2 Playable Scene Composition Contract
Every playable root scene (`base_level.tscn`, `floor1_run.tscn`–`floor4_run.tscn`, `floor4_noon_test.tscn`, `floor1_boss_fight.tscn`–`floor3_boss_fight.tscn`) follows a uniform 5-sibling root topology:
- **Root Controller (`Node3D`):** Either `RoomRunManager` (for procedural run scenes), a boss arena controller (`HarvesterBossArenaController`, `ConduitCentipedeArenaController`, `SovereignGlasshouseArenaController`), or plain `Node3D` with `HubLife`/`IntroArrival` (`base_level.tscn`).
- **`WorldEnvironment`:** Floor-specific sky, ambient, fog, and glow settings (adjusted dynamically on Android by `PerformanceDirector`).
- **Level Geometry Host:** Either `RoomContainer` (populated dynamically by `RoomRunManager`) or an instanced boss room (`RoomBoss_Harvester`, `F2RoomBossCentipede`, `F3RoomBossRotunda`).
- **`PlayerTank` (`scenes/player/tank/player_tank.tscn`):** Placed directly as the placeholder player node; at runtime `PlayerForms` swaps it for the selected form and `CoopPlayerSpawner.ensure_coop_players(...)` spawns `PlayerTankP2` if co-op is active.
- **`IsometricCamera` (`IsometricFollowCamera`):** Follows `target_path` or dynamically frames all living nodes in group `&"player"`.
- **`GameUI` (`scenes/ui/game_ui.tscn` / `GameUIController`):** Instantiated as a child of the root scene, connecting `HudScreen`, `ReabsorbedSummaryScreen`, `PauseMenu`, `MobileControlsOverlay`, `DevToolsOverlay`, `RunRewardFlow`, `RatServiceFlow`, `PowerTestPanel`, `StoryDirector`, and `StoryPanel` to the players, `RoomRunManager`, and boss controllers.
- **`RoomAudioDirector` (`scripts/audio/room_audio_director.gd`):** Scene-level ambience and music stream host.

### 2.3 Modular Room Scene Contract (`scenes/rooms/floor1..4/`)
Room subscenes decouple spatial layout from gameplay orchestration via marker naming conventions consumed by `RoomRunManager`, `RoomWaveDirector`, and boss controllers:
- **Standard Combat & Hideout Rooms:** Expect `InteriorSlots/EntryPoint`, `InteriorSlots/EnemySpawns/*` (`Marker3D`), and `Doors/ExitDoor_*_Marker` (`Marker3D`). `RoomRunManager` instantiates `RoomExitDoor` triggers dynamically at every `*_Marker` rather than authoring door triggers inside room scenes.
- **Boss Arenas (Divergent Marker Conventions):**
  - `room_boss_harvester.tscn` (`HarvesterArenaDressing`) uses `BossMarkers/EntryPoint`, `BossMarkers/BossSpawn`, `BossMarkers/ElevatorExitMarker`, `Phase2HeatedGrates/*`, and `Collision/ElevatorGateBlocker/ElevatorGateCol`.
  - `room_boss_centipede.tscn` (`CentipedeArenaDressing`) returns to `InteriorSlots/EntryPoint` and `InteriorSlots/EnemySpawns/EnemySpawn_01`, but locates its exit via `Decor/Boss_ConservatoryLift`.
  - `room_boss_rotunda.tscn` (uses `Floor3Room` environment script instead of a dedicated `*ArenaDressing` script) mixes `InteriorSlots/EntryPoint`, `InteriorSlots/BossSpawn`, `InteriorSlots/TendrilSlots/*`, and `Doors/SeedReturn_Marker`.

### 2.4 Combat Layer Structure (`scripts/combat/`)
Combat rests on 9 physics layers in `project.godot`: `1: World`, `2: Player`, `3: Enemy`, `4: PlayerHitbox`, `5: PlayerHurtbox`, `6: EnemyHitbox`, `7: EnemyHurtbox`, `8: Hazards`, `9: PitRim`.
- **Core Delivery Pipeline:** `HitData` (`Resource` payload with `HitStrength` tiering) -> `Hitbox3D` (`Area3D` emitter with per-swing `_already_hit` deduplication) -> `Hurtbox3D` (`Area3D` receiver supporting `invulnerable`, `ignores_hits`, and directional `deflects_light_frontal`) -> `HealthComponent` (`Node` managing HP, `threshold_ratios`, and keyed `damage_multiplier` modifiers).
- **Status/Utility Effects:** `RootBindEffect` (child `Node3D` on `EnemyBase`), `ClingingBurrs` (child `Node3D` on `PlayerTank`), `ProjectileReflector` (static utility), and `FloatingDamageNumber3D` (`Label3D` popup).
- **Hazards (`hazards/`) & Projectiles (`projectiles/`):** Most hazards and projectiles are constructed purely in GDScript via static factory methods (`spawn_at`, `launch`, `spawn_needle`, `launch_hook`, etc.); only 4 (`acid_moss_puddle.tscn`, `homing_scrap_missile.tscn`, `sludge_glob_projectile.tscn`, `thorn_seed_projectile.tscn`) have `.tscn` scenes under `scenes/combat/`.

---

## 3. Key Components

### 3.1 Autoloads, Core Utilities & Camera

| Symbol / Autoload | File Path | Base Class | Architectural Role |
| :--- | :--- | :--- | :--- |
| `PerformanceDirector` (Autoload) | `scripts/core/performance_director.gd` | `Node` | Async threaded scene transitions (`LoadingScreen`), Android shadow/glow culling, `ShaderWarmup` coordinator, fallback font setter. |
| `CoopSessionManager` (Autoload) | `scripts/core/coop_session_manager.gd` | `Node` | 1P/2P device binding (`DeviceType`), dynamic `p1_*`/`p2_*` `InputMap` builder, joypad hotplug signals, `CoopDisconnectOverlay` host. |
| `AudioMonitor` (Autoload) | `scripts/audio/audio_monitor.gd` | `Node` | Global `AudioStreamPlayer*` playback tracker (`poll_now()`), catalog scanner, `AudioAuditPanel` (`F4`) host. |
| `CoopDisconnectOverlay` | `scripts/ui/coop_disconnect_overlay.gd` | `CanvasLayer` | Pauses `SceneTree` on active player joypad disconnect; allows controller reassignment, keyboard fallback, or dropping P2. |
| `CoopPlayerSpawner` | `scripts/core/coop_player_spawner.gd` | `RefCounted` | Idempotent P2 instantiation (`PlayerForms`), group-based player lookup, entry placement, and room-clear teammate revival. |
| `GameSettings` | `scripts/core/game_settings.gd` | `RefCounted` | Static persistence (`user://settings.cfg`) for audio bus volumes (`Music`, `SFX`/`UI`/`Voice`/`Ambience`), fullscreen, and screen shake. |
| `RunStats` | `scripts/core/run_stats.gd` | `RefCounted` | Static per-run counters (`seconds`, `kills`, `rooms`, `bosses`, `scrap_found`, `seeds_found`) reset by `RunPowers.start_new_run()`. |
| `ShaderWarmup` / `ShaderWarmupSet` | `scripts/core/shader_warmup.gd`, `shader_warmup_set.gd` | `Node3D` / `Resource` | Compiles all materials in `resources/vfx/shader_warmup_set.tres` (plain + instanced + `Label3D`, dark + lit) behind `LoadingScreen`. |
| `IsometricFollowCamera` | `scripts/camera/isometric_follow_camera.gd` | `Camera3D` | Smooth isometric tracking, co-op midpoint + dynamic zoom framing, `anchor` boss bias, time-scale-compensated trauma shake & FOV kicks. |

### 3.2 Combat Core, Hazards & Projectiles (`scripts/combat/`, `scenes/combat/`)

| Component (`class_name`) | Path | Base Class | Role & Pattern |
| :--- | :--- | :--- | :--- |
| `HitData` | `scripts/combat/hit_data.gd` | `Resource` | Damage, poise, knockback, hit-stop, armor-break payload with `duplicate_for_delivery()`. |
| `Hitbox3D` / `Hurtbox3D` | `scripts/combat/hitbox_3d.gd`, `hurtbox_3d.gd` | `Area3D` | Overlap-based hit emission and reception; `Hitbox3D` queries `AegisBarrier`; `Hurtbox3D` emits `hit_received`, `hit_deflected`, `hit_evaded`. |
| `HealthComponent` | `scripts/combat/health_component.gd` | `Node` | HP pool, multi-source keyed vulnerability/resistance modifiers, threshold signals (`threshold_crossed`), and death event (`died`). |
| `ProjectileReflector` | `scripts/combat/projectile_reflector.gd` | `RefCounted` | Static radial reflection helper for Tank's Seismic Root-Slam across 8 hardcoded enemy projectile types. |
| `RootBindEffect` | `scripts/combat/root_bind_effect.gd` | `Node3D` | Temporary root-pin status attached as child of non-boss `EnemyBase` instances. |
| `ClingingBurrs` | `scripts/combat/clinging_burrs.gd` | `Node3D` | Stacking DoT attached to `PlayerTank` by Cholla-Burrs; detaches and flings at enemies when player enters `&"Dash_RootStep"`. |
| `FloatingDamageNumber3D` | `scripts/combat/vfx/floating_damage_number_3d.gd` | `Label3D` | Billboard world-space damage/status popup with pop-in scale curve. |
| `AcidMossPuddle` | `scripts/combat/hazards/acid_moss_puddle.gd` (+ `.tscn`) | `Area3D` | Slow/DoT puddle (`serves_player` flips polarity); smears `SludgeCarrier` onto rolling/charging enemies. |
| `SludgeCarrier` | `scripts/combat/hazards/sludge_carrier.gd` | `Node` | Attached to `ScrapIsopodEnemy` (drips trail) or `WeedWackerEnemy` (causes brake skid & `WallCrash_Impact`). |
| `CorrosiveMistHazard` / `DigestiveAcidPool` | `scripts/combat/hazards/corrosive_mist_hazard.gd`, `digestive_acid_pool.gd` | `Node3D` | Radius-polled DoT zones; `DigestiveAcidPool` applies `&"armor_melt"` modifier on `HealthComponent`. |
| `HeatedGrateHazard` / `MoltenSlagHazard` / `PipeGeyserHazard` / `ShockRingHazard` | `scripts/combat/hazards/{heated_grate,molten_slag,pipe_geyser,shock_ring}_hazard.gd` | `Node3D` | Boss/arena timed hazards: grate cycles (`Hitbox3D` + distance fallback), arcing slag pools, telegraphed sap geysers, expanding shock rings. |
| `HomingScrapMissile`, `ThornSeedProjectile`, `SludgeGlobProjectile` | `scripts/combat/projectiles/` (+ `.tscn` in `scenes/combat/projectiles/`) | `Node3D` | Scene-backed `Hitbox3D` projectiles (`SludgeGlobProjectile` also carries its own `Hurtbox3D` for mid-air deflection). |
| `CyanNeedleProjectile`, `WoodSplinterProjectile` | `scripts/combat/projectiles/{cyan_needle,wood_splinter}_projectile.gd` | `Node3D` | Code-built `Hitbox3D` + `WallDetector` + distance-polling projectiles (`CyanNeedleProjectile` bounces off `MirrorPath`). |
| `MagneticChainHook`, `PollenSeedOrbProjectile`, `ToxicDropletProjectile` | `scripts/combat/projectiles/magnetic_chain_hook.gd`, `scripts/combat/projectiles/{pollen_seed_orb,toxic_droplet}_projectile.gd` | `Area3D` | Direct `Area3D` projectiles colliding against World (`1`) and `PlayerHurtbox` (`16`). |
| `ChemicalFlaskProjectile`, `DigestiveAcidBomb`, `ChollaBurrProjectile`, `TadpoleMineDrone` | `scripts/combat/projectiles/` | `Node3D` / `CharacterBody3D` | Arc/homing entities resolving player hits via distance checks and spawning hazards/status effects on impact. |

### 3.3 Room, Progression, Boss Arena & Boundary Coordinators

| Component (`class_name`) | Path | Base Class | Role & Connections |
| :--- | :--- | :--- | :--- |
| `RoomRunManager` | `scripts/rooms/room_run_manager.gd` | `Node3D` | Floor run state machine: picks rooms/encounters from `FloorRoomPool`, tracks room count, manages `RoomExitDoor` rewards/hideouts, awards scrap (`PickupDrop`), triggers boss scene transition. |
| `FloorRoomPool` | `scripts/rooms/floor_room_pool.gd` | `Resource` | Per-floor data (`floor_code`, `rooms_before_boss`, `boss_scene_path`, `room_scenes`, `hideout_room_scenes`, `encounter_pool`, `enemy_pool`). |
| `RoomEncounterConfig` / `EnemyWaveConfig` / `EnemyWaveEntry` | `scripts/rooms/resources/*.gd` | `Resource` | Hierarchical multi-wave encounter schema (waves -> entries with count ranges & ceiling-drop timing). |
| `RoomWaveDirector` | `scripts/rooms/room_wave_director.gd` | `Node` | Detects player movement/state change, dispatches staggered wave entries to `EnemyCeilingDropSpawner`, tracks wave completion. |
| `EnemyCeilingDropSpawner` | `scripts/rooms/enemy_ceiling_drop_spawner.gd` | `Node` | 3-phase ceiling-drop coroutine (telegraph -> paused fall -> squash-and-stretch impact + camera trauma), guarded by `_generation_id`. |
| `RoomExitDoor` | `scripts/rooms/room_exit_door.gd` | `Area3D` | Locked/unlocked room exit trigger with color-coded beacon and 3D `RewardSign` built via `RewardPod` helpers. |
| `BaseLevelExit` / `FormPedestal` | `scripts/rooms/{base_level_exit,form_pedestal}.gd` | `Area3D` | Hub exit portal to Floor 1 (or Rescue intro) and dwell-charge pedestals for runtime `PlayerForms.swap(...)`. |
| `PickupDrop` / `FloorDrawOrder` | `scripts/rooms/{pickup_drop,floor_draw_order}.gd` | `Node3D` / `RefCounted` | Visual-only scrap/seed pickup arc toward nearest living player; transparent glass/water material `render_priority = -1` pass. |
| `HarvesterBossArenaController` / `HarvesterArenaDressing` | `scripts/rooms/{harvester_boss_arena_controller,harvester_arena_dressing}.gd` | `Node3D` | B1 arena wiring (`HeatedGrateHazard`s + elevator gate) and reactive visuals (furnace shaders, crane pendulum, pillar scars, bloom). |
| `ConduitCentipedeArenaController` / `CentipedeArenaDressing` | `scripts/rooms/{conduit_centipede_arena_controller,centipede_arena_dressing}.gd` | `Node3D` | B2 arena wiring (intro emerge + Conservatory Lift exit) and reactive sap/vat shatter/bloom visuals. |
| `SovereignGlasshouseArenaController` | `scripts/rooms/sovereign_glasshouse_arena_controller.gd` | `Node3D` | B3 arena wiring (tendril hatches, `IsometricFollowCamera.anchor` bias, phase lighting, Mother Tree return door). |
| `GameUIController` | `scripts/ui/game_ui_controller.gd` | `Node` | Central per-scene runtime hub wiring players, `RoomRunManager`, boss controllers, `RunRewardFlow`, `RatServiceFlow`, `StoryDirector`, HUD, pause, summary, and dev panels. |
| `PlaytestMainMenu` | `scripts/temp_playtest/playtest_main_menu.gd` | `Control` | Main menu (`project.godot` entry scene) with Play, Co-op Lobby, Controls, Settings, and a `Playtest` drawer jumping straight to any floor/boss/test arena. |

### 3.4 Room Pools & Floor Scene Inventory (`resources/rooms/`, `scenes/rooms/`)
- **Room Pools:** `floor1_room_pool.tres` (6 rooms, 2 hideouts, 10 encounters, boss `floor1_boss_fight.tscn`), `floor2_room_pool.tres` (6 rooms, 2 hideouts reused from Floor 1, 7 encounters, boss `floor2_boss_fight.tscn`), `floor3_room_pool.tres` (6 rooms, 2 hideouts reused from Floor 1, 6 encounters, boss `floor3_boss_fight.tscn`), `floor4_room_pool.tres` (6 rooms, 2 hideouts reused from Floor 1, 5 encounters, **empty `boss_scene_path`**), `floor4_test_room_pool.tres` (1 test room `room_test_noon.tscn`, 2 encounters).
- **Encounter Presets (`resources/rooms/encounters/`):** 28 `.tres` resources (`f1_*` [10], `f2_*` [7], `f3_*` [6], `f4_*` [5]).
- **Root Playable Scenes (`scenes/rooms/`):** `base_level.tscn`, `floor1_run.tscn`, `floor1_boss_fight.tscn`, `floor2_run.tscn`, `floor2_boss_fight.tscn`, `floor3_run.tscn`, `floor3_boss_fight.tscn`, `floor4_run.tscn`, `floor4_noon_test.tscn`.
- **Floor Subscenes (`scenes/rooms/floor1..4/`):** 30 room scenes total (`floor1/`: 6 combat + 2 hideouts + `room_boss_harvester.tscn`; `floor2/`: 6 combat + `room_boss_centipede.tscn`; `floor3/`: 6 combat + `room_boss_rotunda.tscn`; `floor4/`: 6 combat + `room_test_noon.tscn`).

---

## 4. Cross-Module Dependencies & Data/Signal Flow

### 4.1 Boot, Run Progression & Scene Transition Flow
```text
project.godot (Main: playtest_main_menu.tscn)
  │  Autoloads: PerformanceDirector, CoopSessionManager, AudioMonitor
  ▼
PlaytestMainMenu ──(_play / _playtest)──▶ PerformanceDirector.change_scene(...)
                                              │  threaded load + LoadingScreen
                                              │  + scene_changed -> ShaderWarmup (pauses tree)
                                              ▼
                                    base_level.tscn / floor*_run.tscn / floor*_boss_fight.tscn
                                              │
        ┌─────────────────────────────────────┼─────────────────────────────────────┐
        ▼                                     ▼                                     ▼
  RoomRunManager                        BossArenaController                  GameUIController
  ├─ CoopPlayerSpawner (P2 spawn)       ├─ CoopPlayerSpawner                 ├─ binds Player1/2 health & died
  ├─ FloorRoomPool -> load_room()       ├─ spawns Boss + Hazards/Hatches     ├─ owns RunRewardFlow, RatServiceFlow,
  │   ├─ PlantExperiments.fill()        ├─ plant_liberated -> unlock exit    │       StoryDirector, PowerTestPanel, StoryPanel
  │   └─ RoomWaveDirector               └─ door_chosen ─(direct)─▶           ├─ watches RoomRunManager & Boss signals
  │       └─ EnemyCeilingDropSpawner       change_scene_to_file(next_floor)  └─ Death/Pause -> PerformanceDirector.change_scene()
  ├─ room_cleared -> RoomExitDoor(s)
  │   ├─ COMBAT_ROOM -> load_next_random_room()
  │   ├─ RAT_HIDEOUT -> load_hideout_room() -> RatServiceFlow.start_visit()
  │   └─ BOSS_ARENA ─(direct)─▶ get_tree().change_scene_to_file(boss_path)
```

### 4.2 Combat Hit & Hazard/Status Dependency Direction
- **Intended Flow:** Attacker (`Hitbox3D` / hazard / projectile) constructs `HitData` -> delivers to `Hurtbox3D` -> entity (`PlayerTank` / `EnemyBase`) applies `HealthComponent.apply_damage(...)` and reactions.
- **Observed Reverse/Lateral Flow:**
  - `Hitbox3D` calls `AegisBarrier.intercepts(...)` (`scripts/enemies/aegis_canister/aegis_barrier.gd`).
  - `RootBindEffect` calls `TankFx.root_ring(...)` and imports boss classes (`HarvesterBoss`, `ConduitCentipedeBoss`, `SovereignGlasshouseBoss`).
  - `ClingingBurrs` checks `PlayerTank` state `&"Dash_RootStep"` and spawns `ChollaBurrProjectile` using `CentipedeFx` and `DesertEnemyVfx`.
  - Hazards (`AcidMossPuddle`, `CorrosiveMistHazard`, `DigestiveAcidPool`, `HeatedGrateHazard`, `MoltenSlagHazard`, `PipeGeyserHazard`, `ShockRingHazard`, `SludgeCarrier`) directly call `CentipedeFx`, `HarvesterFx`, and enemy/player-specific classes (`ScrapIsopodEnemy`, `WeedWackerEnemy`, `CrateDropperEnemy`, `GlasswingSkimmerEnemy`, `MulchSpitterAttackData`).
  - Projectiles (`CyanNeedleProjectile`, `WoodSplinterProjectile`, `ChollaBurrProjectile`, `MagneticChainHook`, `ThornSeedProjectile`, `SludgeGlobProjectile`) directly invoke `CentipedeFx`, `HarvesterFx`, `SteelFx`, `BarkGolemDebris`, `MirrorPath`, `MirrorLilyVfx`, `ThornSprout`, `ThornBush`, and `CompactorScrapPile`.

---

## 5. High-Level Issues, Coupling Smells & Architectural Risks

### 5.1 `GameUIController` God-Coordinator & Asymmetric Boss Wiring
- **Evidence:** `scripts/ui/game_ui_controller.gd` directly owns or coordinates 10+ disparate subsystems (`HudScreen`, `ReabsorbedSummaryScreen`, `DevToolsOverlay`, `MobileControlsOverlay`, `PauseMenu`, `RunRewardFlow`, `RatServiceFlow`, `PowerTestPanel`, `StoryDirector`, `StoryPanel`), tracks damage attribution (`_damage_by_source`), steps `RunStats.seconds`, executes scene transitions, and holds three separate concrete fields and signal-handler pairs for `_boss_arena` (`HarvesterBossArenaController`), `_centipede_arena` (`ConduitCentipedeArenaController`), and `_sovereign_arena` (`SovereignGlasshouseArenaController`).
- **Symptom / Risk:** In `_bind_scene_systems()`, parent-fallback detection checks `get_parent() is HarvesterBossArenaController` and `elif get_parent() is ConduitCentipedeArenaController`, omitting `SovereignGlasshouseArenaController` (forcing `floor3_boss_fight.tscn` to rely on `boss_arena_path`), and every new floor boss requires editing `GameUIController` directly rather than implementing a shared `BossArenaController` interface/signal contract.

### 5.2 Inconsistent Scene Transition Routing (Bypassing `PerformanceDirector`)
- **Evidence:** `PlaytestMainMenu`, `BaseLevelExit`, `GameUIController._transition_to_scene()`, and `RoomRunManager.advance_room_or_boss()` route transitions through `PerformanceDirector.change_scene(...)` (threaded load + `LoadingScreen` + `ShaderWarmup`). Conversely, `RoomRunManager._on_door_chosen()` (when `is_final_room_before_boss()` is true), `HarvesterBossArenaController._on_elevator_door_chosen()`, `ConduitCentipedeArenaController._on_lift_door_chosen()`, and `SovereignGlasshouseArenaController._on_exit_chosen()` bypass `PerformanceDirector` and call `get_tree().change_scene_to_file` directly.
- **Risk:** While `PerformanceDirector._on_scene_changed()` still intercepts `scene_changed` to run `ShaderWarmup`, direct `change_scene_to_file` calls freeze the main thread synchronously during packed-scene loading instead of displaying the async threaded `LoadingScreen`.

### 5.3 Core Combat Layer (`scripts/combat/`) Tightly Coupled to Concrete Enemies, Players, and Boss VFX
- **Evidence:** Instead of communicating via interfaces, groups, or generic VFX services, core combat modules import concrete gameplay and VFX classes:
  - `Hitbox3D` (`scripts/combat/hitbox_3d.gd`) depends directly on `AegisBarrier`.
  - `ProjectileReflector` (`scripts/combat/projectile_reflector.gd`) enumerates 8 concrete projectile classes, walks parent/scene/enemy hosts, and mutates private fields (`_elapsed`, `_direction`, `_speed`, `_owner_entity`, `_hit_data`, `_target`, `_hitbox`) via dynamic `get()`/`set()`.
  - `RootBindEffect` (`scripts/combat/root_bind_effect.gd`) hardcodes boss type exclusions and calls `TankFx.root_ring(...)`.
  - `ClingingBurrs` (`scripts/combat/clinging_burrs.gd`) hardcodes `PlayerTank` state name `&"Dash_RootStep"`.
  - `SludgeCarrier` and `AcidMossPuddle` (`scripts/combat/hazards/`) hardcode `ScrapIsopodEnemy`, `WeedWackerEnemy`, `CrateDropperEnemy`, `GlasswingSkimmerEnemy`, and `MulchSpitterAttackData`.
  - `ThornSeedProjectile` (`scripts/combat/projectiles/thorn_seed_projectile.gd`) directly instantiates `ThornSprout` / `ThornBush` and consumes `CompactorScrapPile`; `CyanNeedleProjectile` directly queries `MirrorPath` and `MirrorLilyVfx`.
  - Most hazards and projectiles import `CentipedeFx`, `HarvesterFx`, or `SteelFx` directly for generic bursts, shockwaves, and telegraphs.
- **Risk:** Circular or lateral dependencies prevent testing or reusing `scripts/combat/` independently of specific enemy/boss VFX scripts; refactoring a projectile's internal variable names silently breaks `ProjectileReflector`; moving shared VFX helpers out of `scripts/vfx/centipede/` would break hazards and projectiles across all four floors.

### 5.4 Fragmented Projectile Hit-Detection & Lifecycle Architecture
- **Evidence:** Across `scripts/combat/projectiles/`, there is no common base class and four incompatible collision patterns exist simultaneously:
  1. Scene-backed `Node3D` + `Hitbox3D` (`HomingScrapMissile`, `ThornSeedProjectile`, `SludgeGlobProjectile`)
  2. Code-built `Node3D` + `Hitbox3D` + redundant manual distance polling (`CyanNeedleProjectile`, `WoodSplinterProjectile`)
  3. Code-built `Area3D` bypassing `Hitbox3D` (`PollenSeedOrbProjectile`, `ToxicDropletProjectile`, `MagneticChainHook`)
  4. `Node3D`/`CharacterBody3D` polling `get_tree().get_nodes_in_group(&"player")` and calling `get_node_or_null("Hurtbox3D")` directly (`ChemicalFlaskProjectile`, `DigestiveAcidBomb`, `ChollaBurrProjectile`, `TadpoleMineDrone`).
- **Risk:** Hardcoded `get_node_or_null("Hurtbox3D")` lookups (also used by `AcidMossPuddle`, `CorrosiveMistHazard`, `DigestiveAcidPool`, `HeatedGrateHazard`, `MoltenSlagHazard`, `PipeGeyserHazard`, `ShockRingHazard`) bypass `Hitbox3D` barrier checks (`AegisBarrier`) and couple all hazards/projectiles to an exact child node name `"Hurtbox3D"` on targets.

### 5.5 Hardcoded Floor & Playtest Dependencies Inside Runtime Core
- **Evidence:**
  - `project.godot` sets `run/main_scene` to `res://scenes/temp_playtest/playtest_main_menu.tscn`, which serves both as the player-facing title screen and as a debug launcher (`Playtest` drawer disabling `PlayerForms.story_locks` and jumping to `enemy_test_arena.tscn`, `power_test_arena.tscn`, `audio_test_lab.tscn`).
  - `RoomRunManager` (`scripts/rooms/room_run_manager.gd`) checks `get_floor_code() == "FL-01"` to reset `RunPowers.start_new_run()`, calls `PlantExperiments.fill(current_room_instance)` unconditionally on every combat room, and checks `current_room_instance is Floor1Room` to invoke `rattle_chutes()`.
  - `resources/rooms/floor4_room_pool.tres` leaves `boss_scene_path` empty (endless Floor 4 loop), and Floors 2–4 all share Floor 1's `room_hideout_01_cozy_camp.tscn` and `room_hideout_02_supply_alley.tscn`.
  - `GameUIController` always instantiates `DevToolsOverlay`, `PowerTestPanel`, and `StoryPanel` in production gameplay scenes, and `AudioMonitor` always attaches `AudioAuditPanel` globally.

### 5.6 Global Static State & Implicit Scene Tree Contracts
- **Evidence:**
  - `GameSettings`, `RunStats`, `ShaderWarmup._set`, `ClingingBurrs._hints_shown`, and multiple projectiles' cached meshes/materials (`CyanNeedleProjectile`, `PollenSeedOrbProjectile`, `ToxicDropletProjectile`, `MagneticChainHook`, `PickupDrop`) use `static var` state that persists across runs/tests without centralized teardown.
  - `PerformanceDirector` injects `LoadingScreen` and `AudioMonitor` injects `AudioAuditPanel` into the root tree, while `PerformanceDirector._on_scene_changed()` pauses `SceneTree` and sets `Engine.time_scale = 0.0` during `ShaderWarmup`—relying on `DisplayServer.get_name() != "headless"` to avoid stalling headless tests.
  - `IsometricFollowCamera._compute_focus_and_zoom()` and `CoopPlayerSpawner` both hardcode `node is PlayerTank` / `Array[PlayerTank]` rather than a generic playable-actor interface or group contract, and `RoomWaveDirector._has_player_started_moving()` checks `PlayerTank` state names (`&"Idle_Combat"`, `&"Rebirth_Rise"`).

---

## 6. Follow-Up Recommendations (Architectural Only)

1. **Decouple `GameUIController` via a Unified Run/Boss Event Bus or Interface:** Introduce a shared `BossArenaController` base class or signal interface (`boss_fight_started(title, health, ...)`, `boss_fight_completed`) and separate debug overlays (`DevToolsOverlay`, `PowerTestPanel`, `StoryPanel`, `AudioAuditPanel`) behind a build/feature gate or factory so `GameUIController` binds only HUD, pause, and run-flow boundaries.
2. **Standardize Scene Transitions Through `PerformanceDirector`:** Route all floor-to-boss (`RoomRunManager._on_door_chosen()`), boss-to-next-floor (`HarvesterBossArenaController`, `ConduitCentipedeArenaController`), and boss-to-hub (`SovereignGlasshouseArenaController`) transitions through `PerformanceDirector.change_scene(...)` so threaded async loading and `LoadingScreen` apply uniformly.
3. **Extract Shared VFX Primitives & Invert Combat Dependencies:** Move generic bursts, shockwaves, telegraphs, and ground quads out of `scripts/vfx/centipede/` and `scripts/vfx/harvester/` into a neutral `scripts/vfx/` utility (e.g., alongside `CombatJuiceController`), and replace hardcoded enemy/player type checks in `Hitbox3D`, `RootBindEffect`, `ClingingBurrs`, and `AcidMossPuddle` with capability groups, metadata, or `EnemyStats`/`PlayerStats` flags.
4. **Unify Projectile & Hazard Hit Delivery:** Converge the four projectile patterns onto a minimal base contract (`ReflectableProjectile` or shared `Hitbox3D`/target-resolution helper) so `ProjectileReflector` uses an explicit `reflect(...)` method instead of mutating private `_`-prefixed fields, and target `Hurtbox3D` lookup uses a group/component accessor rather than hardcoded node name `"Hurtbox3D"`.
5. **Unify Boss Arena Marker Contracts & Floor Hooks:** Align `room_boss_harvester.tscn`, `room_boss_centipede.tscn`, and `room_boss_rotunda.tscn` to the standard `InteriorSlots/EntryPoint` + `Doors/*_Marker` contract used by normal rooms, and replace `RoomRunManager`'s `FL-01` / `Floor1Room` special cases with explicit pool flags or virtual room hooks (`on_wave_started()`).
6. **Promote `PlaytestMainMenu` Split & Explicit Run State Lifecycle:** Separate production title entry from the `Playtest` debug drawer before release, and consolidate static run globals (`RunStats`, `RunPowers`, `ClingingBurrs._hints_shown`) under an explicit run-reset coordinator.
