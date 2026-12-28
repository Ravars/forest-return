# 07 — Hub, Intro, Story, NPC & Rat Allies Architectural Review

**Phase:** Phase 2B — Hub, Intro, Story, NPC & Rat Allies  
**Status:** Reviewed  
**Project:** `forest-return/` (Godot `4.7.2`, `GL Compatibility`, `Jolt Physics`)  
**Scope:** `forest-return/scripts/{hub,intro,story,npc,allies}/*`, `forest-return/scenes/{hub,intro,npc,allies}/*` (+ `scenes/rooms/base_level.tscn` hub host), and `forest-return/resources/{intro,story,allies}/*`.

---

## 1. Scope & Reviewed Inventory

| Domain | Verified Path | Inventory Summary |
| :--- | :--- | :--- |
| **Hub Garden & Mother Tree** | `forest-return/scripts/hub/` (6 `.gd`), `scenes/hub/` (empty, `0` `.tscn`), `scenes/rooms/base_level.tscn` | `HubGarden`, `HubLife`, `HubArea`, `HubBed`, `HubSpot`, `MotherTree` (all hosted inside `scenes/rooms/base_level.tscn`) |
| **Intro, Rescue & Seed Film** | `forest-return/scripts/intro/` (13 `.gd`), `scenes/intro/` (7 `.tscn`), `resources/intro/` (8 `.tres`) | `IntroState`, `IntroRun`, `IntroArrival`, `RescueRun`, `CaptiveRoom`, `CaptivePod`, `SeedFilm`, `FormSeed`, `HubTravel`, `IntroCurtain`, `IntroGate`, `IntroPipe`, `OrderedRoomPool` |
| **Story & Narrative System** | `forest-return/scripts/story/` (6 `.gd`), `resources/story/` (7 `.tres`) | `StoryDirector`, `StoryState`, `StoryCatalog`, `StoryCast`, `StoryBeat`, `StoryCondition` |
| **NPC (`04-CLN`)** | `forest-return/scripts/npc/cleanup_robot.gd`, `scenes/npc/cleanup_robot.tscn` | `CleanupRobot` (intro cutscene actor with procedural wheel/tread/brush kinematics) |
| **Rat Allies** | `forest-return/scripts/allies/rats/` (6 `.gd`), `scenes/allies/rats/` (3 `.tscn`), `resources/allies/rats/` (15 `.tres`) | `RatCharacter`, `RatNpc`, `RatKit`, `RatOutfit`, `RatProp`, `RatGallery` |

---

## 2. Architectural Structure & Scene/Script Boundaries

### 2.1 Hub Persistence vs. Presentation Split (`HubGarden` / `HubLife`)
The hub separates **persistent state** from **3D presentation**:
- **`HubGarden` (`RefCounted` static store, `user://garden.cfg`):** Persists brought-home `scrap`/`seeds`, cleared trash areas (`_cleared`), planted bed ages (`_trees`), and `_was_away` (incrementing tree age on hub return via `come_back()`). Computes normalized `life()` in `[0.0, 1.0]`.
- **`HubLife` (`Node` in `base_level.tscn`):** Reads `HubGarden`, connects to sibling `../Areas` (`HubArea`) and `../Beds` (`HubBed`), drives `MotherTree.show_life()`, paints a `68×44` `ImageTexture` (`RG8` moss + earth life map) onto `hub_floor.tres`, scatters up to `420` `MultiMeshInstance3D` grass tufts, and smoothly shifts `IsometricFollowCamera` toward the Mother Tree.
- **`HubSpot` (`Area3D` dwell ring):** Button-less dwell payment trigger shared by `HubArea` (scrap) and `HubBed` (seeds), using `fx_charge_ring.gdshader` and `RewardPod` 3D sign helpers.
- **`MotherTree` (`Node3D`):** Controls 3 visual growth stages (`STAGES = [0.12, 0.38, 0.70]`), sap shader glow, and 4 looping spatial `AudioStreamPlayer3D` beds.

### 2.2 Campaign Intro & Rescue Pipeline (`scripts/intro/`)
The new-game campaign spans three sequential scenes orchestrated via `IntroState` and `HubTravel`:
1. **Run 1 (`IntroRun` in `scenes/intro/intro_run.tscn`):** Unwinnable ambush as `PlayerSprout` (`falls_quietly = true`), transitioning through `Phase { WAKE, CORRIDOR, AMBUSH, FALLEN, ROBOT, PIPE, LEAVING }`. When the Sprout falls, `CleanupRobot` drags the limp model into the chute and `HubTravel.fall()` streams `base_level.tscn` in the background during `IntroPipe` before calling `PerformanceDirector.change_scene_quietly()`.
2. **Hub Arrival (`IntroArrival` in `base_level.tscn`):** Checks `IntroState.arriving` (`LESSON`, `FELL`, `RESCUED`), swaps the placeholder player to `PlayerSprout`, drops them from the ceiling chute, plays the matching `StoryBeat` (`intro_reveal`, `intro_again`, `intro_sprouting`), and on `RESCUED` performs the `_grow_up()` sequence swapping to `PlayerForms.STALKER`.
3. **Run 2 (`RescueRun extends RoomRunManager` in `scenes/intro/rescue_run.tscn`):** Overrides `RoomRunManager` for a 3-room ordered rescue (`OrderedRoomPool`) with progressive damage reduction per attempt (`FIRST_TRY = 0.75` down to `EASIEST = 0.35`), ending in `CaptiveRoom` / `CaptivePod` and leaping down the chute with `FormSeed`.
4. **Post-Boss Unlock Cinematic (`SeedFilm` in `scenes/intro/seed_film.tscn`):** Instantiated *on top of* a paused boss arena by `GameUIController.play_seed_film()`, hiding sibling `Node3D`s while showing the freed form's seed travel down `IntroPipe` to the Mother Tree, then restoring the paused arena.

### 2.3 Data-Driven Narrative Layer (`scripts/story/`)
- **`StoryState` (`RefCounted`, `user://story.cfg`):** Dual-scoped event counter (`_ever` and `_this_run` keyed by `"fact"` and `"fact/about"`), told-beat registry (`_told`), and `last_killer`.
- **`StoryCatalog` (`RefCounted`):** Auto-discovers all `*.tres` under `res://resources/story/` via `ResourceLoader.list_directory()` (export-safe), ranks matching beats by `priority * 2 + (1 if about != "" else 0)`, and exposes `find_problems()` for `tests/test_story.gd`.
- **`StoryDirector` (`Node` on `GameUIController`):** Receives gameplay hooks (`on_room_loaded`, `on_room_cleared`, `on_hideout_entered`, `on_hub_entered`, `on_boss_met`, `on_boss_beaten`, `on_all_players_died`), debounces delayed beats via `_ticket`, pauses `SceneTree`, and drives `StoryScreen`.

### 2.4 Modular Rat Allies (`scripts/allies/rats/`)
One of the cleanest visual/gameplay splits in the project:
- **`RatCharacter` (`@tool Node3D`):** Pure visual rig builder delegating to `RatKit` for merged clothing meshes, `Skin`, bone sockets (`Prop.R`, `Prop.L`, `Prop.Back`, `Prop.Belt`), and animation playback (`RatKit.CLIP_PREFIX`).
- **`RatNpc` (`@tool StaticBody3D`):** Wraps `RatCharacter` with proximity detection (`notice_distance`), head/body facing, work-cycle audio, and optional hideout `Service { NONE, SHOP, REST, TRADE }` group registration (`RatNpc.SERVICE_GROUP`).

---

## 3. Key Components

| Component (`class_name`) | Path | Role |
| :--- | :--- | :--- |
| `HubGarden` / `HubLife` | `scripts/hub/{hub_garden,hub_life}.gd` | Persistent hub save (`user://garden.cfg`) and runtime 3D moss/grass/tree/camera coordinator in `base_level.tscn`. |
| `HubArea` / `HubBed` / `HubSpot` / `MotherTree` | `scripts/hub/{hub_area,hub_bed,hub_spot,mother_tree}.gd` | Clearable trash areas, 3-stage growing tree beds, dwell-payment floor rings, and 3-stage Mother Tree. |
| `IntroState` / `HubTravel` | `scripts/intro/{intro_state,hub_travel}.gd` | Campaign intro/rescue flags (backed by `StoryState`) and threaded background hub loader during `IntroPipe`. |
| `IntroRun` / `RescueRun` / `IntroArrival` / `SeedFilm` | `scripts/intro/{intro_run,rescue_run,intro_arrival,seed_film}.gd` | Run 1 unwinnable ambush, Run 2 ordered captive rescue, hub chute arrival/growth, and post-boss form unlock film. |
| `CleanupRobot` | `scripts/npc/cleanup_robot.gd` | Cutscene robot with procedural tread blend-shape and wheel/brush bone kinematics driven by world displacement. |
| `StoryState` / `StoryCatalog` / `StoryDirector` / `StoryBeat` / `StoryCast` | `scripts/story/*.gd` | Fact persistence (`user://story.cfg`), auto-discovered `.tres` beat catalog, scene beat scheduler, and speaker registry. |
| `RatCharacter` / `RatNpc` / `RatKit` / `RatOutfit` | `scripts/allies/rats/*.gd` | Reusable procedural rat rig/prop system and hideout/hub NPC wrapper. |

---

## 4. Cross-Module Dependencies & Data/Signal Flow

```text
user://story.cfg (StoryState) ◄──► user://garden.cfg (HubGarden)
        ▲                                      ▲
        │ (intro_seen / intro_rescued)         │ (scrap, seeds, cleared, trees)
   IntroState ──► IntroRun / RescueRun ──► HubTravel ──► PerformanceDirector
        │                                      │
        ▼                                      ▼
   PlayerForms (story_locks)            base_level.tscn
                                          ├── HubLife ──► HubArea / HubBed / MotherTree
                                          ├── IntroArrival ──► PlayerForms.swap() + StoryDirector
                                          └── GameUIController ──► StoryDirector ──► StoryScreen
                                                                     ▲
                                                           StoryCatalog / StoryCast
```

---

## 5. High-Level Issues, Coupling Smells & Architectural Risks

### 5.1 Fragmented Persistence & Circular Coupling Between `HubGarden` and `StoryState`
- **Evidence:** Save state is split across four independent `ConfigFile` paths (`user://story.cfg`, `user://garden.cfg`, `user://settings.cfg`, `user://temp_config.cfg`). `HubGarden` and `StoryState` duplicate identical atomic `.tmp` save / `.broken` recovery / `Engine.get_main_loop().get_script() == null` test-detection boilerplate, while mutually calling each other (`HubGarden.clear_area()` and `plant()` invoke `StoryState.record()` + `StoryState.save()`; `StoryState.reset()` invokes `HubGarden.reset()`).
- **Risk:** Partial save failures or test-path overrides on one store without the other can leave hub and story state out of sync.

### 5.2 Direct `Engine.time_scale` / Autoload / Coroutine Fragilities in `scripts/intro/`
- **Evidence:**
  - `HubTravel.go()` (`scripts/intro/hub_travel.gd:41-42`) directly writes `Engine.time_scale = 1.0` (bypassing `TimeScaleCoordinator`) and calls `get_tree().root.get_node(^"PerformanceDirector")` without a null check.
  - `IntroArrival._ready()` (`scripts/intro/intro_arrival.gd:39-42`) relies on two `await get_tree().process_frame` yields and a `PerformanceDirector` poll loop to avoid racing `GameUIController` and `PlayerForms.replace_placeholder()`.
  - `SeedFilm._wait()` (`scripts/intro/seed_film.gd:319`) suspends skipped coroutines indefinitely on `await _never` until `queue_free()`.
  - `IntroArrival._sound()` (`intro_arrival.gd:221`), `RescueRun._clunk()` (`rescue_run.gd:269`), and `SeedFilm._sound()` (`seed_film.gd:306`) instantiate `AudioStreamPlayer` children without connecting `finished.connect(sound.queue_free)` (unlike `HubArea._sound()` and `HubBed._spring_up()`).

### 5.3 Shared-Resource Mutation, Per-Frame `bring_home()`, and Cross-Domain Coupling in Hub & Allies
- **Evidence:**
  - `HubLife` (`scripts/hub/hub_life.gd:8-9,70,127`) mutates preloaded shared `ShaderMaterial`s (`FLOOR`, `FOLIAGE`) directly instead of per-instance duplicates, and calls `HubGarden.bring_home()` every `_process()` frame (`hub_life.gd:122`).
  - `HubLife._ready()` hardcodes sibling paths `^"../Areas"`, `^"../Beds"`, `^"../Hall"`, while `scenes/hub/` is an empty directory on disk (`base_level.tscn` lives under `scenes/rooms/`).
  - `HubArea`, `HubBed`, `HubSpot`, `IntroRun`, `IntroArrival`, `RescueRun`, and `SeedFilm` still call `CentipedeFx` directly, and `HubSpot` (`scripts/hub/hub_spot.gd:51`) + `RatNpc` (`scripts/allies/rats/rat_npc.gd:74`) depend on `RewardPod.make_icon()` / `RewardPod.make_label()` (`scripts/powers/reward_pod.gd`).
  - `SeedFilm._make_body()` (`scripts/intro/seed_film.gd:240`) pulls form scenes and scale from `FormPedestal.MODELS` (`scripts/rooms/form_pedestal.gd`), while `StoryCast.picture_of()` (`scripts/story/story_cast.gd:36`) pulls player portraits from `FormSelectButton.PORTRAITS` (`scripts/ui/components/form_select_button.gd`).

### 5.4 Floor 4 Drift in `scripts/story/`
- **Evidence:** `StoryCast.INFO` (`scripts/story/story_cast.gd:10-20`) and `StoryBeat.about` (`scripts/story/story_beat.gd:16`) stop at Floor 3 (`harvester`, `conduit_centipede`, `sovereign_glasshouse`, `FL-01`..`FL-03`) and omit Floor 4 (`FL-04`, `oasis_engine`). `StoryDirector.on_room_loaded()` (`scripts/story/story_director.gd:44`) still checks `_room_manager.get_floor_code() == "FL-01"` instead of `_room_manager.room_pool.resets_run_state`.

---

## 6. Follow-Up Recommendations (Architectural Only)

1. **Unify Persistence & Safe Save Helpers:** Extract a tiny `SafeConfig` helper for atomic `.tmp` write + `.broken` recovery + test-mode detection shared by `StoryState`, `HubGarden`, and `GameSettings`.
2. **Harden `HubTravel`, `SeedFilm`, and Cutscene Audio Cleanup:** Route `HubTravel.go()` through `TimeScaleCoordinator.clear_all()` with a null-safe `PerformanceDirector` lookup; connect `finished.connect(sound.queue_free)` in `IntroArrival`, `RescueRun`, and `SeedFilm`; and replace `SeedFilm`'s `await _never` pattern with an explicit early-return check.
3. **Eliminate Cross-Domain Helper Borrowing & Floor 4 Story Drift:** Move `RewardPod.make_icon()` / `make_label()` to a shared 3D-billboard helper (e.g. `WorldSign3D`), move form portrait/model metadata onto `PlayerForms`, add `oasis_engine` / `FL-04` to `StoryCast` and `StoryBeat.about`, and use `room_pool.resets_run_state` in `StoryDirector.on_room_loaded()`.
4. **Clean Up `HubLife` & `scenes/hub/`:** Trigger `HubGarden.bring_home()` on explicit currency/hub events rather than every `_process()` frame, and either remove empty `scenes/hub/` or relocate hub-only subscenes there.
