# 01 — Playable Characters Architectural Review

**Milestone:** M2 (Phase 1 — Core Gameplay Systems)  
**Status:** Reviewed  
**Scope:** Playable character forms, coordinator/component hierarchy, state machines, scene & resource contracts, player VFX/juice hooks, and cross-module boundaries.

---

## 1. Scope & Reviewed Inventory

### 1.1 Directly Inspected Directories & Files

| Area | Path | Count / Contents |
| :--- | :--- | :--- |
| **Player Scripts (Root & Shared)** | `forest-return/scripts/player/` | `player_forms.gd`, `player_tank.gd`, `components/` (2), `resources/` (2), `state_machine/` (2) |
| **Form Scripts & States** | `forest-return/scripts/player/{sprout,tank,rose,stalker}/` | `sprout/player_sprout.gd`; `tank/states/` (10); `rose/` (`player_rose.gd`, `rose_bud_mark.gd`, `states/` [3]); `stalker/` (`player_stalker.gd`, `bamboo_grove.gd`, `states/` [2]) |
| **Player Scenes** | `forest-return/scenes/player/` | `tank/player_tank.tscn`, `sprout/player_sprout.tscn`, `rose/player_rose.tscn`, `stalker/player_stalker.tscn` |
| **Player Resources** | `forest-return/resources/player/` | `tank/` (7 `.tres`), `sprout/` (4 `.tres`), `rose/` (8 `.tres`), `stalker/` (8 `.tres`) — 27 total `.tres` files |
| **Player VFX & Juice** | `forest-return/scripts/vfx/` | `combat_juice_controller.gd`, `sprout/sprout_juice_controller.gd`, `tank/` (`tank_aura_controller.gd`, `tank_fx.gd`), `rose/` (`rose_aura_controller.gd`, `rose_fx.gd`, `rose_juice_controller.gd`), `stalker/` (`stalker_aura_controller.gd`, `stalker_fx.gd`, `stalker_juice_controller.gd`) |

### 1.2 Verified Cross-Reference Boundaries

- **Enemy Components Reused / Sensor Coupling:** `forest-return/scripts/enemies/components/enemy_animation_controller.gd`, `hit_flash_controller.gd`, `enemy_target_sensor.gd`; `forest-return/scripts/enemies/enemy_base.gd`
- **Combat & Power Integration:** `forest-return/scripts/combat/hitbox_3d.gd`, `hurtbox_3d.gd`; `forest-return/scripts/powers/player_powers.gd`
- **Core, Camera & Spawning:** `forest-return/scripts/core/coop_session_manager.gd`, `coop_player_spawner.gd`; `forest-return/scripts/camera/isometric_follow_camera.gd`
- **UI, Rooms, Intro & Story:** `forest-return/scripts/ui/game_ui_controller.gd`, `screens/hud_screen.gd`, `components/form_select_button.gd`, `mobile/mobile_controls_overlay.gd`, `dev_tools_overlay.gd`; `forest-return/scripts/rooms/form_pedestal.gd`, `room_run_manager.gd`; `forest-return/scripts/story/story_cast.gd`; `forest-return/scripts/intro/intro_arrival.gd`, `rescue_run.gd`, `form_seed.gd`
- **Shared VFX Factory Dependency:** `forest-return/scripts/vfx/centipede/centipede_fx.gd`

---

## 2. Architectural Structure & Scene/Script Boundaries

### 2.1 Inheritance vs. Composition Model

The playable character layer uses a **single concrete base coordinator (`PlayerTank`) combined with node-based composition and a shared `PlayerStateMachine`**:

1. **Concrete-as-Base Inheritance Chain:**
   - `PlayerTank` (`CharacterBody3D`) serves simultaneously as Form #1 (*The Tank*) and the universal base class for all other playable forms:
     - `PlayerSprout extends PlayerTank` (intro-only fragile form; no heavy/special attacks, emits `fell` when `falls_quietly` is true)
     - `PlayerRose extends PlayerTank` (rapier duelist; adds multi-charge dash pool, `RoseBudMark` stacking, and `bloom()` detonation)
     - `PlayerStalker extends PlayerTank` (spear mid-range form; adds tip-sweetspot `Hitbox3D.adjust_hit` hook, sap joint counter, `burst_bamboo()`, and `BambooGrove` spawning)
   - Parallel inheritance exists in the VFX/audio layer:
     - `CombatJuiceController` (Tank's concrete feedback/SFX controller) is subclassed by `SproutJuiceController`, `RoseJuiceController`, and `StalkerJuiceController`.
     - `TankAuraController` (Tank's bone-attached glow/ring controller) is subclassed by `RoseAuraController` and `StalkerAuraController`.

2. **Node-Based Composition Contract (`.tscn` Layout):**
   All four player scenes (`player_tank.tscn`, `player_sprout.tscn`, `player_rose.tscn`, `player_stalker.tscn`) share an identical child-node skeleton resolved via `@onready` in `PlayerTank`:
   - `CollisionShape3D` (layer `2`, mask `5` = World + Enemy; toggled to `GHOST_MASK = 1` during ghosting)
   - `Visuals/Model` (`.glb` rig)
   - `Hurtbox3D` (layer `16`)
   - `MaulHitbox3D` (`Hitbox3D`, layer `8`, mask `64`) — primary directional/melee hitbox across all forms, even non-maul forms
   - `RadialSlamHitbox3D` (`Hitbox3D`, layer `8`, mask `64`) — 360-degree AoE hitbox
   - `HealthComponent`, `PlayerMovement`, `PlayerInputController`, `PlayerAnimationController` (`EnemyAnimationController`), `HitFlashController`
   - `PlayerStateMachine` containing state child nodes
   - `CombatJuiceController` (swapped per scene to form-specific subclass)
   - Dynamic runtime children added in `PlayerTank._ready()`: `ShockwaveHitbox3D` (`Hitbox3D`), `PlayerPowers`, and optionally `CoopIndicatorRing` (`MeshInstance3D`) + aura child (`TankAuraController` added deferred by `CombatJuiceController`).

### 2.2 State Machine & Per-Form State Composition

`PlayerStateMachine` discovers `PlayerState` children by node name and transitions by `StringName`. All 4 scenes retain **Tank's canonical state node names** so `PlayerTank` and external systems can address states uniformly, while swapping script implementations on specific nodes:

| State Node Name | `player_tank.tscn` | `player_sprout.tscn` | `player_rose.tscn` | `player_stalker.tscn` |
| :--- | :--- | :--- | :--- | :--- |
| `Idle_Combat` | `TankIdleState` | `TankIdleState` | `TankIdleState` | `TankIdleState` |
| `Move_Run` | `TankMoveRunState` | `TankMoveRunState` | `TankMoveRunState` | `TankMoveRunState` |
| `Dash_RootStep` | `TankDashRootStepState` | `TankDashRootStepState` | `RoseDashPetalStepState` | `TankDashRootStepState` |
| `Combo_Attack` | `TankComboAttackState` | `TankComboAttackState` | `TankComboAttackState` | `TankComboAttackState` |
| `Heavy_Charge` | `TankHeavyChargeState` | *(omitted)* | `TankHeavyChargeState` | `TankHeavyChargeState` |
| `Heavy_ReleaseSlam` | `TankHeavyReleaseSlamState` | *(omitted)* | `RoseHeavyLanceState` | `StalkerHeavyVaultState` |
| `Special_RootSlam` | `TankSpecialRootSlamState` | *(omitted)* | `RoseSpecialTempestState` | `StalkerSpecialGroveState` |
| `Hit_Heavy` | `TankHitHeavyState` | `TankHitHeavyState` | `TankHitHeavyState` | `TankHitHeavyState` |
| `Death_Collapse` | `TankDeathState` | `TankDeathState` | `TankDeathState` | `TankDeathState` |
| `Rebirth_Rise` | `TankRebirthState` | `TankRebirthState` | `TankRebirthState` | `TankRebirthState` |

### 2.3 Placeholder-and-Swap Scene Boundary (`PlayerForms`)

Levels (`floor*_run.tscn`, `base_level.tscn`, boss arenas) are authored with `player_tank.tscn` as a placeholder node. During `PlayerTank._ready()`, `PlayerForms.replace_placeholder(self)` checks if `stats.form_id == &"tank_strong"` and if the player's selected form differs; if so, it defers `PlayerForms.swap(old, form_id)` to instantiate the chosen `.tscn`, copy HP ratio/invulnerability/index/transform, and manually rebind downstream scene references (`IsometricFollowCamera`, `EnemyBase.sensor`, ancestor `player` fields, and `GameUIController.rebind_player()`).

---

## 3. Key Components

### 3.1 Core Player Scripts & Data Resources

| Symbol (`class_name`) | File Path | Responsibility |
| :--- | :--- | :--- |
| `PlayerForms` | `forest-return/scripts/player/player_forms.gd` | Static form registry (`TANK`, `STALKER`, `ROSE`, `SPROUT`), unlock rules (`UNLOCKS`, `story_locks`), per-slot selection (`_selected`), UI copy (`INFO`), and runtime `swap()` / `replace_placeholder()` |
| `PlayerTank` | `forest-return/scripts/player/player_tank.gd` | Base `CharacterBody3D` coordinator; owns components, hitboxes, cooldowns, counter/perfect-dodge window, ghosting mask, aim assist, Second Life revive, and `combat_vfx_event` / `attack_landed` / `player_died` signals |
| `PlayerMovement` | `forest-return/scripts/player/components/player_movement.gd` | Horizontal acceleration/friction, impulse decay/braking, knockback resistance, facing interpolation, gravity, and hazard slow multiplier tracking (`_slow_sources`) |
| `PlayerInputController` | `forest-return/scripts/player/components/player_input_controller.gd` | Action buffering (`attack_light`, `attack_heavy`, `dash`, `special`), camera-plane WASD/stick projection, twin-stick & mouse-raycast aiming, co-op action prefixing (`p1_*`/`p2_*`), mobile virtual input, and automated test simulation hooks |
| `PlayerStats` | `forest-return/scripts/player/resources/player_stats.gd` | Per-form balancing resource (vitals, locomotion, dash, charge/special timings, aim assist, counter window, reaction durations, HUD label/icons) |
| `PlayerAttackData` | `forest-return/scripts/player/resources/player_attack_data.gd` | Data-driven swing definition (damage, poise, knockback, hit-stop, cancel windows, lunge speed/friction, optional `hitbox_size`, `use_radial_hitbox`, `hit_count` / `multi_hit_interval`) + `HitData` factory |
| `PlayerStateMachine` | `forest-return/scripts/player/state_machine/player_state_machine.gd` | State dictionary registry, `enter`/`exit`/`update`/`physics_update` lifecycle, `state_changed` signal |
| `PlayerState` | `forest-return/scripts/player/state_machine/player_state.gd` | Abstract state base with `has_super_armor()` contract |

### 3.2 Form Subclasses, Helpers & Per-Form Resources

| Form | Coordinator & Helpers | Form-Specific States | Scenes & Resources |
| :--- | :--- | :--- | :--- |
| **Tank** (`&"tank_strong"`) | `PlayerTank` | `TankIdleState`, `TankMoveRunState`, `TankDashRootStepState`, `TankComboAttackState`, `TankHeavyChargeState`, `TankHeavyReleaseSlamState`, `TankSpecialRootSlamState`, `TankHitHeavyState`, `TankDeathState`, `TankRebirthState` | `scenes/player/tank/player_tank.tscn`; `resources/player/tank/` (`tank_stats.tres`, 3 combos, dash uppercut, heavy timber breaker, special root slam) |
| **Sprout** (`&"sprout"`) | `PlayerSprout` (`fell` signal, `falls_quietly`, no-op shockwave) | Reuses 7 Tank states (no Heavy/Special states) | `scenes/player/sprout/player_sprout.tscn`; `resources/player/sprout/` (`sprout_stats.tres`, 3 punches) |
| **Rose** (`&"rose_fast"`) | `PlayerRose`, `RoseBudMark` (attaches to `EnemyBase`, max 5 buds, AoE splash & heal on `bloom()`) | `RoseDashPetalStepState`, `RoseHeavyLanceState`, `RoseSpecialTempestState` (+ 7 Tank states) | `scenes/player/rose/player_rose.tscn`; `resources/player/rose/` (`rose_stats.tres`, 4 combos including multi-hit `flurry` & `pirouette`, dash fleche, heavy lance, special tempest) |
| **Stalker** (`&"stalker_mid"`) | `PlayerStalker` (`joints_changed` signal, tip sweetspot, `burst_bamboo()`), `BambooGrove` (persistent AoE ring pushing enemies) | `StalkerHeavyVaultState`, `StalkerSpecialGroveState` (+ 8 Tank states) | `scenes/player/stalker/player_stalker.tscn`; `resources/player/stalker/` (`stalker_stats.tres`, 4 combos including radial multi-hit `whirl`, dash low reap, heavy vault strike, special grove burst) |

### 3.3 Player VFX & Juice Controllers

| Script (`class_name`) | Path | Role |
| :--- | :--- | :--- |
| `CombatJuiceController` | `forest-return/scripts/vfx/combat_juice_controller.gd` | Listens to `combat_vfx_event`, `hit_stop_requested`, `charge_progress_changed`; drives `TankFx`, `CentipedeFx`, `Engine.time_scale` hit-stop/slow-mo, `IsometricFollowCamera` shake/punch/FOV, squash-and-stretch, and 8-channel `AudioStreamPlayer` SFX pool |
| `SproutJuiceController` | `forest-return/scripts/vfx/sprout/sprout_juice_controller.gd` | Overrides SFX voice & tones down camera shake/VFX for Sprout |
| `RoseJuiceController` / `StalkerJuiceController` | `forest-return/scripts/vfx/{rose,stalker}/*_juice_controller.gd` | Overrides `_voice()`, `_on_vfx_event()`, and `_fx_*()` hooks for Rose petals/blooms and Stalker tip-hits/bamboo |
| `TankAuraController`, `RoseAuraController`, `StalkerAuraController` | `forest-return/scripts/vfx/{tank,rose,stalker}/*_aura_controller.gd` | Per-instance glow material duplication (`RuneGlow`, `SapGlow`, `EyeGlow`), weapon bone motes, `fx_charge_ring.gdshader` ground charge ring, footfall dust, Rose drift petals, Stalker joint fireflies |
| `TankFx`, `RoseFx`, `StalkerFx` | `forest-return/scripts/vfx/{tank,rose,stalker}/*_fx.gd` | Stateless one-shot effect factories (meshes, shaders, bursts) delegating primitive geometry/particles to `CentipedeFx` |

---

## 4. Cross-Module Dependencies & Data/Signal Flow

### 4.1 Gameplay & Feedback Signal Flow

```text
CoopSessionManager (Autoload)
  │  p1_*/p2_* InputMap + joypad slot IDs
  ▼
PlayerInputController ──► PlayerStateMachine (Tank / Rose / Stalker states)
                               │
        ┌──────────────────────┼──────────────────────────┐
        ▼                      ▼                          ▼
  PlayerMovement       MaulHitbox3D / RadialSlam    PlayerTank signals:
  (CharacterBody3D)    / ShockwaveHitbox3D          • combat_vfx_event
                               │                    • hit_stop_requested
                               ▼                    • charge_progress_changed
                         Hurtbox3D (Enemy)          • attack_landed
                               │                    • perfect_dodge_performed
                               ▼                    • player_died / fell
                    Hitbox3D.hit_landed ──► PlayerTank._on_attack_hit_landed
                                                   │
                 ┌─────────────────────────────────┼────────────────────────────┐
                 ▼                                 ▼                            ▼
        PlayerPowers (child)            CombatJuiceController        GameUIController / HudScreen
        (reads RunPowers/RunCharms;     (TankAuraController,         (HP, portraits, dash pips,
         spawns BramblePatch,            IsometricFollowCamera,       special CD, nemesis tracking)
         AcidMossPuddle, etc.)           Engine.time_scale, SFX)
```

### 4.2 External Consumers of Player Types

- **Combat & Enemy AI:** `EnemyTargetSensor._is_target_dead()` (`scripts/enemies/components/enemy_target_sensor.gd`) explicitly checks `node is PlayerTank` to inspect `health.is_dead`. `Hitbox3D._is_stopped_by_barrier()` checks `attacker.is_in_group(&"player")` and delegates to `AegisBarrier.intercepts()`.
- **Camera & Co-op Spawning:** `IsometricFollowCamera` tracks group `&"player"` and checks `n3 is PlayerTank` for dead-player exclusion; `CoopPlayerSpawner` instantiates P2 via `PlayerForms.get_scene(PlayerForms.get_selected(1))`, attaches it beside P1, and invokes `revive_at()` on room clear.
- **Hub, Intro & Story:** `FormPedestal` (`scripts/rooms/form_pedestal.gd`) checks `PlayerForms.is_unlocked()`, triggers `PlayerForms.swap()`, and forces `&"Rebirth_Rise"`. `IntroArrival` (`scripts/intro/intro_arrival.gd`) and `RescueRun` (`scripts/intro/rescue_run.gd`) directly toggle `PlayerForms.story_locks`, swap to `PlayerForms.SPROUT` or `PlayerForms.STALKER`, disable `_process`/`_physics_process` on the player, and call `anim_controller.play()` directly during cutscenes. `StoryCast` reads `PlayerForms.get_selected(0)` and `PlayerForms.INFO`.

---

## 5. High-Level Issues, Coupling Smells & Architectural Risks

### 5.1 Tank-as-Universal-Base Inheritance Inversion
- **Evidence:** `PlayerSprout`, `PlayerRose`, and `PlayerStalker` all `extend PlayerTank` (`scripts/player/player_tank.gd`), and all 4 `.tscn` scenes embed Tank's node names (`MaulHitbox3D`, `RadialSlamHitbox3D`, `Dash_RootStep`, `Heavy_ReleaseSlam`, `Special_RootSlam`).
- **Impact:**
  - Every non-Tank form inherits Tank mechanics and boilerplate it does not use (e.g., `PlayerSprout` allocates `ShockwaveHitbox3D` in `_ready()` and overrides `activate_shockwave()` as a no-op; `PlayerTank._apply_hit_rewards()` hardcodes Tank's `RootBindEffect` and `TankComboAttackState` uppercut launch).
  - External systems (`PlayerPowers._on_attack_landed()`, `EnemyTargetSensor`, `HudScreen`, `MobileControlsOverlay`, `CoopPlayerSpawner`) type against `PlayerTank` and inspect Tank-specific state names (`&"Heavy_ReleaseSlam"`, `&"Special_RootSlam"`, `&"Dash_RootStep"`) or private fields (`_special_cooldown_remaining`), locking future forms into Tank's state naming and node topology.
  - `PlayerStalker` overrides `_apply_hit_rewards()` by checking `StalkerSpecialGroveState` and falling back to `super()`, whereas `PlayerRose` completely overrides `_apply_hit_rewards()` and duplicates `_special_cooldown_remaining` refund logic—diverging maintenance paths for shared combat hooks.

### 5.2 Deferred Placeholder-Swap Race & Fragile Tree Rebinding
- **Evidence:** `PlayerTank._ready()` calls `PlayerForms.replace_placeholder(self)` (`scripts/player/player_forms.gd`), which defers `swap()` via `_replace_later.call_deferred(player)`. Meanwhile, `RoomRunManager._ready()` synchronously caches `player` and calls `CoopPlayerSpawner.ensure_coop_players()`, `GameUIController._ready()` defers `_bind_scene_systems()`, and `IntroArrival._ready()` explicitly executes two `await get_tree().process_frame` yields plus a `PerformanceDirector` poll before calling `PlayerForms.swap(..., PlayerForms.SPROUT)`.
- **Impact:** Multiple systems race on frame-0 initialization against the deferred swap. Furthermore, `PlayerForms.swap()` rebinds references by walking ancestors (`while holder != null`) for any `player` property and scanning `holder.get_children()` for `GameUIController`, which silently fails if a scene nests UI or room controllers in sibling branches or non-ancestor containers.

### 5.3 Shared Sub-Resource Collision Shape Mutation in Co-op
- **Evidence:** `PlayerTank.fit_hitbox(attack)` mutates `(maul_hitbox.get_child(0) as CollisionShape3D).shape` (`BoxShape3D.size`) in place at runtime. In `forest-return/scenes/player/stalker/player_stalker.tscn`, `BoxShape3D_maul` has `resource_local_to_scene = true`, **but `player_tank.tscn`, `player_sprout.tscn`, and `player_rose.tscn` do not**.
- **Impact:** If two players in local co-op select the same form (`Tank`, `Rose`, or `Sprout`), `fit_hitbox()` on one player will mutate the shared `BoxShape3D` used by the other player's `MaulHitbox3D` whenever attacks with distinct `hitbox_size` execute concurrently.

### 5.4 Bidirectional Cross-Domain Coupling (Enemy ↔ Player ↔ Boss VFX)
- **Evidence:**
  - All 4 player scenes reuse `EnemyAnimationController` and `HitFlashController` directly from `forest-return/scripts/enemies/components/`.
  - All player VFX scripts (`TankFx`, `TankAuraController`, `RoseFx`, `RoseAuraController`, `RoseJuiceController`, `StalkerFx`, `StalkerAuraController`, `StalkerJuiceController`, `SproutJuiceController`, `CombatJuiceController`), as well as gameplay scripts (`RoseBudMark`, `BambooGrove`, and `PlayerTank._use_second_life()`), directly invoke `CentipedeFx` (`forest-return/scripts/vfx/centipede/centipede_fx.gd`), a floor-2 boss VFX script.
  - `PlayerTank._use_second_life()` bypasses `combat_vfx_event` and directly spawns `CentipedeFx` and `FloatingDamageNumber3D` from gameplay logic.
- **Impact:** A change to enemy animation/flash components or to Conduit-Centipede's boss VFX script can break every playable character, and `CombatJuiceController` cannot cleanly disable or intercept Second Life VFX.

### 5.5 Fragmented Form Registry & Static Global State
- **Evidence:** Per-form metadata is split across five disconnected locations: `PlayerForms.INFO` / `UNLOCKS` / `HINTS` (`player_forms.gd`), `PlayerStats` `.tres` files, `FormSelectButton.PORTRAITS` (`scripts/ui/components/form_select_button.gd`), `FormPedestal.MODELS` (`scripts/rooms/form_pedestal.gd`), and `FormSeed.MODELS` / `LIGHTS` (`scripts/intro/form_seed.gd`). In addition, `PlayerForms` stores mutable static globals (`story_locks`, `_selected`) and directly queries `StoryState`, `IntroState`, and `SceneTree.root.get_node_or_null(^"CoopSessionManager")`.
- **Impact:** Adding a 4th playable form requires editing multiple hardcoded dictionaries across player, UI, room, and intro scripts, and static `PlayerForms._selected` / `story_locks` state can leak across runs or headless tests if not explicitly reset.

### 5.6 Global `Engine.time_scale` Contention in `CombatJuiceController`
- **Evidence:** `CombatJuiceController` (`scripts/vfx/combat_juice_controller.gd`) directly assigns `Engine.time_scale` (`hit_stop_time_scale = 0.03`, `SLOW_MOTION_SCALE = 0.35`) and polls `Time.get_ticks_msec()` in an `await get_tree().process_frame` loop before resetting `Engine.time_scale = 1.0`.
- **Impact:** In 2-player co-op, two independent `CombatJuiceController` instances can overlap and overwrite each other's `Engine.time_scale` or conflict with `PerformanceDirector`'s shader-warmup pause (`Engine.time_scale = 0.0`).

---

## 6. Follow-Up Recommendations (Architectural Only)

1. **Extract a Neutral `PlayerBase` Coordinator & `PlayerFormDefinition` Resource:** Separate shared locomotion, input, health, hitbox/hurtbox wiring, and state machine orchestration into a neutral `PlayerBase` (or composition root) instead of inheriting from `PlayerTank`. Consolidate per-form metadata (scene, stats, portrait, statue model/clip, seed model, unlock condition, HUD copy) into a single `PlayerFormData` resource registry.
2. **Replace Deferred Placeholder Swapping with Explicit Spawn Resolution:** Have `RoomRunManager`, boss arenas, and `CoopPlayerSpawner` instantiate the selected form scene directly at a player spawn marker rather than instantiating `player_tank.tscn` only to tear it down and rebind tree pointers a frame later.
3. **Unify Shared VFX Primitives & Isolate `Engine.time_scale`:** Move `CentipedeFx`'s generic billboard/shader/burst helpers into a neutral `scripts/vfx/shared_fx.gd` utility, route `PlayerTank._use_second_life()` through `combat_vfx_event`, and centralize hit-stop requests in a single coordinator (or `PerformanceDirector`) so co-op players and loading/warmup pauses cannot contend over `Engine.time_scale`.
4. **Promote Shared Animation/Flash Components & Localize Dynamic Hitbox Shapes:** Relocate `EnemyAnimationController` and `HitFlashController` (or alias neutral base classes) into `scripts/combat/` or `scripts/shared/`, and mark `MaulHitbox3D`'s `BoxShape3D` `resource_local_to_scene = true` (or duplicate it in `PlayerTank._ready()`) across all player `.tscn` files for safe same-form co-op.
