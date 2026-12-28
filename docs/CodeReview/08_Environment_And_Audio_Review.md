# 08 — Environment Mechanics & Audio Pipeline Architectural Review

**Phase:** Phase 2C — Environment Mechanics & Audio Pipeline  
**Status:** Reviewed  
**Project:** `forest-return/` (Godot `4.7.2`, `GL Compatibility`, `Jolt Physics`)  
**Scope:** `forest-return/scripts/environment/` (10 `.gd`), `forest-return/scenes/environment/` (31 `.tscn`), `forest-return/scripts/audio/` (4 `.gd`), and `forest-return/default_bus_layout.tres`.

---

## 1. Scope & Reviewed Inventory

| Domain | Verified Path | Inventory Summary |
| :--- | :--- | :--- |
| **Floor Room Controllers** | `forest-return/scripts/environment/floor{1,2,3,4}_room.gd` | `Floor1Room` (base) + `Floor2Room`, `Floor3Room`, `Floor4Room` (subclasses driving animated props, gates, dust/petals/sand, and wave-drop cues) |
| **Interactive Environment Mechanics** | `forest-return/scripts/environment/` (6 `.gd`) | `BreakableProp` (15 prop kinds), `CrusherPit`, `PressureVent`, `NoonCycle`, `ShadeCover`, `PlantExperiments` |
| **Environment Scenes** | `forest-return/scenes/environment/` (31 `.tscn`) | `experiments/` (3: `test_pot`, `sprout_garden`, `graft_rig`), `floor1/` (5), `floor2/` (5), `floor3/` (5), `floor4/` (13) |
| **Audio Pipeline & Bus Layout** | `forest-return/scripts/audio/` (4 `.gd`), `forest-return/default_bus_layout.tres` | `AudioMonitor` (Autoload), `EnemyAudioController`, `RoomAudioDirector`, `UIAudioHelper`, and 8-bus `AudioBusLayout` (`Master` + `Music`, `Ambience`, `SFX` -> `Foley`/`Impacts`, `UI`, `Voice`) |

---

## 2. Architectural Structure & Scene/Script Boundaries

### 2.1 Floor Room Visual Hierarchy (`Floor1Room` → `Floor2Room` / `Floor3Room` / `Floor4Room`)
Every combat room scene attaches a floor-specific room controller:
- **`Floor1Room` (`Node3D`):** Acts as the concrete base class for all four floors. Wires `Doors/Gate_*` lamp materials to `RoomExitDoor.look_changed`, animates `Animated/{Fan,Bale,Flap,Claw}*`, spawns ambient dust particles, and implements `on_wave_started()` → `rattle_chutes()`.
- **`Floor2Room`, `Floor3Room`, `Floor4Room` (`extends Floor1Room`):** Override `rattle_chutes()` for floor-specific wave reactions (steam bursts, swaying chandeliers/petals, blown sand) and disable shadow casting on glass/fluid/scenery meshes (`Floor4Room` also toggles clutter shadows on `NoonCycle.warned`/`cooled` so every dark patch on the floor is guaranteed to be a safe `ShadeCover`).

### 2.2 Interactive Environment Hazards & Props
- **`BreakableProp` (`StaticBody3D`):** Unified 15-variant (`Kind` enum) smashable prop supporting hit reception (`Hurtbox3D`), dash/charge ramming (`_physics_process` proximity + `FAST_STATES`), seed/heal drops (`SEEDS`, `PickupDrop`), oil-barrel blasts (`_blast`), Floor 2 sap spills (`AcidMossPuddle`), and Floor 4 water-barrel soaking (`NoonCycle.soak`).
- **`CrusherPit` (`Node3D`):** Floor 1 hazard that slides walking enemies around its rim (`_slide_along_rim`), destroys knocked-back or `is_out_of_control` enemies (or deals `heavy_damage` to high-HP/boss enemies), and damages walking players while letting dashing/slamming players cross safely (`SAFE_PLAYER_STATES`).
- **`PressureVent` (`Node3D`, group `&"pressure_vent"`):** Floor 2 timed steam shaft that players can strike early (`strike` / `turn_over`) to convert into a gold, player-safe, higher-damage blast; also triggered externally by `ValveMonkEnemy` (`trigger`).
- **`NoonCycle` + `ShadeCover` (Floor 4):** `NoonCycle` (`group &"noon_cycle"`) cycles `CALM → WARNING → FLARE` while enemies live, tilting the room's `DirectionalLight3D`, tinting a procedural `HotSand` floor mesh, and burning any unshaded/unsoaked actor. `ShadeCover` (`group &"shade_cover"`, `&"cover"`, optionally `&"breakable"`) renders raycast-clipped `ShadeStrip` planes whose exact footprint matches `shades(point, toward)`.
- **`PlantExperiments` (`RefCounted`):** Populates `1..3` random breakable plant experiments onto `InteriorSlots/GardenSlots/*` markers whenever `RoomRunManager.load_room()` runs.

### 2.3 Audio Pipeline & Bus Routing (`default_bus_layout.tres`, `scripts/audio/`)
- **8-Bus Mix (`default_bus_layout.tres`):** `Master` (with `AudioEffectLimiter` at `-0.5 dB`) receives `Music` (`-2 dB`), `Ambience` (`-6 dB`), `SFX` (`0 dB`, with child buses `Foley` `-2 dB` and `Impacts` `0 dB`), `UI` (`-3 dB`), and `Voice` (`0 dB`). `GameSettings` scales `Music` under `MUSIC` and `SFX`/`UI`/`Voice`/`Ambience` under `SOUND`.
- **Four-Tier Audio Ownership:**
  1. `RoomAudioDirector` (scene child): Dual looping `AudioStreamPlayer`s for `Ambience` and `Music` with `fade_out_music()`.
  2. `EnemyAudioController` (auto-attached by `EnemyBase`): 4 pooled `AudioStreamPlayer3D`s + 1 looping player mapped via `ARCHETYPE_MAP` (34 archetypes).
  3. `UIAudioHelper` (`RefCounted`): Fire-and-forget `UI`-bus `AudioStreamPlayer` helper (`finished.connect(p.queue_free)`).
  4. `AudioMonitor` (Autoload): Global `SceneTree.node_added` watcher + per-frame `poll_now()` tracker hosting `F4` `AudioAuditPanel`.

---

## 3. Key Components

| Component (`class_name`) | Path | Role |
| :--- | :--- | :--- |
| `Floor1Room`..`Floor4Room` | `scripts/environment/floor{1,2,3,4}_room.gd` | Floor-specific room animation, door lamp sync, shadow management, and wave-start visual cues. |
| `BreakableProp` | `scripts/environment/breakable_prop.gd` | 15-kind smashable prop (crates, oil/water barrels, terrariums, sap canisters, plant experiments). |
| `CrusherPit` | `scripts/environment/crusher_pit.gd` | Floor 1 instant-kill pit for knocked-back/out-of-control enemies with rim-slide AI safety. |
| `PressureVent` | `scripts/environment/pressure_vent.gd` | Floor 2 timed/player-convertible steam vent shared with `ValveMonkEnemy`. |
| `NoonCycle` / `ShadeCover` | `scripts/environment/{noon_cycle,shade_cover}.gd` | Floor 4 solar-flare burn cycle and raycast-clipped breakable shade strips. |
| `PlantExperiments` | `scripts/environment/plant_experiments.gd` | Randomizes `1..3` seed-bearing plant experiments per combat room. |
| `RoomAudioDirector` / `UIAudioHelper` | `scripts/audio/{room_audio_director,ui_audio_helper}.gd` | Scene music/ambience loop controller and static UI SFX player. |
| `EnemyAudioController` / `AudioMonitor` | `scripts/audio/{enemy_audio_controller,audio_monitor}.gd` | Spatial enemy SFX router and global playback coverage monitor. |

---

## 4. High-Level Issues, Coupling Smells & Architectural Risks

### 4.1 Concrete-as-Base Inheritance in Floor Room Scripts (`Floor2/3/4Room extends Floor1Room`)
- **Evidence:** `Floor2Room`, `Floor3Room`, and `Floor4Room` all `extend Floor1Room` (`scripts/environment/floor{2,3,4}_room.gd`), inheriting Floor 1's `Fan`/`Bale`/`Flap`/`Claw` scanner, `_add_dust()`, and Floor-1-specific `rattle_chutes()` method name.
- **Risk:** Every Floor 2–4 room unnecessarily runs Floor 1's `_add_dust()` and node-name checks in `super()`, and `RoomRunManager`'s `on_wave_started()` still routes through `rattle_chutes()`.

### 4.2 Unguarded `SceneTree` Timers & Unfreed Audio Players in Environment Scripts
- **Evidence:**
  - `CrusherPit._crush()` (`scripts/environment/crusher_pit.gd:96`) and `PressureVent._settle()` (`scripts/environment/pressure_vent.gd:173`) connect `get_tree().create_timer(...).timeout` to lambdas that access `_swallowed` / `_hurtbox` without checking `is_instance_valid(self)` — risking freed-object errors if the player exits the room within `1.0s` / `4.0s`.
  - `BreakableProp._play()` (`scripts/environment/breakable_prop.gd:249-255`) spawns an `AudioStreamPlayer3D` without `finished.connect(player.queue_free)` (relying on `BreakableProp` freeing itself after `1.6s`).

### 4.3 Runtime `load()` & Cross-Floor Coupling in `BreakableProp` and `NoonCycle`
- **Evidence:**
  - `BreakableProp` (`scripts/environment/breakable_prop.gd:22,102`) executes runtime `load("res://resources/enemies/mulch_spitter/mulch_spitter_lob.tres")` when a `SAP_CANISTER` shatters — coupling a Floor 2 environment prop to a Floor 1 enemy resource instead of preloading `resources/powers/slick_step_puddle.tres` (or a shared puddle resource).
  - `BreakableProp._physics_process()` and `ShadeCover._physics_process()` duplicate enemy-group proximity scans and hardcode state-machine string names (`FAST_STATES`, `[&"Charge_Run", &"Roll_AttackLoop"]`).
  - `BreakableProp`, `CrusherPit`, `NoonCycle`, `PressureVent`, `ShadeCover`, and `Floor1Room`–`Floor4Room` still call `CentipedeFx` directly instead of `SharedFx`.
  - `NoonCycle` (Floor 4) preloads Floor 3's `biovat_laser_charge.wav` and Boss 3's `glasshouse_p1_beam_sweep.wav`; `CrusherPit` (Floor 1) preloads `compactor_bite_impact.wav`.

### 4.4 Duplicated `AudioStreamWAV` Loop Workaround & Unconditional `AudioMonitor` Polling
- **Evidence:** The identical 8-line `AudioStreamWAV` `loop_end` / `LOOP_FORWARD` fix is duplicated across `RoomAudioDirector._ensure_loop()`, `MotherTree._spawn_hub_loop()`, `CombatJuiceController._create_sfx_pool()`, and `EnemyAudioController._start_loop()`.
- **Evidence:** `AudioMonitor` (Autoload) runs `poll_now()` every `_process()` frame and hooks `SceneTree.node_added` in all builds (including release/mobile) solely to feed the `F4` `AudioAuditPanel`.

---

## 5. Follow-Up Recommendations (Architectural Only)

1. **Extract `FloorRoomBase` & Shared Audio Loop Helper:** Extract gate-lamp wiring and `on_wave_started()` into a neutral `FloorRoomBase` so `Floor1Room`–`Floor4Room` only run their own floor's props/particles; extract `AudioUtil.ensure_wav_loop(stream)` to eliminate the 4x duplicated `AudioStreamWAV` loop workaround.
2. **Replace `get_tree().create_timer()` With Node-Bound Tweens:** In `CrusherPit._crush()` and `PressureVent._settle()`, use `create_tween().tween_interval(...)` (auto-cancelled on `queue_free()`) instead of `get_tree().create_timer()`.
3. **Eliminate Runtime `load()` in `BreakableProp` & Gate `AudioMonitor`:** Preload `slick_step_puddle.tres` (or a shared puddle resource) in `BreakableProp`, migrate environment scripts from `CentipedeFx` to `SharedFx`, and gate `AudioMonitor`'s per-frame `poll_now()` / `AudioAuditPanel` behind `OS.is_debug_build()` (or an explicit `enable_monitoring` toggle) for release exports.
