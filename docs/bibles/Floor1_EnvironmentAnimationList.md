# Forest Return — Floor 1 ("The Trashbin") Environment Animation List

> **Sources of Truth:** [Floor1_Trashbin_AssetBible.md](Floor1_Trashbin_AssetBible.md) & [EnemyCombatAndAnimationGuide.md](EnemyCombatAndAnimationGuide.md)  
> **Status:** ✅ **10/10 Keyframed Blender Assets Rigged & Animated (24/24 NLA Actions baked in `.blend`)**; remaining shader/material animations (`C5`, `F1`, `E1/E2/E4/E5/E6`) are engine-driven.  
> **Target Frame Rate:** 24–30 fps authoring (60 fps engine interpolation)  
> **Implementation Split:** Distinguishes between **Keyframed Blender Actions** (mechanical doors, gears, chutes, elevator), **Material / Shader Animations** (furnace heat, lamp flicker, wind sway), and **Destruction / Debris Bursts** (breakables).

---

## Summary Matrix of Animated Floor 1 Assets

| Asset ID | Asset Name | Animation Method | Clip Count | Primary Gameplay Role |
| :-: | :--- | :--- | :-: | :--- |
| **B2** | `F1_Wall_TrashChute_4m` | Keyframe Pivot (`ChuteFlap_Pivot`) | 3 | Enemy spawn entry cue (Compactors / Scrap-Isopods) |
| **B6** | `F1_Door_CompactorGate_4m` | Keyframe Pivots + Material Swap | 4 | Combat room lock-in & room-clear unlock |
| **C4** | `F1_Hazard_CompactorPit_4x4` | Keyframe Pivots (`Gear_L/R_Pivot`) | 2 | Continuous crusher hazard + knockback kill burst |
| **C5** | `F1_Hazard_HeatedGrate_4x4` | Shader Emissive + Micro-Shake | 4 | Harvester Phase 2 burning floor telegraph & loop |
| **D1** | `F1_Break_ScrapCrate_1m` | Keyframe / Debris Swap | 2 | Smashable Scrap container feedback |
| **D2** | `F1_Break_OilBarrel_1m` | Keyframe / Collapse | 2 | Smashable oil drum pop & Compactor stagger |
| **D3** | `F1_Break_BrokenTerrarium_1m` | Keyframe + Glass-Break VFX | 2 | Signature Seed-dropping *Glass-Break* prop |
| **D4** | `F1_Break_ScrapPile_2m` | Keyframe / Radial Scatter | 1 | Destructible clutter for cleaves & Weed-Wacker charges |
| **F1** | `F1_Boss_FurnaceBackdrop_8m` | Shader Emissive Pulse | 3 | Boss arena Phase 1 → Phase 2 → Liberation mood shift |
| **F2** | `F1_Boss_CraneRail_Overhead` | Keyframe Pivot (`Crane_Trolley_Pivot`) | 2 | Atmospheric sway & boss-slam impact reaction |
| **F3** | `F1_Boss_ElevatorLift_6x6` | Keyframe Pivots + Material Swap | 3 | Floor 1 → Floor 2 progression exit sequence |
| **F4** | `F1_Boss_PlantPedestal_2m` | Keyframe Scale + Emissive | 3 | Emotional payoff when Floor 1 Plant is freed |
| **E1/E2/E4/E5/E6** | Ambient Dressing & Worklamp | Vertex Wind Shader / Emissive | 4 | Living megastructure atmosphere (zero CPU overhead) |

---

## 1. Interactive Architecture & Room Flow

### B2. `F1_Wall_TrashChute_4m` *(Enemy Spawn Chute)*
**Model:** [F1_Wall_TrashChute_4m.blend](Models/Environment/Floor1/F1_Wall_TrashChute_4m.blend)  
**Key Pivot:** `ChuteFlap_Pivot` (hinged along local `X` axis at top lip of chute mouth)

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle_Closed` | Yes | 2.00s | Flap rests at default `-10°` angle; tiny occasional `±1°` rattle from distant megastructure vibrations. | Faint distant chute rumble |
| 2 | `Spawn_OpenBurst` | No | 0.45s | **Anticipation (0.15s):** Flap jitters/rattles violently (`±4°`) as warning. **Active (0.30s):** Kicks outward to `-68°` as a Compactor or Scrap-Isopod shoots out! | Loud metallic *BANG* + dust cloud + falling bolts |
| 3 | `Spawn_CloseClatter` | No | 0.55s | Flap swings back down to `-10°`, bouncing twice (`-22°` → `-10°` → `-14°` → `-10°`) with heavy iron weight. | Double iron *CLANG-clank* |

---

### B6. `F1_Door_CompactorGate_4m` *(Combat Room Bulkhead Gate)*
**Model:** [F1_Door_CompactorGate_4m.blend](Models/Environment/Floor1/F1_Door_CompactorGate_4m.blend)  
**Key Pivots & Materials:** `Gate_Upper_Pivot`, `Gate_Lower_Pivot`, `Gate_StatusLamp` (`Mat_F1_CompactorGate_LampLocked` ↔ `Mat_F1_CompactorGate_LampOpen`)

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `State_ClosedLocked` | Yes | 1.00s | Teeth interlocked tightly at center; status lamp holds steady crimson `#FF2A5F`. | Active during combat encounter |
| 2 | `Door_Open` | No | 0.90s | Brief `0.15s` hydraulic unlock shudder, then `Gate_Upper_Pivot` slides `+1.70m` up into header while `Gate_Lower_Pivot` retracts `-1.50m` into floor. | Pneumatic hiss + heavy gear grind; lamp swaps to bio-mint `#4DFFBE` |
| 3 | `Door_CloseSlam` | No | 0.45s | Both jaws snap violently shut from open to interlocked (`0.30s` fast slam + `0.15s` impact settle) when player enters an active room. | Screen micro-shake + spark burst along teeth + lamp swaps to `#FF2A5F` |
| 4 | `State_OpenIdle` | Yes | 1.00s | Both halves fully retracted; bio-mint `#4DFFBE` lamp pulses gently inviting the player forward. | Room cleared / exit unlocked |

---

## 2. Combat Hazards

### C4. `F1_Hazard_CompactorPit_4x4` *(Crusher Gear Pit)*
**Model:** [F1_Hazard_CompactorPit_4x4.blend](Models/Environment/Floor1/F1_Hazard_CompactorPit_4x4.blend)  
**Key Pivots:** `Gear_L_Pivot`, `Gear_R_Pivot` (rotating around local `Y` axis)

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Grind_Loop` | Yes | 2.40s | Continuous slow counter-rotation: `Gear_L_Pivot` rotates `+360°` while `Gear_R_Pivot` rotates `-360°` (linear interpolation for seamless looping), visually pulling inward toward the center gap. | Low rhythmic industrial grinding hum |
| 2 | `Crush_JamBurst` | No | 0.65s | Triggered when **Strong** form knocks an enemy into the pit: gears stutter briefly (`0.12s` torque resistance), then surge forward fast crushing the target before resuming `Grind_Loop`. | Heavy metal *CRUNCH* + oil-smoke puff + flying scrap sparks |

---

### C5. `F1_Hazard_HeatedGrate_4x4` *(Harvester Phase 2 Heated Floor)*
**Model:** [F1_Hazard_HeatedGrate_4x4.blend](Models/Environment/Floor1/F1_Hazard_HeatedGrate_4x4.blend)  
**Key Target:** `Grate_Coils_Pivot` + `Mat_F1_BossGrate_Emissive` *(Shader-driven emission + subtle vibration)*

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Heat_Dormant` | Yes | 1.00s | Coils dark ash-iron (emission `0.0`). Safe to stand on during Harvester Phase 1. | Default Phase 1 state |
| 2 | `Heat_Telegraph` | No | 0.80s | Rapid pulsing emission ramp (`0.0` → `3.5`, dull red `#7A1A00` → warning `#FF4D00`) while `Grate_Coils_Pivot` hums/rattles slightly. | Rising furnace hiss + heat-shimmer start (safe to dash off!) |
| 3 | `Heat_ActiveBurn_Loop` | Yes | 1.20s | Intense molten pulse (`#FF4D00` ↔ `#FFF07C`, emission `5.5–8.0`) synced with Harvester's `P2_VacuumPull_Loop`. | Active burn hitbox + rising ember streaks |
| 4 | `Heat_Cooldown` | No | 1.00s | Smooth emission fade (`6.0` → `0.0`) back to ash-grey after Phase 2 thermal cycle ends. | Cooling steam hiss |

---

## 3. Breakable Props & Loot Containers

### D1. `F1_Break_ScrapCrate_1m`
**Model:** [F1_Break_ScrapCrate_1m.blend](Models/Environment/Floor1/F1_Break_ScrapCrate_1m.blend)  
**Key Parts:** `F1_Break_ScrapCrate_1m_Root` + `Debris` collection (`Crate_Debris_Lid`, `Side1`, `Bracket1`, `Bracket2`)

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Hit_Shake` | No | 0.18s | Quick damped rock/squash (`±6°`) if crate survives a light grazing hit. | Wooden/metallic thud + dust puff |
| 2 | `Break_Shatter` | No | 0.55s | Swap intact crate to `Debris` chunks; lid and brackets pop upward (`+0.6m`) and outward with tumbling rotation, bouncing once on `Z = 0` before fading out. | Crisp crunch + 3–4 spinning bolts + **Scrap** drop |

---

### D2. `F1_Break_OilBarrel_1m`
**Model:** [F1_Break_OilBarrel_1m.blend](Models/Environment/Floor1/F1_Break_OilBarrel_1m.blend)  
**Key Pivot:** `F1_Break_OilBarrel_1m_Root`

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Hit_Wobble` | No | 0.22s | Rocks sharply on its bottom chime (`±10°`) with sloshing metallic resonance. | Hollow drum *BONK* |
| 2 | `Break_Rupture` | No | 0.50s | Rapid inward squash (`0.12s`), then tips/rolls flat onto its side (`90°`) with a slight bounce as oil sprays out. | Dark oil-smoke puff (`#1E1D1B`) + brief stagger to nearby Compactors |

---

### D3. `F1_Break_BrokenTerrarium_1m` *(Signature Glass-Break Seed Prop)*
**Model:** [F1_Break_BrokenTerrarium_1m.blend](Models/Environment/Floor1/F1_Break_BrokenTerrarium_1m.blend)  
**Key Parts:** `Terrarium_GlassCyl`, `Terrarium_TopCap`, `Terrarium_Stem`, `Terrarium_Leaf_*`, `Terrarium_SeedCore`

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle_Pulse` | Yes | 2.00s | Gentle breathing glow on `Terrarium_SeedCore` (emission `2.0 ↔ 3.5`) + subtle swaying leaves inside the glass dome. | Subtle visual lure signaling **Seed** loot |
| 2 | `Break_GlassShatter` | No | 0.60s | `Terrarium_TopCap` pops spinning off to the side, `Terrarium_GlassCyl` hides/shatters, and the freed sprout springs upright (`1.0 → 1.25` overshoot) shedding glowing spores! | Crisp *Glass-Break* chime + sparkling glass triangles + **Seed** drop |

---

### D4. `F1_Break_ScrapPile_2m`
**Model:** [F1_Break_ScrapPile_2m.blend](Models/Environment/Floor1/F1_Break_ScrapPile_2m.blend)  
**Key Parts:** `ScrapPile_Plate1..4`, `ScrapPile_Wheel`, `ScrapPile_Pipe`, `ScrapPile_Vine1..2`

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Break_Scatter` | No | 0.50s | Triggered by player cleave or Weed-Wacker `Charge_Run`: plates, wheel, and pipe blast outward radially (`1.2–2.0m`) with tumbling bounce while mound collapses flat. | Clattering metal avalanche + dust cloud |

---

## 4. Floor 1 Boss Arena & Progression Landmarks

### F1. `F1_Boss_FurnaceBackdrop_8m` *(Harvester Smelter Wall)*
**Model:** [F1_Boss_FurnaceBackdrop_8m.blend](Models/Environment/Floor1/F1_Boss_FurnaceBackdrop_8m.blend)  
**Key Targets:** `Furnace_MagmaCore`, `Furnace_PipeGlowSlot_*` (`Mat_F1_BossFurnace_MagmaGlow`)

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle_Smolder_Loop` | Yes | 2.40s | Slow rhythmic furnace glow pulse (emission `4.5 ↔ 7.0`) synced with ambient dark chimney smoke from twin stacks. | Phase 1 boss atmosphere |
| 2 | `Phase2_Overdrive_Loop` | Yes | 1.00s | Intense, rapid roaring molten pulse (emission `7.0 ↔ 11.5`, `#FF5E00` → `#FFF08A`) triggered by Harvester's `P2_Transition_OpenFurnace`. | Roaring smelter draft + heavy embers from stacks |
| 3 | `BossDefeat_Cooldown` | No | 2.20s | Smoothly dims magma core and intake pipe slots from `8.0` → `0.0` dark ash-grey, synced with Harvester's `Death_PlantLiberation`. | Cooling steam hiss across entire north wall |

---

### F2. `F1_Boss_CraneRail_Overhead` *(Overhead Gantry & Scrap-Claw)*
**Model:** [F1_Boss_CraneRail_Overhead.blend](Models/Environment/Floor1/F1_Boss_CraneRail_Overhead.blend)  
**Key Pivot:** `Crane_Trolley_Pivot`

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle_Sway_Loop` | Yes | 4.00s | Eerie slow pendulum swing (`±4°` on `X`/`Y`) of the dangling scrap-claw beneath the trolley. | Subtle creaking chain ambience |
| 2 | `Shockwave_Jolt` | No | 0.85s | Triggered on Harvester's `Intro_Awaken`, `P1_CrusherSlam`, or `P2_FurnaceSlam_Close`: claw jolts sharply (`±16°`) and swings back to settle. | Metallic chain rattle + falling dust motes |

---

### F3. `F1_Boss_ElevatorLift_6x6` *(Floor 2 Progression Exit)*
**Model:** [F1_Boss_ElevatorLift_6x6.blend](Models/Environment/Floor1/F1_Boss_ElevatorLift_6x6.blend)  
**Key Pivots & Materials:** `Elevator_Gate_Pivot`, `Elevator_ConsoleScreen`, `F1_Boss_ElevatorLift_6x6_Root`

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `State_Locked` | Yes | 1.00s | Scissor-gate stretched closed across entry; console screen dim/pulsing red until Harvester drops the elevator key. | Blocked exit during boss fight |
| 2 | `Unlock_GateOpen` | No | 1.10s | Console flashes bright bio-mint `#4DFFBE`; `Elevator_Gate_Pivot` compresses smoothly along local `X` (`scale.x: 1.0 → 0.14`) folding the scissor-bars neatly to the left post! | Electronic chime + accordion iron *clack-rattle* |
| 3 | `Ascend_Transition` | No | 2.50s | Player steps on & interacts: scissor-gate unfolds shut (`0.55s`), platform gives a heavy startup jolt (`-0.08m` dip), then accelerates smoothly upward (`+Z`) into the shaft! | Heavy hoist motor roar + clanking chains → loads Floor 2 |

---

### F4. `F1_Boss_PlantPedestal_2m` *(Freed Floor 1 Plant Basin)*
**Model:** [F1_Boss_PlantPedestal_2m.blend](Models/Environment/Floor1/F1_Boss_PlantPedestal_2m.blend)  
**Key Parts:** `Pedestal_GlowRing`, `Pedestal_Moss_0..3`

| # | Animation Name | Loop | Duration | Visual Motion & Rig Notes | Gameplay Trigger & VFX / Audio Sync |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle_Dormant` | Yes | 1.00s | Glow ring off (`0.0`), moss tufts scaled down (`0.35`). | Pre-victory boss arena |
| 2 | `Plant_RootAndBloom` | No | 2.20s | Synced with Harvester's `Death_PlantLiberation`: `Pedestal_GlowRing` ignites radiant cyan `#5CE1E6`, while `Pedestal_Moss_0..3` swell/bloom outward (`0.35 → 1.15 → 1.0`). | Cool cyan mist burst + upward golden-green petals |
| 3 | `Idle_Liberated_Loop` | Yes | 3.00s | Gentle serene pulse on cyan ring (`2.5 ↔ 4.0`) illuminating the freed Floor 1 Plant. | Post-victory sanctuary glow |

---

## 5. Ambient Megastructure Dressing *(Shader / Zero-CPU Loops)*

These 5 dressing assets should be animated via **lightweight vertex wind shaders or material emission curves** in-engine rather than heavy skeletal rigs:

| Asset(s) | Animation Name | Loop | Duration | Motion & Shader Implementation Notes |
| :--- | :--- | :-: | :-: | :--- |
| **E1.** `F1_Dress_HangingCables_Set` | `Wind_Sway_Loop` | Yes | 4.50s | Sine-wave lateral pendulum sway (`±0.12m` at cable midpoint, pinned at both ends via vertex color mask). |
| **E4.** `F1_Dress_DeadVineMat` | `Draft_Sway_Loop` | Yes | 3.20s | Gentle billowing sway strongest at hanging tips (`Z = -3.0m`), pinned at top wall edge (`Z = 0`). |
| **E5.** `F1_Dress_StubbornSprout_Set` & **E2.** `ScrapRobotWreck` *(visor sprout)* | `Sprout_Breeze_Loop` | Yes | 2.50s | Subtle lively sway on leaves + optional spring bend-away impulse when the player dashes over them! |
| **E6.** `F1_Light_CagedWorklamp` | `Lamp_Flicker_Loop` | Yes | 3.80s | Irregular stepped emission curve on `Mat_F1_Worklamp_BulbGlow` (`3.2` steady with occasional `0.08s` drops to `0.6`) + soft electrical buzz. |

---

## 6. Production Checklist & Engine Best Practices

- **Bake in Blender (NLA Actions for glTF/FBX export) — ✅ 10/10 Complete (24/24 Actions):**
  - [x] **B2.** `F1_Wall_TrashChute_4m` — `TrashChute_Armature` (3 Actions: `TrashChute_Idle_Closed`, `TrashChute_Spawn_OpenBurst`, `TrashChute_Spawn_CloseClatter`)
  - [x] **B6.** `F1_Door_CompactorGate_4m` — `CompactorGate_Armature` (4 Actions: `CompactorGate_State_ClosedLocked`, `CompactorGate_Door_Open`, `CompactorGate_Door_CloseSlam`, `CompactorGate_State_OpenIdle`)
  - [x] **C4.** `F1_Hazard_CompactorPit_4x4` — `CompactorPit_Armature` (2 Actions: `CompactorPit_Grind_Loop`, `CompactorPit_Crush_JamBurst`)
  - [x] **D1–D4.** Breakables — `ScrapCrate_Armature`, `OilBarrel_Armature`, `BrokenTerrarium_Armature`, `ScrapPile_Armature` (7 Actions)
  - [x] **F2.** `F1_Boss_CraneRail_Overhead` — `CraneRail_Armature` (2 Actions: `CraneRail_Idle_Sway_Loop`, `CraneRail_Shockwave_Jolt`)
  - [x] **F3.** `F1_Boss_ElevatorLift_6x6` — `ElevatorLift_Armature` (3 Actions: `Elevator_State_Locked`, `Elevator_Unlock_GateOpen`, `Elevator_Ascend_Transition`)
  - [x] **F4.** `F1_Boss_PlantPedestal_2m` — `PlantPedestal_Armature` (3 Actions: `PlantPedestal_Idle_Dormant`, `PlantPedestal_Plant_RootAndBloom`, `PlantPedestal_Idle_Liberated_Loop`)
- **Drive in Engine Shader / Material Controller:**
  - [ ] **C5.** `F1_Hazard_HeatedGrate_4x4` (`Mat_F1_BossGrate_Emissive`)
  - [ ] **F1.** `F1_Boss_FurnaceBackdrop_8m` (`Mat_F1_BossFurnace_MagmaGlow`)
  - [ ] **E1 / E2 / E4 / E5 / E6.** Ambient wind sway & caged worklamp flicker
