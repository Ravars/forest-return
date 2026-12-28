# Forest Return — Floor 1 ("The Trashbin") Level Design & Asset Usage Guide

> **Sources of Truth:** [Floor1_Trashbin_AssetBible.md](Floor1_Trashbin_AssetBible.md), [Floor1_EnvironmentAnimationList.md](Floor1_EnvironmentAnimationList.md), & [EnemyCombatAndAnimationGuide.md](EnemyCombatAndAnimationGuide.md)  
> **Scope:** Practical level design manual explaining how all **30 Floor 1 environment assets** are placed, combined, and used to drive combat readability, enemy mechanics, player form expression (**Fast / Mid / Strong**), and progression across **Floor 1: The Trashbin**.

---

## 0. Current Build (December 2026 overhaul)

The rooms in the game no longer use the 4 m tile GLBs. Each room is generated from one layout spec, as a few merged meshes plus its own painted floor, to match The Harvester's arena.

| What | Where |
| :--- | :--- |
| Layouts (walls, cover, breakables, spawns, colours) | `ClaudeModels/Source/f1_rooms_kit/spec.py` |
| Blender builder (rooms, floors, props, rat camp) | `ClaudeModels/Source/f1_rooms_kit/build.py` |
| Scene generator (collision, lights, markers, import settings; refuses layouts with blocked spawns or doors) | `ClaudeModels/Source/f1_rooms_kit/gen_scenes.py` |
| Meshes, textures, materials | `forest-return/assets/environment/floor1/kit/` |
| Prop scenes / scripts | `forest-return/scenes/environment/floor1/`, `forest-return/scripts/environment/` |
| Test | `forest-return/tests/test_floor1_rooms.gd` |

**To change a room:** edit `spec.py`, run `blender -b --factory-startup -P build.py -- <room id>` (or `floor:<room id>` for the floor only), let Godot import, then run `python gen_scenes.py`. **`gen_scenes.py` overwrites the six room scenes and both hideouts**, so hand edits made to them in the editor are lost.

| Room | Size | Landmark |
| :--- | :--- | :--- |
| 01 Square | 16 x 16 | Crane magnet over a deck plate |
| 02 Wide | 24 x 16 | Running scrap conveyor, dumpster cover |
| 03 L-Shape | 20 x 20 | Sludge outfall and channel |
| 04 Cross | 24 x 24 | Two giant fans turning below the arms |
| 05 T-Shape | 24 x 16 | Overgrown giant robot in the scrap below |
| 06 Crusher Hall (new) | 24 x 20 | Crusher pit in the centre |

**Interactive pieces**
- **Pillars, trash cubes, dumpsters:** solid cover. Walking enemies go around them; Weed-Wacker charges still crash into them.
- **Scrap crate, scrap pile:** break to player hits, dashes, charges and rolls. A charge through one does not count as a wall crash.
- **Oil barrel:** bursts for 18 damage to enemies within 2.8 m. Never hurts players.
- **Terrarium:** heals the player who breaks it by 8.
- **Crusher pit:** walking enemies avoid it, but one that is knocked in is destroyed (160+ health: takes 60 instead). Players can dash over; stepping in costs 14 and throws them out.
- **Gates and chutes:** gates open when the room is cleared and their lamps take the door colour; chute covers rattle when a wave drops.

The sections below are the original design guide for the older modular tiles, which the Base Hub still uses.

---

## 1. Core Level Design Principles for Floor 1

In *Forest Return*, Floor 1 rooms are not decorative arenas—**every piece of geometry is a combat tool** that directly interacts with Floor 1's 6 enemies (`01` Compactor through `B1` The Harvester):

1. **Grid & Spacing Contract:**
   - **Macro Tile Grid:** `4m × 4m` floors (`A1–A4`, `C4`, `C5`) and `4m` walls (`B1–B4`, `B6`).
   - **Minimum Walkable Lane:** Keep at least **3.0m–4.0m** of open space between solid cover pieces (`C1`, `C2`, `C3`) and walls so **Strong** form has swing clearance, **Fast** form can chain dashes cleanly, and **Weed-Wackers** have readable charge corridors.
   - **Standard Room Footprints:**
     - *Skirmish Room:* `16m × 16m` (`4 × 4` tiles) — tight, fast pack fights.
     - *Standard Combat Room:* `20m × 16m` (`5 × 4` tiles) — core Floor 1 encounter size.
     - *Hazard / Wave Arena:* `24m × 20m` (`6 × 5` tiles) — multi-chute rooms or `CompactorPit` centerpieces.
     - *Boss Arena (The Harvester):* `24m × 20m` (`6 × 5` tiles) + `6m × 6m` docked `ElevatorLift` exit.
2. **Isometric Camera Cutaway Rule:**
   - Always place **tall walls** (`B1` BrutalistBay, `B2` TrashChute, `B3` PipeRack, `B5` CornerPillar, `B6` CompactorGate) on the **North (`+Y`)** and **West (`-X`)** edges.
   - Always place **low boundaries** (`B4` LowCurb) on the **South (`-Y`)** and **East (`+X`)** edges so the isometric camera never hides the player, Compactor bite flashes, or Mulch-Spitter puddles.
3. **VFX & Visual Clarity Budget:**
   - Keep central combat lanes clean (primarily `A1` ConcreteSlab, `A2` MetalGrate, `A3` SludgeDrain, `A4` ScrapPath).
   - Push non-gameplay dressing (`E2` RobotWreck, `E3` RubbleClusters, `E4` DeadVineMats) to outer corners and wall-floor seams so ground telegraphs (red charge rails, chartreuse puddles, orange circles) always read in under `0.2s`.

---

## 2. Complete Asset Usage & Combat Synergy Reference (30 Assets)

### Category A: Modular Floor Tiles *(Arena Canvas & Spatial Signposting)*

| Asset | Level Design Usage | Combat & Gameplay Function |
| :--- | :--- | :--- |
| **A1. `F1_Floor_ConcreteSlab_4x4`** *(Clean / Cracked / Moss)* | Primary walkable canvas (60–75% of every room). Rotate variants `90°/180°/270°` to break up repetition; place *Moss* near exits/sprouts and *Cracked* near pillars/chutes. | Neutral, low-contrast olive-sepia value (`#35332A`) ensures every Floor 1 combat telegraph (`#FF9E2C`, `#FF2A5F`, `#AEE81E`) pops with maximum contrast. |
| **A2. `F1_Floor_MetalGrate_4x4`** | Centerpiece accents, industrial walkways, and sub-floor transitions (10–20% of a room). | Visual anchor that subtly marks the center of an arena without obstructing movement; contrasts sharply with concrete so players can orient themselves mid-dodge. |
| **A3. `F1_Floor_SludgeDrain_4x4`** | Run in straight `2–4` tile lines leading toward `B2` TrashChutes or `C4` CompactorPits to create natural leading lines. | Purely visual leading line (flat `Z = 0` collision so Compactor wheels and dashes never snag). Dark stagnant oil (`#232919`) stays far darker than Mulch-Spitter's bright acid puddles (`#7EA83B`). |
| **A4. `F1_Floor_ScrapPath_4x4`** | Place beneath `B2` TrashChutes, around `C3` RustDumpsters, or along heavy traffic lanes. | Grounds the trashbin narrative with flush embedded gears/rebar (`≤ 0.04m`) while maintaining 100% smooth footing. |
| **A5. `F1_Floor_HazardTrim_4x1`** | Snap directly in front of `B6` CompactorGates, `B2` TrashChutes, and `C4` CompactorPits. | **Diegetic warning signposting:** Immediately tells the player "something enters here, exits here, or kills you here" without UI clutter. |

---

### Category B: Modular Walls, Chutes & Room Boundaries *(Arena Containment & Spawn Flow)*

| Asset | Level Design Usage | Combat & Gameplay Function |
| :--- | :--- | :--- |
| **B1. `F1_Wall_BrutalistBay_4m`** | Default North/West structural wall. Alternate with `B3` PipeRack so long walls never look flat. | Solid outer boundary for **Weed-Wacker** `WallCrash_Impact` stuns and **Scrap-Isopod** `Roll_WallBounce` ricochets. |
| **B2. `F1_Wall_TrashChute_4m`** | Place `1–2` per wave/ambush room on the North or West wall, framed with `A5` HazardTrim and a `D4` ScrapPile underneath. | **Animated Enemy Spawner:** Plays `TrashChute_Spawn_OpenBurst` (`0.45s` rattle + bang) to telegraph incoming **Compactor** packs or **Scrap-Isopods** cleanly before they enter the fight. |
| **B3. `F1_Wall_PipeRack_4m`** | Alternate with `B1` BrutalistBay along North/West walls; ideal backdrop for `E6` CagedWorklamps. | Breaks silhouette rhythm and creates rich industrial depth; acts as solid outer wall boundary. |
| **B4. `F1_Wall_LowCurb_4m`** | Mandatory South/East arena perimeter. | Keeps the isometric view 100% unobstructed while still providing a **solid collision wall**—players can intentionally bait Weed-Wackers and Scrap-Isopods into South/East curbs without losing sight of them! |
| **B5. `F1_Wall_CornerPillar_2x2`** | Snap into every `90°` North-West wall intersection. | Seals modular wall seams cleanly and reinforces the brutalist megastructure scale. |
| **B6. `F1_Door_CompactorGate_4m`** | Place `1–2` per combat room (Entry + Exit(s)) on North or West walls, always paired with `A5` HazardTrim. | **Combat Lock-In Controller:** Slams shut (`Door_CloseSlam`, crimson `#FF2A5F` lamp) when an encounter starts; slides open (`Door_Open`, bio-mint `#4DFFBE` lamp) on room clear to pull the player naturally forward. |

---

### Category C: Combat Cover & Gameplay-Critical Hazards *(Tactical Arena Modifiers)*

| Asset | Level Design Usage | Combat & Gameplay Function |
| :--- | :--- | :--- |
| **C1. `F1_Cover_ReinforcedPillar_2x2`** | Place `2–4` symmetrically or offset in standard rooms & the Boss Arena, keeping `≥ 4m` clearance from walls. | **#1 Floor 1 Tactical Prop:** Cylindrical `UCX_` collision lets players smoothly kite around it to bait **Weed-Wacker** `WallCrash_Impact` (2.5s stun), bounce **Scrap-Isopods** (`Roll_WallBounce`), and block **The Harvester's** `P1_MissileBarrage`. Waist-height iron bumper visually telegraphs "crash enemies here." |
| **C2. `F1_Cover_CompressedTrashCube_2x2`** | Place `1–3` in mid-arena lanes to create asymmetric cover clusters. | **Height-Differentiated Cover:** Blocks **Weed-Wacker** charges, **Scrap-Isopod** rolls, and horizontal line-of-sight, while **Care-Pods** (`Hop_AirLoop`) and **Mulch-Spitters** (`Attack_Lob`) arc *over* it—forcing players to dive around cover to reach backliners! |
| **C3. `F1_Cover_RustDumpster_3x2`** | Place `1–2` angled (`0°`, `15°`, `90°`) to split wide rooms into two distinct combat lanes. | **Funnel & Ricochet Modifier:** Splits **Compactor** packs into neat choke points for **Strong** form cleaves, and creates oblique rebound angles for **Scrap-Isopods**. |
| **C4. `F1_Hazard_CompactorPit_4x4`** | Place `1` in the center of dedicated Hazard Rooms (or `2` flanking a central bridge in large `24m × 20m` arenas). Never place directly in front of a doorway! | **Environmental Kill Hazard:** Players can dash *over* the `3m × 3m` pit (`Grind_Loop`), while **Strong** form's `Stagger_Knockback` can knock **Compactors** or **Care-Pods** straight into the twin crusher gears (`Crush_JamBurst`) for instant environmental kills! |
| **C5. `F1_Hazard_HeatedGrate_4x4`** | Place in `2 × 2` or checkered clusters across **The Harvester's** Boss Arena floor. | **Phase 2 Boss Mechanic:** Dormant (`Heat_Dormant`) in Phase 1; ignites (`Heat_Telegraph` → `Heat_ActiveBurn_Loop`) during `P2_Transition_OpenFurnace` and `P2_VacuumPull_Loop`, shrinking safe footing while suction pulls the player across the grates! |

---

### Category D: Breakable Props & Loot Containers *(Economy, Juice & Tactical Micro-Interactions)*

| Asset | Level Design Usage | Combat & Gameplay Function |
| :--- | :--- | :--- |
| **D1. `F1_Break_ScrapCrate_1m`** | Group in clusters of `2–3` in room corners, behind pillars, or tucked beside `C3` RustDumpsters (`2–4` total per room). | **Scrap Economy & Combat Juice:** Explodes (`ScrapCrate_Break_Shatter`) on dashes/cleaves, rewarding exploration with **Scrap** for the Rat Blacksmith. |
| **D2. `F1_Break_OilBarrel_1m`** | Place in pairs (`1–2` per room) near choke points or flanking `C1` Pillars. | **Tactical Stagger Prop:** Rupturing (`OilBarrel_Break_Rupture`) triggers an oil-smoke pop that briefly staggers adjacent **Compactors**, giving **Mid/Fast** forms quick crowd breathing room. |
| **D3. `F1_Break_BrokenTerrarium_1m`** | Place `0–1` per room in high-visibility or guarded spots (e.g., behind a `C2` TrashCube or near a `B2` TrashChute). | **Seed Economy & Theme Anchor:** Gently pulses (`BrokenTerrarium_Idle_Pulse`) to draw the player's eye; shattering (`BrokenTerrarium_Break_GlassShatter`) plays the signature *Glass-Break* feedback and drops **Seeds** for the Rat Society. |
| **D4. `F1_Break_ScrapPile_2m`** | Place beneath `B2` TrashChutes and along outer wall edges (`1–3` per room). | **Destructible Environmental Juice:** Shatters (`ScrapPile_Break_Scatter`) when **Weed-Wackers** charge through it or **Strong** form cleaves it—making arenas look visibly wrecked by the end of a fight! |

---

### Category E: Atmosphere, Framing & Signposting *(Readability Without Clutter)*

| Asset | Level Design Usage | Combat & Gameplay Function |
| :--- | :--- | :--- |
| **E1. `F1_Dress_HangingCables_Set`** | Span `4m/8m/12m` bundles high across rooms (`Z = 5.0m–6.5m`) near North/West walls. | Establishes vertical megastructure depth and parallax without ever touching the combat plane. |
| **E2. `F1_Dress_ScrapRobotWreck`** | Place `1` in outer corners or dead-end alcoves (never in center combat lanes). | Pure lore storytelling—reminds the player of discarded plant-robot hybrids; tiny green visor sprout subtly reinforces hope. |
| **E3. `F1_Dress_RubbleCluster_Set`** | Tuck `Small/Medium/Large` clusters into wall-floor corners and around `B5` CornerPillars. | Softens harsh `90°` modular grid seams while staying outside active combat paths. |
| **E4. `F1_Dress_DeadVineMat`** | Hang from `B1` BrutalistBay cornices and `B3` PipeRack pipes. | Adds organic vertical silhouettes to upper walls without encroaching on walkable floor space. |
| **E5. `F1_Dress_StubbornSprout_Set`** | Cluster `Tiny/Medium/Tall` sprouts near unlocked `B6` CompactorGates, `D3` BrokenTerrariums, and `F4` PlantPedestal. | **Subtle Breadcrumb Signposting:** Guides the player's eye toward exits, Seed drops, and the trapped Floor 1 Plant. |
| **E6. `F1_Light_CagedWorklamp`** | Mount `2–4` per room on North/West walls (`Z ≈ 3.8m`), especially flanking `B6` CompactorGates and `C1` Pillars. | Creates moody pools of light that frame architectural silhouettes while staying dim enough to never compete with `#FF9E2C` melee telegraphs. |

---

### Category F: Boss Arena & Progression Landmarks *(The Harvester's Furnace Bay)*

| Asset | Level Design Usage | Combat & Gameplay Function |
| :--- | :--- | :--- |
| **F1. `F1_Boss_FurnaceBackdrop_8m`** | Centerpiece of the North Boss Arena wall (`Y = +6m`), flanked by `B1` BrutalistBays. | Visually anchors The Harvester's arena and dynamically shifts lighting (`Idle_Smolder_Loop` → `Phase2_Overdrive_Loop` → `BossDefeat_Cooldown`) to mirror the boss's HP state! |
| **F2. `F1_Boss_CraneRail_Overhead`** | Span across the North third of the Boss Arena (`Z = 6.2m`). | Overhead industrial framing; its dangling claw reacts (`CraneRail_Shockwave_Jolt`) to every Harvester floor slam for visceral boss weight. |
| **F3. `F1_Boss_ElevatorLift_6x6`** | Dock flush to the East or North-East exit of the Boss Arena. | **Floor 1 → Floor 2 Progression Gate:** Locked (`Elevator_State_Locked`) during the fight; unlocks (`Elevator_Unlock_GateOpen`) once the player picks up The Harvester's elevator key, then triggers `Elevator_Ascend_Transition` to load Floor 2 (Hydroponics). |
| **F4. `F1_Boss_PlantPedestal_2m`** | Place in the Center-North of the Boss Arena (`2–3m` south of `F1` FurnaceBackdrop). | **Emotional Payoff Anchor:** Dormant during the fight; ignites and blooms (`PlantPedestal_Plant_RootAndBloom` → `Idle_Liberated_Loop`) when the freed Floor 1 Plant lands during `Death_PlantLiberation`. |

---

## 3. Floor 1 Room Archetypes (Encounter Blueprints)

Use these 4 proven room templates to assemble a full, well-paced Floor 1 run:

### Room 1: "The Bait & Zone Compactor" *(Standard `20m × 16m` Room)*
- **Enemy Roster:** `1–2` **Weed-Wackers** + `1–2` **Mulch-Spitters** + `4` **Compactors**.
- **Asset Recipe:**
  - *Perimeter:* `B1` BrutalistBay + `B3` PipeRack + `B6` CompactorGate (North/West), `B4` LowCurb (South/East).
  - *Cover:* `2×` `C1` ReinforcedPillars (offset left/right center) + `1×` `C2` CompressedTrashCube (back-right corner protecting a Mulch-Spitter).
  - *Loot/Juice:* `2×` `D1` ScrapCrates, `1×` `D2` OilBarrel near a pillar, `1×` `D3` BrokenTerrarium behind the trash cube.
- **Combat Flow:** Mulch-Spitters zone the open concrete center with slowing puddles (`Attack_Lob`), forcing the player to weave around the `C1` Pillars to bait Weed-Wackers into `WallCrash_Impact` stuns while cleaving Compactor packs.

### Room 2: "The Pinball Crusher" *(Hazard `20m × 20m` Room)*
- **Enemy Roster:** `2` **Scrap-Isopods** + `2` **Care-Pods** + `3` **Compactors**.
- **Asset Recipe:**
  - *Centerpiece:* `1×` `C4` CompactorPit dead-center, framed by `A5` HazardTrim and `A3` SludgeDrains leading into it.
  - *Cover:* `2×` `C3` RustDumpsters angled in opposite quadrants to create diagonal rebound walls, plus `1×` `C1` ReinforcedPillar.
  - *Loot/Juice:* `2×` `D1` ScrapCrates, `2×` `D4` ScrapPiles along walls.
- **Combat Flow:** Care-Pods hop across the `C4` CompactorPit (`Hop_AirLoop`) to fire 6-seed novas from opposite corners while Scrap-Isopods ricochet off the `C3` Dumpsters and `B4` LowCurbs. **Strong** form shines by knocking Compactors and Care-Pods straight into the central crusher gears (`Crush_JamBurst`); **Fast** form dashes *over* the pit to assassinate Care-Pods.

### Room 3: "The Chute Gauntlet" *(Wave Ambush `24m × 16m` Room)*
- **Enemy Roster:** 2 staggered waves spawning from chutes — Wave 1 (`5` **Compactors** + `1` **Weed-Wacker**), Wave 2 (`2` **Scrap-Isopods** + `1` **Mulch-Spitter** + `1` **Care-Pod**).
- **Asset Recipe:**
  - *Spawners:* `2×` `B2` TrashChutes spaced along the North wall, each with `A5` HazardTrim, `A4` ScrapPath, and a `D4` ScrapPile at its mouth.
  - *Cover:* `2×` `C2` CompressedTrashCubes + `2×` `C1` ReinforcedPillars dividing the room into left/right bays.
  - *Loot/Juice:* `2×` `D2` OilBarrels positioned along the chute drop lanes + `1×` `D3` BrokenTerrarium.
- **Combat Flow:** Players hear and see `TrashChute_Spawn_OpenBurst` before Wave 2 drops, letting smart players pre-position near `D2` OilBarrels or `C1` Pillars to counter the incoming Scrap-Isopods immediately.

### Room 4: "The Harvester's Furnace Bay" *(Boss Arena `24m × 20m` + Docked Elevator)*
- **Boss:** **B1. The Harvester** *(2 Phases)*.
- **Asset Recipe:**
  - *Landmarks:* `F1` FurnaceBackdrop centered North, `F2` CraneRail overhead, `F4` PlantPedestal center-north, `F3` ElevatorLift docked East.
  - *Floor:* `4×` `C5` HeatedGrates arranged in a `2 × 2` central-south grid surrounded by `A1` ConcreteSlab safe lanes.
  - *Cover:* `2×` `C1` ReinforcedPillars flanking the arena (`X = ±5.2m`) — wide enough for The Harvester to maneuver cleanly while giving reliable cover against `P1_MissileBarrage`.
  - *Atmosphere:* `E1` HangingCables, `E2` ScrapRobotWreck, `E3` RubbleClusters, `E4` DeadVineMats, `E5` StubbornSprouts around the pedestal.
- **Combat Flow:**
  - *Phase 1:* Pillars block homing missiles while open lanes let players dash through `P1_CraneSweep_Slash` and bait `P1_CrusherSlam`.
  - *Phase 2 (`≤50%` HP):* `F1` FurnaceBackdrop shifts to `Phase2_Overdrive_Loop` and the `4×` `C5` HeatedGrates cycle through `Heat_Telegraph` → `Heat_ActiveBurn_Loop` during `P2_VacuumPull_Loop`, forcing players to dash *against* suction along the cool outer concrete lanes.
  - *Victory:* `Death_PlantLiberation` triggers `F1` `BossDefeat_Cooldown`, `F4` `Plant_RootAndBloom`, and `F3` `Elevator_Unlock_GateOpen`!

---

## 4. Floor 1 Run Pacing & Loot Budget Checklist

To keep a full Floor 1 run feeling tight like *Hades* and *Curse of the Dead Gods* (typically **5–7 combat rooms + Boss Arena**):

- **Room Variety Rule:** Never repeat the same Room Archetype back-to-back; alternate between a **Bait & Zone** room, a **Pinball Crusher** room, and a **Chute Gauntlet** room.
- **Breakable Economy per Combat Room:**
  - `2–4×` `D1` ScrapCrates (steady Scrap trickle for Blacksmith upgrades)
  - `1–2×` `D2` OilBarrels (tactical stagger opportunities)
  - `0–1×` `D3` BrokenTerrarium (target **3–4 total Seed drops** across Floor 1 before the Boss)
  - `1–3×` `D4` ScrapPiles (edge destruction juice; zero obstruction to center lanes)
- **Signposting Consistency:**
  - Every locked exit uses `B6` CompactorGate (`#FF2A5F` → `#4DFFBE`) + `A5` HazardTrim + `E6` CagedWorklamp.
  - Every enemy spawn chute uses `B2` TrashChute + `A5` HazardTrim + `D4` ScrapPile.
  - Every Seed/Plant interaction (`D3` BrokenTerrarium, `F4` PlantPedestal) is subtly accented with `E5` StubbornSprouts.
