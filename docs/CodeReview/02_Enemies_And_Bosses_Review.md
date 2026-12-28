# Enemies & Bosses — Architectural Code Review

**Status:** Phase 1 Reviewed  
**Repository:** `c:\Users\Albert\Documents\Projetos\ForestReturnPhoenixPlanning`  
**Godot Version:** `4.7.2` (`GL Compatibility`, `Jolt Physics`)  
**Scope:** `forest-return/scripts/enemies/`, `forest-return/scenes/enemies/`, `forest-return/resources/enemies/`, boss/enemy VFX (`scripts/vfx/floor_ribbon_trail.gd`, `scripts/vfx/harvester/`, `scripts/vfx/centipede/`, `scripts/vfx/sovereign/`), audio boundary (`scripts/audio/enemy_audio_controller.gd`), spawning/arena integration (`scripts/rooms/room_wave_director.gd`, `scripts/rooms/enemy_ceiling_drop_spawner.gd`, `scripts/rooms/harvester_boss_arena_controller.gd`, `scripts/rooms/conduit_centipede_arena_controller.gd`, `scripts/rooms/sovereign_glasshouse_arena_controller.gd`), and combat reverse coupling (`scripts/combat/hitbox_3d.gd`).

---

## 1. Scope & Reviewed Inventory

This review covers all enemy and boss runtime code, scene hierarchies, tuning resources, VFX/audio boundaries, and wave/arena integration hooks in `forest-return/`:

| Domain | Verified Path | Inventory Summary |
| :--- | :--- | :--- |
| **Core Enemy Framework** | `scripts/enemies/` | `enemy_base.gd` (`EnemyBase`), `state_machine/` (2 scripts: `EnemyState`, `EnemyStateMachine`), `components/` (5 scripts), `resources/` (2 scripts: `EnemyStats`, `EnemyAttackData`) |
| **Biome Helper Modules** | `scripts/enemies/conservatory/`, `scripts/enemies/false_desert/` | Floor 3 light/sweep helpers (`GlassLight`, `LightPainter`, `SweepFan`); Floor 4 shared VFX & ground-strike helpers (`DesertEnemyVfx`, `GroundStrike`) |
| **33 Enemy & Boss Subdirectories** | `scripts/enemies/<archetype>/` | **470** archetype `.gd` files across **33** directories (**485** `.gd` files total in `scripts/enemies/`): 11 Floor 1 enemies, 11 Floor 2 enemies, 4 Floor 3 enemies, 4 Floor 4 enemies, and 3 Bosses (including B3 sub-actor `SovereignTendril`) |
| **Enemy & Boss Scenes** | `scenes/enemies/<archetype>/` | **34** `.tscn` files across **33** directories (33 archetype scenes + `scenes/enemies/sovereign_glasshouse/sovereign_tendril.tscn`) |
| **Enemy & Boss Resources** | `resources/enemies/<archetype>/` | **69** `.tres` files across **33** directories: `34` `EnemyStats`, `2` `EnemyAttackData`, and `33` archetype-specific `Resource` / `EnemyAttackData` tuning assets |
| **Enemy & Boss VFX** | `scripts/vfx/floor_ribbon_trail.gd`, `scripts/vfx/centipede/`, `scripts/vfx/harvester/`, `scripts/vfx/sovereign/` | `FloorRibbonTrail` (used by 6 regular enemies) + 5 boss VFX scripts (`CentipedeFx`, `CentipedeVfxController`, `HarvesterFx`, `HarvesterVfxController`, `SovereignVfxController`) |
| **Audio Boundary** | `scripts/audio/enemy_audio_controller.gd` | `EnemyAudioController` (auto-attached by `EnemyBase`, maps 34 archetype keys to spatial `AudioStreamPlayer3D` pools) |
| **Wave, Drop & Boss Arenas** | `scripts/rooms/` | `RoomWaveDirector` (`scripts/rooms/room_wave_director.gd`), `EnemyCeilingDropSpawner` (`scripts/rooms/enemy_ceiling_drop_spawner.gd`), `HarvesterBossArenaController` (`scripts/rooms/harvester_boss_arena_controller.gd`), `ConduitCentipedeArenaController` (`scripts/rooms/conduit_centipede_arena_controller.gd`), `SovereignGlasshouseArenaController` (`scripts/rooms/sovereign_glasshouse_arena_controller.gd`) |
| **Combat Coupling Boundary** | `scripts/combat/hitbox_3d.gd` | `Hitbox3D._is_stopped_by_barrier()` coupling directly to `AegisBarrier.intercepts(...)` |

### Archetype Floor & Architectural Pattern Matrix (All 33 Directories)

Verified against `resources/rooms/floor1_room_pool.tres`, `floor2_room_pool.tres`, `floor3_room_pool.tres`, `floor4_room_pool.tres`, and `resources/test/default_enemy_test_catalog.tres`:

| Group | Archetypes (`scripts/enemies/<dir>/`) | `AIController`? | VFX Attachment Pattern |
| :--- | :--- | :---: | :--- |
| **Floor 1 (11)** | `compactor`, `weed_wacker`, `mulch_spitter`, `scrap_isopod`, `care_pod`, `sprinkler_spire`, `magnet_wench`, `crate_dropper`, `thumper_pylon`, `junk_hermit`, `scrap_magpie` | Yes (11/11) | `10/11` dynamically spawned `*_vfx.gd` child (`Node3D`) in `_on_enemy_ready()`, plus `1/11` `.tscn`-serialized (`SprinklerSpireVfx` in `scenes/enemies/sprinkler_spire/sprinkler_spire.tscn` bound via `@onready` in `sprinkler_spire_enemy.gd`) |
| **Floor 2 (11)** | `pruner`, `sap_siphon`, `bark_golem`, `vial_hauler`, `pitcher_mortar`, `brood_hopper`, `glasswing_skimmer`, `thorn_rifleman`, `aegis_canister`, `valve_monk`, `mirror_lily` | Yes (11/11) | `5/11` dynamically spawned `*_vfx.gd` child (`bark_golem`, `mirror_lily`, `pitcher_mortar`, `sap_siphon`, `valve_monk`), `2/11` `.tscn`-serialized (`PrunerVfx` in `scenes/enemies/pruner/pruner.tscn`, `GlasswingSkimmerVfx` in `scenes/enemies/glasswing_skimmer/glasswing_skimmer.tscn`, both bound via `@onready`), and `4/11` inline VFX in enemy/pod/sight scripts (`aegis_canister`, `brood_hopper`, `thorn_rifleman`, and `vial_hauler`, which spawns `VialSplashTelegraph` decals and `FloatingDamageNumber3D` inline in `vial_hauler_enemy.gd`) |
| **Floor 3 (4)** | `pollen_gyro` (hybrid); `lotus_tender`, `bio_vat_sentinel`, `prism_scarab` | `pollen_gyro`: Yes; others: **No** (3/4) | `pollen_gyro`: inline pods (`PollenOrbitPod`); others: dynamic `*_vfx.gd` using `conservatory/` (`LightPainter`, `SweepFan`) |
| **Floor 4 (4)** | `cholla_burr`, `tumble_drone`, `saguaro_bruiser`, `night_cereus` | **No** (0/4) | Dynamic `*_vfx.gd` inheriting shared `DesertEnemyVfx` (`false_desert/desert_enemy_vfx.gd`) |
| **Bosses (3)** | `harvester` (B1), `conduit_centipede` (B2), `sovereign_glasshouse` (B3 + `SovereignTendril`) | Yes (3/3) | Scene-instanced `HarvesterVfxController`, `CentipedeVfxController`, `SovereignVfxController` from `scripts/vfx/` |

---

## 2. Architectural Structure & Scene/Script Boundaries

### 2.1 Base Coordinator Composition (`EnemyBase`)
Every enemy and boss in the game inherits `EnemyBase` (`scripts/enemies/enemy_base.gd`, `extends CharacterBody3D`). Rather than placing locomotion, animation, targeting, and hit-flash logic in a monolithic base class, `EnemyBase` acts as a thin coordinator over fixed-name child nodes expected in every `.tscn`:
- `$HealthComponent` (`HealthComponent`)
- `$EnemyMovement` (`EnemyMovement`)
- `$EnemyAnimationController` (`EnemyAnimationController`)
- `$EnemyTargetSensor` (`EnemyTargetSensor`)
- `$HitFlashController` (`HitFlashController`)
- `$Hurtbox3D` (`Hurtbox3D`)
- `$EnemyStateMachine` (`EnemyStateMachine` with `EnemyState` children)
- `$CollisionShape3D` (`CollisionShape3D`)
- `$Visuals` (default `model_root_path = ^"Visuals"` containing imported `.glb` rig)

In `_ready()`, `EnemyBase` wires those components, calls virtual `_on_enemy_ready()`, and dynamically instantiates two runtime-only child nodes unless disabled: `EnemyHealthBar3D` (disabled by B1–B3 via `show_overhead_health_bar = false`) and `EnemyAudioController`.

### 2.2 Divergent Sub-Architectures Across Floors and Bosses

Inspection of all 33 directories reveals **four distinct structural dialects** behind the shared `EnemyBase` shell:

1. **Floor 1–2 Coordinator + `AIController` + `EnemyStateMachine` (22 enemies + `PollenGyroEnemy`):**
   - Each `.tscn` includes a dedicated `<Archetype>AIController` child node (e.g., `CompactorAIController` in `compactor.tscn`, `PollenGyroAIController` in `pollen_gyro.tscn`).
   - States query the AI node (`compactor.ai.should_start_leap_bite()`, `compactor.ai.compute_pursuit_direction()`) and delegate non-lethal hit routing (`_handle_non_lethal_hit` -> `ai.route_hit_reaction(hit_data)`).
   - Most Floor 1–2 `*_vfx.gd` controllers (`CompactorVfx`, `WeedWackerVfx`, `BarkGolemVfx`, etc.) are **not** serialized in `.tscn` scenes and are instead instantiated via `*.new()` in `_on_enemy_ready()`, whereas `SprinklerSpireVfx` (`sprinkler_spire.tscn`), `PrunerVfx` (`pruner.tscn`), and `GlasswingSkimmerVfx` (`glasswing_skimmer.tscn`) are serialized directly in their `.tscn` scenes and bound via `@onready`.

2. **Floor 3 Direct-State + `conservatory/` Helpers (`lotus_tender`, `bio_vat_sentinel`, `prism_scarab`):**
   - Drop the `*AIController` node completely. Decision methods (`is_engaged()`, `wants_swipe()`, `can_charge()`, `open_prism()`) live directly on the `EnemyBase` subclass (`LotusTenderEnemy`, `BioVatSentinelEnemy`, `PrismScarabEnemy`), and `EnemyState` subclasses call them directly.
   - Share ray-traced light mechanics (`GlassLight`, `LightPainter`, `SweepFan`) under `scripts/enemies/conservatory/`.
   - Note that `PollenGyroEnemy` (classified as Floor 3 in `floor3_room_pool.tres` and `default_enemy_test_catalog.tres`) retains the Floor 1–2 `AIController` pattern, making Floor 3 structurally split.

3. **Floor 4 Direct-State + `false_desert/` Shared Base (`cholla_burr`, `tumble_drone`, `saguaro_bruiser`, `night_cereus`):**
   - Also omit `*AIController`; combat queries and hit routing live on `ChollaBurrEnemy`, `TumbleDroneEnemy`, `SaguaroBruiserEnemy`, and `NightCereusEnemy`.
   - Standardize VFX through a shared base class `DesertEnemyVfx` (`scripts/enemies/false_desert/desert_enemy_vfx.gd`) with template hooks (`_eye_look()`, `_puff()`, `_on_vfx_event()`).
   - Bypass `Hitbox3D` Area3D physics for melee/roll damage in favor of `GroundStrike.hit_players(...)` (`scripts/enemies/false_desert/ground_strike.gd`), which directly evaluates geometry against nodes in group `&"player"`.

4. **Bosses B1–B3 (`HarvesterBoss`, `ConduitCentipedeBoss`, `SovereignGlasshouseBoss`) & `SovereignTendril`:**
   - Use scene-authored `AIController` nodes (`HarvesterAIController`, `ConduitCentipedeAIController`, `SovereignGlasshouseAIController`) implementing weighted, non-repeating attack strings followed by mandatory recovery (`Vent_Winded`), scaling poise thresholds (`_staggers`), and HP threshold phase transitions (`health.threshold_ratios` / `threshold_crossed`).
   - Unlike regular enemies, B1–B3 place their VFX controllers in `scripts/vfx/{harvester,centipede,sovereign}/` and author them directly as child nodes in `harvester_boss.tscn`, `conduit_centipede_boss.tscn`, and `sovereign_glasshouse_boss.tscn`.
   - All three bosses (`HarvesterBoss`, `ConduitCentipedeBoss`, `SovereignGlasshouseBoss`) organize their state machines around an intermediate typed state base class extending `EnemyState` (`HarvesterState`, `CentipedeState`, and `SovereignState`). Uniquely, B3 (`SovereignGlasshouseBoss`) also introduces a spawned sub-enemy `SovereignTendril` (`sovereign_tendril.tscn`, also `extends EnemyBase`) whose death emits back to the boss to apply `root_tear_damage`.

---

## 3. Key Components

### 3.1 Base Framework & Shared Resources

| Component (`class_name`) | Path | Role & Contract |
| :--- | :--- | :--- |
| `EnemyBase` | `scripts/enemies/enemy_base.gd` | `CharacterBody3D` coordinator; owns component setup, `_process`/`_physics_process` tick order, attack/state-delay timers, player/ally collision passthrough, `find_allies_within()`, and death collision teardown. |
| `EnemyStateMachine` | `scripts/enemies/state_machine/enemy_state_machine.gd` | Registers child `EnemyState` nodes by `node.name`, manages `enter`/`exit`/`update`/`physics_update`, emits `state_changed(from, to)`. |
| `EnemyState` | `scripts/enemies/state_machine/enemy_state.gd` | Phase base class with `on_hit_received(hit_data) -> bool` and light/heavy interruption predicates. |
| `EnemyMovement` | `scripts/enemies/components/enemy_movement.gd` | Horizontal velocity smoothing, knockback/lunge impulses, slow-source stacking, pack separation, raycast cover avoidance (`COVER_PROBE_MASK = 1 \| 256` against `&"cover"`), and `move_and_slide()`. |
| `EnemyTargetSensor` | `scripts/enemies/components/enemy_target_sensor.gd` | Polls `&"player"` group every 30 physics ticks (or on invalid/dead target), tracks `detection_range`/`leash_range`, and propagates pack aggro via `alert_pack()`. |
| `EnemyAnimationController` | `scripts/enemies/components/enemy_animation_controller.gd` | Resolves `clip_prefix + logical_name` (handling glTF `-loop`/`_Loop` stripping), enforces `looping_clips`, and provides duration-scaled playback (`play_scaled_to_duration()`). |
| `HitFlashController` | `scripts/enemies/components/hit_flash_controller.gd` | Applies 2-step `material_overlay` flash (white then `#FF9E2C` amber) across all `MeshInstance3D` descendants of `model_root`. |
| `EnemyHealthBar3D` | `scripts/enemies/components/enemy_health_bar_3d.gd` | Unshaded camera-billboarded 3-quad bar (ink frame, lagging amber ghost, crimson fill) auto-attached at `_estimate_overhead_y()`. |
| `EnemyStats` | `scripts/enemies/resources/enemy_stats.gd` | Shared tuning resource (`max_health`, movement, detection/leash/pack, poise/knockback, reaction/death durations, `state_transition_delay`). |
| `EnemyAttackData` | `scripts/enemies/resources/enemy_attack_data.gd` | 3-phase attack window resource (`telegraph_duration`, `tracking_lock_time`, `active_duration`, `hitbox_start_time`/`end_time`, `recovery_duration`, lunge impulses) and `HitData` factory. Extended by 10 archetypes; bypassed by 23 custom `Resource` schemas. |

### 3.2 Biome Helpers, VFX & Audio Boundaries

| Component (`class_name`) | Path | Role |
| :--- | :--- | :--- |
| `GlassLight` / `LightPainter` / `SweepFan` | `scripts/enemies/conservatory/glass_light.gd`, `scripts/enemies/conservatory/light_painter.gd`, `scripts/enemies/conservatory/sweep_fan.gd` | Raycasted beam paths with `PrismScarabEnemy` 3-way splitting (`GlassLight.Stretch`), `AegisBarrier` shielding checks, `ImmediateMesh` sweep telegraph fans, and beam floor/air rendering. |
| `DesertEnemyVfx` / `GroundStrike` | `scripts/enemies/false_desert/desert_enemy_vfx.gd`, `scripts/enemies/false_desert/ground_strike.gd` | Shared Floor 4 `EyeGlow` material pulsing/state-warning lifecycle and static player circle/cone hit resolver (`GroundStrike.hit_players`) + static frame-gap timer (`GroundStrike.gap_since`). |
| `CentipedeFx` / `HarvesterFx` | `scripts/vfx/centipede/centipede_fx.gd`, `scripts/vfx/harvester/harvester_fx.gd` | Static particle/telegraph/shockwave/lane/slash/puddle factory (`CentipedeFx`) and fire/sector/glob factory (`HarvesterFx`). Despite living under `scripts/vfx/centipede/`, `CentipedeFx` functions as the **de facto global enemy VFX library**. |
| `FloorRibbonTrail` | `scripts/vfx/floor_ribbon_trail.gd` | `ImmediateMesh` triangle-strip floor skid trail used by `CarePodVfx`, `CompactorVfx`, `GlasswingSkimmerVfx`, `PrunerVfx`, `ScrapIsopodVfx`, and `WeedWackerVfx`. |
| `EnemyAudioController` | `scripts/audio/enemy_audio_controller.gd` | Auto-attached by `EnemyBase`; inspects `(scene_file_path + " " + name).to_lower()` against `ARCHETYPE_MAP` (34 entries) to drive 4 pooled one-shot `AudioStreamPlayer3D`s + 1 looping player on state transitions and damage events. |

### 3.3 Bosses, Spawning & Arena Controllers

| Component (`class_name`) | Scene / Path | Key Mechanics & Boundaries |
| :--- | :--- | :--- |
| `HarvesterBoss` / `HarvesterAIController` / `HarvesterVfxController` | `scenes/enemies/harvester/harvester_boss.tscn` | 19 scene state nodes (20 scripts in `states/` including `harvester_state.gd`); 3 breakable parts (`Missile_Pod`, `Crane`, `Boiler`) altering attack arsenal and damage multiplier; 4 `Hitbox3D`s with procedural shapes from `HarvesterBossData`; spawns `HomingScrapMissile`, `MoltenSlagHazard`, `ShockRingHazard`. |
| `ConduitCentipedeBoss` / `ConduitCentipedeAIController` / `CentipedeVfxController` | `scenes/enemies/conduit_centipede/conduit_centipede_boss.tscn` | 18 scene state nodes (19 scripts in `states/` including `centipede_state.gd`); bone-tracked dynamic hurtbox spheres (`HURTBOX_SEGMENTS`); 5 breakable armour plates (`NOZZLE_PLATES` + `REAR_PLATE`); pipe submerge/ambush loop; spawns `CorrosiveMistHazard`, `ToxicDropletProjectile`, `ShockRingHazard`. |
| `SovereignGlasshouseBoss` / `SovereignGlasshouseAIController` / `SovereignVfxController` | `scenes/enemies/sovereign_glasshouse/sovereign_glasshouse_boss.tscn` | 14 scene state nodes (15 scripts in `states/` including `sovereign_state.gd`); socket-pinned stationary boss; 3 bone-tracked rotating shields (`Sov_Shield0..2`) casting sunburst shade; spawns `SapDrop` and `SovereignTendril` (`sovereign_tendril.tscn`, 5 states). |
| `RoomWaveDirector` & `EnemyCeilingDropSpawner` | `scripts/rooms/room_wave_director.gd`, `scripts/rooms/enemy_ceiling_drop_spawner.gd` | Waits for player movement/action, spawns `RoomEncounterConfig` waves staggered through ceiling-drop telegraphs (pausing `_process`/`_physics_process` and setting `hurtbox.invulnerable = true` during fall), tracks `active_enemies` via `EnemyBase.died`. |
| `HarvesterBossArenaController`, `ConduitCentipedeArenaController`, `SovereignGlasshouseArenaController` | `scripts/rooms/*_arena_controller.gd` | Instantiate B1/B2/B3 at room markers, bind `CoopPlayerSpawner`, configure arena hazards/hatches/lighting, listen to `plant_liberated`, and unlock `RoomExitDoor`. |

---

## 4. Cross-Module Dependencies & Data/Signal Flow

### 4.1 Enemy Combat & Wave Lifecycle Flow

```text
RoomEncounterConfig ──► RoomWaveDirector ──► EnemyCeilingDropSpawner
                                                   │ (instantiates PackedScene, tweens drop,
                                                   ▼  re-enables process + hurtbox, sets target)
                                              EnemyBase._ready()
                       ┌───────────────────────────┼───────────────────────────┐
                       ▼                           ▼                           ▼
              HealthComponent / Hurtbox3D   EnemyStateMachine          Auto-attached Nodes
              (hit_received -> HitFlash,    (AIController or           (EnemyHealthBar3D,
               damaged -> DamageNumber3D,    direct state queries)      EnemyAudioController)
               died -> disable_combat,             │
               State &"Death", died signal)        ├──► Hitbox3D (or GroundStrike / GlassLight)
                       │                           └──► combat_vfx_event ──► *_vfx.gd / BossVfx
                       ▼
           RoomWaveDirector._on_enemy_died()  OR  *ArenaController._on_boss_plant_liberated()
```

### 4.2 Verified Cross-Module Coupling Map

- **Enemies → Core Combat (`scripts/combat/`):** Uses `HitData`, `Hitbox3D`, `Hurtbox3D`, `HealthComponent`, `FloatingDamageNumber3D`, plus direct projectile/hazard spawns (`HomingScrapMissile`, `MoltenSlagHazard`, `ShockRingHazard`, `CorrosiveMistHazard`, `ToxicDropletProjectile`, `ChollaBurrProjectile`, `CyanNeedleProjectile`, `PollenSeedOrbProjectile`).
- **Core Combat → Enemies (Reverse Coupling):** `Hitbox3D._is_stopped_by_barrier()` (`scripts/combat/hitbox_3d.gd:100`) calls `AegisBarrier.intercepts(get_tree(), attacker, hurtbox, hit_data)` (`scripts/enemies/aegis_canister/aegis_barrier.gd:150`).
- **Enemies → Player Concrete Type:** `EnemyTargetSensor._is_target_dead()` (`enemy_target_sensor.gd:112`), `HarvesterBoss.get_living_players()` / `push_players_away()` / `apply_vacuum_pull()`, `ConduitCentipedeBoss.get_living_players()`, `SovereignGlasshouseBoss.get_living_players()`, and `LotusTenderEnemy.get_players_in_ring()` directly type-check `is PlayerTank` or cast `as PlayerTank` (even though playable forms include `PlayerSprout`, `PlayerRose`, `PlayerStalker`, which happen to inherit `PlayerTank`).
- **Cross-Enemy & Cross-Biome Couplings:**
  - 43 enemy scripts across Floors 1–4 and Bosses B1–B3 depend directly on `CentipedeFx` (`scripts/vfx/centipede/centipede_fx.gd`), including `DesertEnemyVfx` (`scripts/enemies/false_desert/desert_enemy_vfx.gd:85`), `HarvesterVfxController`, and `SovereignVfxController`.
  - `LightPainter` (`scripts/enemies/conservatory/light_painter.gd:21-22,51`) directly reads `ThornRailSight.BEAM_SHADER`, `ThornRailSight.FLOOR_SHADER`, and `ThornRailSight._strip_mesh(...)` from `scripts/enemies/thorn_rifleman/thorn_rail_sight.gd`.
  - `BioVatSentinelEnemy` (`scripts/enemies/bio_vat_sentinel/bio_vat_sentinel_enemy.gd:62`) calls `MirrorPath.is_clear(...)` from `scripts/enemies/mirror_lily/mirror_path.gd`, and `ThornRiflemanEnemy` (`thorn_rifleman_enemy.gd:198`) references `MirrorLilyVfx.COLOR_GOLD`.
  - `LotusTenderEnemy.get_ring_guests()` (`lotus_tender_enemy.gd:49`) hardcodes exclusions against `LotusTenderEnemy`, `HarvesterBoss`, `ConduitCentipedeBoss`, and `SovereignGlasshouseBoss`. Similarly, `ThumperRing` (`thumper_ring.gd:99,118`) checks `CrateDropperEnemy`, `GlasswingSkimmerEnemy`, and `CompactorEnemy`, and `ThornSprout` (`care_pod/thorn_sprout.gd:39`) checks `CarePodEnemy`, `CrateDropperEnemy`, and `GlasswingSkimmerEnemy`.
- **Enemies → Camera & Audio:** 17+ enemy/VFX scripts query `get_tree().get_first_node_in_group(&"main_camera")` to call `add_trauma(...)`. `TumbleDroneEnemy.send_back()` (`tumble_drone_enemy.gd:96`) reaches directly into `audio_controller.play_cue(...)` with a hardcoded `"res://assets/audio/..."` path alongside `EnemyAudioController`'s central `ARCHETYPE_MAP`.

---

## 5. High-Level Issues, Coupling Smells & Architectural Risks

### 5.1 Reverse & Horizontal Coupling Across Domains
- **Core `Hitbox3D` Depends on Specific Enemy Class (`AegisBarrier`):** `Hitbox3D._is_stopped_by_barrier()` couples the generic combat primitive to `scripts/enemies/aegis_canister/aegis_barrier.gd`. Conversely, enemies/helpers that bypass `Hitbox3D` and call `hurtbox.receive_hit()` directly (`GlassLight.burn`, `MirrorPath.strike_enemy`, `GroundStrike.hit_players`, `LotusTenderEnemy.swipe`) lose automatic barrier interception—forcing `GlassLight` and `MirrorPath` to re-implement manual loops over `AegisBarrier.GROUP`, while `GroundStrike` skips `AegisBarrier` checks altogether.
- **Boss-Named VFX Module Used as Global Utility (`CentipedeFx`):** `CentipedeFx` lives inside `scripts/vfx/centipede/` alongside Boss 2's controller, yet virtually the entire enemy roster (Floor 1, Floor 2, `DesertEnemyVfx`, `HarvesterVfxController`, `SovereignVfxController`, `AegisBarrier`) imports it. Any refactor or conditional stripping of Boss 2 VFX would break 40+ scripts.
- **Shared Floor 3 Helpers Couple Back to Floor 2 Enemy Scripts:** `conservatory/light_painter.gd` reaches into `thorn_rifleman/thorn_rail_sight.gd` for its shaders and mesh builder, and Floor 3's `BioVatSentinelEnemy` calls `MirrorPath.is_clear()` inside `mirror_lily/mirror_path.gd`.

### 5.2 Divergent Architecture & Duplicated Boilerplate
- **Split Enemy AI Paradigm Without Clear Contract:** Floors 1–2 (plus `pollen_gyro` and B1–B3) separate decision logic into `*AIController` nodes, while Floor 3 (`lotus_tender`, `bio_vat_sentinel`, `prism_scarab`) and Floor 4 (`cholla_burr`, `tumble_drone`, `saguaro_bruiser`, `night_cereus`) merge AI queries into `EnemyBase` subclasses. Onboarding or refactoring cross-cutting behavior (like aggro pacing, difficulty scaling, or AI pause states) requires handling two incompatible structures.
- **30x Duplication of `free_on_death` and Death-State Boilerplate:** Every non-boss enemy script re-declares `@export var free_on_death: bool = false` (always defaulting to `false`, leaving dead enemy nodes in the scene tree until room unload), and nearly every enemy authors its own `<archetype>_death_state.gd` with identical timer-then-free logic. While all three bosses (`HarvesterBoss`, `ConduitCentipedeBoss`, `SovereignGlasshouseBoss`) introduce intermediate typed state bases (`HarvesterState`, `CentipedeState`, `SovereignState`), none of the 30 regular enemy archetypes share an intermediate state base or default death state.
- **Inconsistent Attack Data Inheritance:** While 10 archetypes extend `EnemyAttackData` (and 2 use `EnemyAttackData` `.tres` directly), 23 archetypes extend raw `Resource`, duplicating damage/range/cooldown exports without a shared schema.

### 5.3 Global Mutable State & Fragile Runtime Assumptions
- **Static Mutable Pacing Timers Across Enemy Classes:** At least 8 enemy/AI scripts store pack pacing in `static var` physics-frame counters (`CompactorAIController._last_pack_attack_frame`, `BioVatSentinelEnemy._last_charge_frame`, `ChollaBurrEnemy._last_throw_frame`, `TumbleDroneEnemy._last_roll_frame`, `CrateDropperAIController._last_drop_frame`, `JunkHermitAIController._last_slam_frame`, `JunkHermitEnemy._next_shell`, `MirrorLilyAIController._last_glare_frame`, `ScrapMagpieAIController._last_bomb_frame`, `ThumperPylonAIController._last_hoist_frame` / `_last_hoist_by`, `ValveMonkAIController._last_cast_frame`, `WeedWackerAIController._last_charge_frame`). Because these are process-global statics, they leak state across scene reloads, room transitions, and sequential headless tests if frame counts reset or tests run rapidly.
- **Static Mesh/Material Caches Without Lifecycle Cleanup:** Helper/prop scripts (`BarkGolemCrater`, `BarkGolemDebris`, `CompactorScrapPile`, `ThornBush`, `MagnetWenchVfx`, `PollenOrbitPod`, `SapSiphonVfx`, `SprinklerDropletSkin`, `ValveMonkVents`, `CentipedeFx._particle_materials`, `HarvesterFx._glob_mesh`) cache `Mesh` / `Material` instances in `static var`s. While lightweight for GL Compatibility, stale or freed `Material`/`ShaderMaterial` references across scene/theme reloads can be fragile if mutated.
- **String-Substring Archetype Detection in `EnemyAudioController`:** `EnemyAudioController._detect_archetype()` matches `(enemy.scene_file_path + " " + enemy.name).to_lower()` against `ARCHETYPE_MAP` keys (`"glasshouse"`, `"centipede"`, etc.). Dynamically instantiated or renamed test instances whose node name lacks the key and whose `scene_file_path` is empty silently receive `{}` (no SFX).
- **Direct `Engine.time_scale` Mutation in `SovereignVfxController`:** `shatter_dome()` (`sovereign_vfx_controller.gd:248`) sets `Engine.time_scale = SLOW_MOTION_SCALE`, `_end_slow_motion()` (`sovereign_vfx_controller.gd:254`) resets it to `1.0`, and `_process()` handles the `Time.get_ticks_msec()` slow-motion timing (`sovereign_vfx_controller.gd:96-97`). If paused or interrupted outside `_exit_tree()`, this competes with `PerformanceDirector`'s own `Engine.time_scale = 0.0` shader warmup pause.
- **Silent Fallbacks & Hardcoded Node-Path Contracts:** `EnemyBase` uses `@onready` `$HealthComponent`, `$EnemyMovement`, etc., and `HarvesterBoss` / `ConduitCentipedeBoss` / `SovereignGlasshouseBoss` / `ChollaBurrEnemy` / `SaguaroBruiserEnemy` hardcode bone and child mesh names (`"Trapped_Plant"`, `"Seg_03_PlantCore"`, `"Cholla_Load%d"`, `"Bruiser_ArmL"`, `"Sov_Shield%d"`) plus raw `PlayerTank` type checks. Note also `SovereignGlasshouseBoss.call_tendrils()` uses runtime `load(TENDRIL_SCENE)` (`sovereign_glasshouse_boss.gd:250`) rather than preloading, risking a mid-fight hitch on Web/Android.

---

## 6. Follow-Up Recommendations (Architectural Only)

1. **Decouple `Hitbox3D` from `AegisBarrier` via Interface/Group Interceptor:** Replace the direct `AegisBarrier.intercepts(...)` call in `Hitbox3D` with a generic barrier-interceptor protocol querying nodes in `&"attack_barriers"`, and route `GroundStrike` / `GlassLight` / `MirrorPath` hit delivery through a unified damage-delivery helper so barrier blocking is never skipped or duplicated.
2. **Promote Shared VFX & Light Primitives Out of Enemy-Specific Folders:** Move `CentipedeFx` (`scripts/vfx/centipede/centipede_fx.gd`) into a neutral shared module under `scripts/vfx/`, and move `ThornRailSight` beam/strip geometry + `MirrorPath.is_clear()` into `scripts/enemies/conservatory/` or `scripts/combat/` so Floor 3/4 systems do not import Floor 2 enemy scripts or Boss 2 VFX.
3. **Standardize `EnemyBase` & State Boilerplate:**
   - Move `free_on_death` and a default timed death state (or `EnemyBase` death cleanup hook) up to `EnemyBase`.
   - Adopt an intermediate typed state helper (like `SovereignState`) or shared base combat-data contract (`EnemyStats` tags/flags such as `is_boss`, `is_flying`, `healer_immune`) to eliminate hardcoded `is HarvesterBoss` / `is CrateDropperEnemy` / `is PlayerTank` type checks across `LotusTenderEnemy`, `ThumperRing`, `ThornSprout`, and `EnemyTargetSensor`.
4. **Scope Pack/Stagger Timers to the Room/Director Instead of `static var`:** Replace class-level `static var _last_*_frame` globals with an instance-level encounter/pack blackboard on `RoomWaveDirector` (or a per-room `SceneTree` metadata dictionary) so staggered attack pacing cleanly resets on room transitions and headless tests.
5. **Preload Sub-Actors & Replace Substring Audio Lookup:** Preload `sovereign_tendril.tscn` on `SovereignGlasshouseBoss` (and ensure `ShaderWarmupSet` covers `SovereignTendril` + `CentipedeFx` variants), and give `EnemyStats` an explicit `audio_archetype_id: StringName` (with `enemy_id` fallback) instead of substring-scanning `scene_file_path + name` in `EnemyAudioController`.
6. **Unify `Engine.time_scale` Ownership:** Route boss slow-motion hitstop (`SovereignVfxController.shatter_dome()`) through a shared time-scale coordinator (or `CombatJuiceController` / `PerformanceDirector`) so pause menus, shader warmup, and boss phase transitions cannot overwrite each other's `Engine.time_scale`.
