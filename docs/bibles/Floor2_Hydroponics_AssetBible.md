# Forest Return — Floor 2 ("Hydroponics & Extraction Labs") Environment Asset & Modeling Bible

> **Sources of Truth:** [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md) & [EnemyAnimationList.md](EnemyAnimationList.md)  
> **Scope:** Modular 3D environment kit, combat cover, breakable glass lab props, atmospheric dressing, and boss arena landmarks for **Floor 2: Hydroponics & Extraction Labs**.  
> **Total Assets:** **30 Assets** across 6 categories, built specifically around Floor 2 enemy mechanics (`06` The Pruner through `B2` The Conduit-Centipede).

---

## 0. Current Build (December 2026 overhaul)

The combat rooms in the game no longer use the 4 m tile GLBs described below. Each room is generated from one layout spec, as a few merged meshes plus its own painted floor, to match The Conduit-Centipede's arena.

| What | Where |
| :--- | :--- |
| Layouts (walls, cover, breakables, vents, spawns, colours) | `ClaudeModels/Source/f2_rooms_kit/spec.py` |
| Blender builder (rooms, floors, props) | `ClaudeModels/Source/f2_rooms_kit/build.py` (shares helpers with `f1_rooms_kit`) |
| Scene generator (refuses layouts with blocked spawns or doors) | `ClaudeModels/Source/f2_rooms_kit/gen_scenes.py` |
| Meshes, textures, materials | `forest-return/assets/environment/floor2/kit/` |
| Prop scenes / scripts | `forest-return/scenes/environment/floor2/`, `forest-return/scripts/environment/` |
| Test | `forest-return/tests/test_floor2_rooms.gd` |
| Rooms before the overhaul | `ClaudeModels/Backup_Original/floor2_rooms_before_overhaul/` |

**To change a room:** edit `spec.py`, run `blender -b --factory-startup -P build.py -- <room id>` (or `floor:<room id>` for the floor only), let Godot import, then run `python gen_scenes.py`. **`gen_scenes.py` overwrites the six room scenes**, so hand edits made to them in the editor are lost.

| Room | Size | Landmark |
| :--- | :--- | :--- |
| 01 Lab Square | 16 x 16 | Specimen core: a flower in a round tank |
| 02 Grow Hall | 24 x 16 | Seedling conveyor and travelling grow rig |
| 03 L-Conduit | 20 x 20 | Overhead pipes, pumps, sap outflow trench |
| 04 Cross Atrium | 24 x 24 | Two giant agitator tanks below, one pressure vent |
| 05 T-Incubator | 24 x 16 | Giant flower growing out of a tank below |
| 06 Pressure Hall (new) | 24 x 20 | Turbine flywheel, three pressure vents |

**Interactive pieces**
- **Hydro pillars, vats, grow beds, pipe bundles:** solid cover. Walking enemies go around them.
- **Flask crate, herb shelf:** break to player attacks.
- **Sap canister:** bursts for 10 damage to nearby enemies and leaves a gold spill that keeps hurting them for 4.5 s. Never hurts players.
- **Seed pod:** heals the player who breaks it by 8.
- **Pressure vent:** while enemies are alive it blows about every 7 s after a 1.1 s orange warning, for 12 damage to players and 20 to enemies. Hit it and it blows early in gold: 34 to enemies, none to players, then 4 s before it can be struck again.

The sections below are the original design bible for the older modular pieces.

---

## 1. Visual Direction, Palette & Isometric Readability

### 1.1 Aesthetic Pillar: "Sterile Wet-Lab Gone Overgrown"
Unlike Floor 1's dusty rust-and-sepia trashbin ([Floor1_Trashbin_AssetBible.md](Floor1_Trashbin_AssetBible.md)), Floor 2 shifts into a **damp, cool, clinical extraction facility**—scratched slate-blue steel, aged brass manifolds, wet tiled floors, recessed drainage channels, and pressurized glass conduits glowing softly with harvested plant sap.
- **Value & Saturation Discipline:** Keep Floor 2 floors and walls **mid-dark, cool, and muted** (`#263138`, `#313F47`, `#3A3D3B`) so Floor 2 enemies (off-white **Pruner**, fiery vermilion **Brood-Hopper**, cobalt **Glasswing Skimmer**, chartreuse **Pitcher-Mortar**, amber-brown **Conduit-Centipede**) and attack telegraphs (`#FF2A5F`, `#00E5FF`, `#AEE81E`, `#FFE14D`) pop crisply at isometric distance.
- **Signature Motifs:** Ribbed brass pipe collars, stenciled lab bays, wet floor grates, shallow hydro-channels (readability for aerial **Glasswing Skimmer** shadows!), and breakable pressurized glass cylinders filled with pale mint fluid.

### 1.2 Floor 2 Environment Master Palette

| Material Role | Primary Hex | Shadow / Grime Hex | Highlight / Wear Hex | Usage Rule |
| :--- | :--- | :--- | :--- | :--- |
| **Lab Slate Concrete / Tile** | `#2B353B` (Cool Slate) | `#1B2226` (Wet Shadow) | `#425059` (Tile Edge) | Base modular floors, walls, curbs, columns |
| **Industrial Slate-Blue Steel** | `#314454` (Lab Steel) | `#1E2A34` (Oil Blue) | `#4B6478` (Scratched Edge) | Bulkheads, doorways, lab frames, pipe brackets |
| **Aged Brass & Bronze** | `#7A6334` (Lab Brass) | `#46381C` (Tarnished) | `#A6894A` (Polished Rim) | Valve wheels, conduit clamps, vat rings, hinges |
| **Hydroponic Glass** | `#8CD8D0` (Aqua Tint) | `#3A6E6B` (Thick Rim) | `#D8F5F2` (Specular Edge) | Translucent `BLEND` (`alpha = 0.24–0.32`) containment vats & tubes |
| **Muted Lab Sap / Coolant** | `#235A4E` (Deep Hydro) | `#14332C` (Channel Void) | `#4DFFBE` (Active Pulse) | Low-intensity environmental pipe glow (kept dimmer than enemy heals!) |
| **Stagnant Floor Water** | `#1B2D30` (Damp Slate) | `#101A1C` (Drain Pit) | `#3E5D61` (Wet Sheen) | Recessed hydro-channels & puddles |
| **Trapped Lab Flora** | `#3C6335` (Muted Kelp) | `#223A1E` (Deep Leaf) | `#5D8E43` (Sprout Tip) | Background grow-rack greenery (desaturated vs. living enemies) |

### 1.3 Technical & Modeling Standards
- **Scale & Grid:** `1 Blender Unit = 1 meter`. Modular floor & wall kit snaps to a **4m × 4m** macro grid (`2m × 2m` cover sub-grid, `1m` props).
- **Orientation & Origin:** Front faces `-Y`, up is `+Z`, grounded cleanly at `Z = 0` (recessed drains/grates extend into `-Z`).
- **Material Rule:** **Pure glTF-native Principled PBR** (no procedural `Noise`/`ColorRamp`/`Bump` nodes) so Godot 4 imports colors, metallic finishes, emissions, and `BLEND` glass transparency intact.
- **Camera Cutaway Rule:** North (`+Y`) & West (`-X`) walls full height (`5.0m–6.0m`); South (`-Y`) & East (`+X`) boundaries low curbs/glass rails (`0.7m–1.1m`).
- **Collision Proxies:** Include clean simplified `UCX_` / `_Col` meshes (boxes/cylinders) so **Pruner** dashes, **Brood-Hopper** leaps, and **Conduit-Centipede** coils never snag on pipe flanges.

---

## 2. Category A: Modular Floor Tiles *(Walkable Lab Surfaces)*

> **Art Goal:** Smooth wet-lab surfaces with subtle tile seams so **Glasswing Skimmer** oval shadows, **Pitcher-Mortar** acid rings, and **Vial-Hauler** splash decals read with crystal clarity.

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Technical Notes |
| :-: | :--- | :-: | :--- | :--- |
| A1 | `F2_Floor_LabTile_4x4` | `4m × 4m × 0.2m` | Damp slate-blue composite floor tiles (`#2B353B`) with chamfered grout seams, brass corner anchor bolts, and subtle moss/water stains. Build **3 variants** (Clean, Cracked, Damp-Moss). | Walkable top strictly flat at `Z = 0`. Low-contrast grout keeps combat telegraphs sharp. |
| A2 | `F2_Floor_DrainGrate_4x4` | `4m × 4m × 0.2m` | Chunky dark steel grating over a shallow recessed wet hydro-channel (`-0.25m` deep) with dim teal pipes visible underneath. | Thick grate bars (`0.06m`) to prevent isometric shimmering/aliasing. |
| A3 | `F2_Floor_HydroTrench_4x4` | `4m × 4m` | Tile bisected by a `1.1m`-wide sunken nutrient trough filled with dark murky teal water (`#1B2D30`) and rusted pipe ribs crossing below. | Flat collision bridge at `Z = 0` so player dashes and **Brood-Hopper** landings never snag. |
| A4 | `F2_Floor_GlassWalkway_4x4` | `4m × 4m × 0.2m` | Reinforced steel frame supporting thick translucent aqua floor panels (`#8CD8D0`) showing faint glowing sub-floor sap conduits running underneath. | Great focal tile near boss doors and extraction cores. |
| A5 | `F2_Floor_TrimBrass_4x1` | `4m × 1m × 0.05m` | Beveled brass-and-slate threshold curb strip with stenciled lane arrows and bolt heads. | Marks doorways, pipe-grate ambush zones, and elevated mortar pads. |

---

## 3. Category B: Modular Walls, Extraction Bays & Lab Doors

> **Art Goal:** Frame the arena as a gleaming-turned-neglected hydroponics factory towering upward with vertical glass tanks and brass manifolds.

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Technical Notes |
| :-: | :--- | :-: | :--- | :--- |
| B1 | `F2_Wall_LabBay_4m` | `4m W × 1.1m D × 5.8m H` | Slate-blue steel & concrete wall bay with recessed observation glass slits, brass framing strips, and sparse wet kelp/moss creeping up lower seams. Build **2 variants** (Standard, Cracked Glass). | Flat inner collision plane at `Y = 0`. |
| B2 | `F2_Wall_GrowRackAlcove_4m` | `4m W × 1.6m D × 5.8m H` | Recessed 3-tier vertical hydroponic shelf packed with dark muted potted seedlings, dim horizontal grow-light bars, and drip tubes. | Strong Floor 2 visual identity; **visual backdrop only** (keeps bright green strictly for living enemies/trapped plants). |
| B3 | `F2_Wall_SapManifold_4m` | `4m W × 1.3m D × 5.8m H` | Wall bolted with thick vertical brass-clamped glass conduit tubes pulsing faintly with muted hydro-sap (`#235A4E` → `#4DFFBE`), plus pressure dials and shutoff valves. | Visual link to **Sap-Siphon** tethers and **Conduit-Centipede** spine tubes! |
| B4 | `F2_Wall_LowCurbGlass_4m` | `4m W × 0.6m D × 1.0m H` | Camera-side (South/East) boundary: low slate retaining curb topped with thick brass posts and half-cracked aqua safety glass panels. | Unobstructed isometric sightline with clear solid boundary read. |
| B5 | `F2_Wall_CornerManifold_2x2` | `2m × 2m × 6.0m H` | Heavy chamfered corner column wrapped in bolted brass pipe clamps and vertical indicator strips. | Cleanly masks seams where perpendicular `4m` walls meet. |
| B6 | `F2_Door_AirlockIris_4m` | `4m W × 1.2m D × 4.6m H` | Circular-framed pressurized lab airlock bulkhead with sliding twin slate-blue blast doors and a brass status ring. | Separate `Door_L_Pivot` & `Door_R_Pivot`. Status ring swaps: dim crimson (`#FF2A5F`) locked → bio-mint (`#4DFFBE`) cleared. |

---

## 4. Category C: Combat Cover & Gameplay-Critical Obstacles

> **Combat Design Goal:** Support flanking around **Bark-Golem's** frontal shield, vertical cover against **Vial-Hauler** salvos & **Glasswing** needles, high-arc lob pockets for **Pitcher-Mortar**, and Boss **B2** pipe ambushes.

| # | Asset ID | Dimensions | Art & Visual Details | Gameplay & Modeling Notes |
| :-: | :--- | :--- | :--- | :--- |
| C1 | `F2_Cover_HydroPillar_2x2` | `2m × 2m × 4.8m H` | Octagonal concrete-and-brass structural column encased in vertical translucent conduit pipes (`#8CD8D0`) and protective lower steel bumpers. | Primary flanking pillar against **Bark-Golem** slams & **Pruner** diagonal dashes. Clean cylinder collider (`R = 0.95m`). |
| C2 | `F2_Cover_GrowBed_3x1.5` | `3.0m × 1.5m × 1.15m H` | Waist-high rectangular slate-and-brass planter trough filled with damp dark soil, drip-irrigation rings, and low muted fern sprouts. | **Mid-Height Cover:** Blocks **Pruner** dashes & **Glasswing** laser sights while letting **Pitcher-Mortar** & **Vial-Hauler** arcs fly cleanly *over*! |
| C3 | `F2_Cover_GlassSpecimenVat_2x2` | `1.6m Ø × 2.8m H` | Tall reinforced cylindrical extraction tank strapped in brass hoops, holding suspended muted kelp stems inside aqua fluid. | Breaks line-of-sight against **Sap-Siphon** tethers; optional destructible outer glass crack state. |
| C4 | `F2_Cover_PipeBarrier_3m` | `3.0m × 0.9m × 1.3m H` | Horizontal cluster of heavy flanged coolant/sap pipes anchored on concrete saddle blocks with brass valve wheels. | Guides player movement lanes and creates natural kiting loops around **Brood-Hopper** tadpole mines. |
| C5 | `F2_Hazard_PipeGrateHatch_4x4` | `4m × 4m × 0.25m` | **Conduit-Centipede Boss & Ambush Tile:** Circular reinforced bolted steel floor hatch (`3.0m Ø`) over a bubbling muted-mint pipe shaft. | Separate `Hatch_L_Pivot` & `Hatch_R_Pivot` jaws swing open with glowing `#4DFFBE` warning rim before **B2. The Conduit-Centipede** executes `PipeErupt_Ambush`! |

---

## 5. Category D: Breakable Lab Props & Loot Containers

> **Art Goal:** Glass-forward, crisp, tactile smashables that reinforce Floor 2's **glass-break VFX identity** and drop **Scrap** or **Seeds**.

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Destruction Notes |
| :-: | :--- | :--- | :--- | :--- |
| D1 | `F2_Break_FlaskCrate_1m` | `1.0m × 1.0m × 1.0m` | Slate-blue wire-frame delivery crate packed with small empty/glowing lab bottles (echoing **Vial-Hauler** design). | Intact mesh + 3–4 loose frame/glass debris chunks. Drops **Scrap** on smash. |
| D2 | `F2_Break_SapCanister_1m` | `0.65m Ø × 1.2m H` | Pressurized cylindrical brass-capped glass drum filled with pale glowing chartreuse-mint liquid (`#AEE81E`). | On break: shatters with crisp glass triangles + splashes a tiny harmless *or* enemy-damaging corrosive puddle! |
| D3 | `F2_Break_SeedPodCapsule_1m` | `0.9m Ø × 1.35m H` | Upright clear aqua extraction capsule on a brass tripod holding a glowing trapped Floor 2 seedling (`#62E882`). | Signature *Glass-Break* prop that releases sparkling green spores and drops **Seeds** for the Rat Society! |
| D4 | `F2_Break_HerbShelf_1.5m` | `1.5m × 0.6m × 1.3m H` | Slim corroded steel potting rack loaded with cracked terracotta/metal trays and dried experimental plants. | Destructible room-edge clutter that bursts cleanly during **Strong** cleaves or **Pruner** dash-slashes. |

---

## 6. Category E: Environmental Storytelling, Overhead Framing & Dressing

> **Art Goal:** Vertical lab parallax, gentle aquatic shimmer, and tragic experimental lore with zero playable-floor clutter.

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Technical Notes |
| :-: | :--- | :--- | :--- | :--- |
| E1 | `F2_Dress_OverheadPipes_Set` | `4m / 8m / 12m Spans` | 3 modular overhead pipe bridges & hanging brass-clamped glass sap hoses spanning `Z = 4.2m–6.8m`. | Adds dramatic vertical framing & parallax without obscuring aerial **Glasswing Skimmers**. |
| E2 | `F2_Dress_BrokenBioVat` | `1.8m Ø × 2.4m H` | Tilted, shattered cylindrical lab vat spilled at a room edge with cracked aqua glass shards and escaping roots crawling out across the wall. | Lore storytelling echoing the escaped/trapped plant hybrids. |
| E3 | `F2_Dress_DripPuddle_Set` | `1.2m–2.2m Flats` | 3 flat low-relief (`≤ 0.02m` thick) translucent damp water puddle decals with faint wet sheen (`#3E5D61`). | Purely decorative ground breakup (never looks like bright `#AEE81E` corrosive acid). |
| E4 | `F2_Dress_LabCart_Rolling` | `1.4m × 0.8m × 1.0m H` | Abandoned wheeled slate-blue lab trolley stacked with empty glass beakers, clipboards, and tangled hoses. | Great corner/alcove prop linking visually to **The Vial-Hauler**. |
| E5 | `F2_Dress_CreepingKelp_Set` | `0.4m–1.1m` | 3 stylized damp wall-moss & creeping vine ribbons (`#3C6335`) clinging to wet corners and pipe clamps. | Zero collision; stylized chunky silhouettes with crisp dark edges. |
| E6 | `F2_Light_GrowStripLamp` | `2.0m W × 0.25m D × 0.3m H` | Overhead/wall-mounted brass-framed horizontal glass tube grow-lamp emitting soft cool aqua-mint light (`#7CE8D6`). | Low-intensity atmospheric pools along walls; never competes with `#00E5FF` needle lasers or `#FF2A5F` slash arcs. |

---

## 7. Category F: Floor 2 Boss Arena & Progression Landmarks *(The Conduit-Centipede's Extraction Core)*

> **Art Goal:** Frame the multi-segment ambush battle against **B2. The Conduit-Centipede** and celebrate freeing the Floor 2 Plant to unlock the **Floor 3: Sovereign Conservatory** elevator.

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Gameplay Notes |
| :-: | :--- | :--- | :--- | :--- |
| F1 | `F2_Boss_ManifoldBackdrop_10m` | `10m W × 2.8m D × 7.5m H` | Colossal curved brass-and-slate hydroponic pump wall crowning the North end: twin towering aqua extraction vats, giant pressure dial, massive pipe elbows plunging into the arena floor, and glowing `#4DFFBE` sap manifolds. | Mirrors **B2. The Conduit-Centipede's** glass thorax & spine conduits! |
| F2 | `F2_Boss_PipeRing_Floor` | `10m Ø Ring` | Flush circular perimeter rail/grate track embedded in the boss floor around the central arena where the Centipede coils in Phase 1 & 2. | Pure visual landmark helping players read coiling & sweeping tail-pincer arcs. |
| F3 | `F2_Boss_ConservatoryLift_6x6` | `6m × 6m × 5.2m H` | Sleek arched ceramic-white, brass & aqua-glass botanical elevator leading up to **Floor 3: The Sovereign Conservatory**. | **Progression Exit:** Visually teases Floor 3's pristine ceramic/gold palette; unlocks when the Centipede drops the key in `Death_Liberation`. |
| F4 | `F2_Boss_PlantPedestal_2m` | `2.0m Ø × 0.65m H` | Circular brass-rimmed aqua hydro-basin in the center-north of the boss arena where the freed **Floor 2 Plant** takes root and blooms after defeating the Centipede. | Pairs with emerald mist + blooming fern VFX on boss defeat. |

---

## 8. Production Priority & Blender Modeling Queue

> **Output Directory:** `Models/Environment/Floor2/` (one `.blend` per asset or grouped category pack, pure glTF-native Principled PBR, grounded at `Z = 0`, front `-Y`, up `+Z`).

### Tier 1 — Playable Combat Room MVP *(Complete — 9/9 Modeled)*
- [x] **A1.** `F2_Floor_LabTile_4x4` *(in `F2_CatA_Floors.blend` — Clean, Cracked, Damp-Moss)*
- [x] **A2.** `F2_Floor_DrainGrate_4x4`
- [x] **A5.** `F2_Floor_TrimBrass_4x1`
- [x] **B1.** `F2_Wall_LabBay_4m` *(in `F2_CatB_WallsAndDoors.blend`)*
- [x] **B4.** `F2_Wall_LowCurbGlass_4m`
- [x] **B5.** `F2_Wall_CornerManifold_2x2`
- [x] **B6.** `F2_Door_AirlockIris_4m` *(Separated `Door_L_Pivot` & `Door_R_Pivot`)*
- [x] **C1.** `F2_Cover_HydroPillar_2x2` *(in `F2_CatC_CoverAndHazards.blend`)*
- [x] **C2.** `F2_Cover_GrowBed_3x1.5`

### Tier 2 — Room Variety, Lab Cover & Breakables *(Complete — 11/11 Modeled)*
- [x] **A3.** `F2_Floor_HydroTrench_4x4`
- [x] **A4.** `F2_Floor_GlassWalkway_4x4`
- [x] **B2.** `F2_Wall_GrowRackAlcove_4m`
- [x] **B3.** `F2_Wall_SapManifold_4m`
- [x] **C3.** `F2_Cover_GlassSpecimenVat_2x2`
- [x] **C4.** `F2_Cover_PipeBarrier_3m`
- [x] **D1.** `F2_Break_FlaskCrate_1m` *(in `F2_CatDE_BreakablesAndDressing.blend`)*
- [x] **D2.** `F2_Break_SapCanister_1m`
- [x] **D3.** `F2_Break_SeedPodCapsule_1m`
- [x] **D4.** `F2_Break_HerbShelf_1.5m`
- [x] **E6.** `F2_Light_GrowStripLamp`

### Tier 3 — Boss Arena & Lab Atmosphere *(Complete — 10/10 Modeled)*
- [x] **C5.** `F2_Hazard_PipeGrateHatch_4x4` *(Separated `Hatch_L_Pivot` & `Hatch_R_Pivot`)*
- [x] **F1.** `F2_Boss_ManifoldBackdrop_10m` *(in `F2_CatF_BossArena_Showcase.blend`)*
- [x] **F2.** `F2_Boss_PipeRing_Floor`
- [x] **F3.** `F2_Boss_ConservatoryLift_6x6`
- [x] **F4.** `F2_Boss_PlantPedestal_2m`
- [x] **E1.** `F2_Dress_OverheadPipes_Set`
- [x] **E2.** `F2_Dress_BrokenBioVat`
- [x] **E3.** `F2_Dress_DripPuddle_Set`
- [x] **E4.** `F2_Dress_LabCart_Rolling`
- [x] **E5.** `F2_Dress_CreepingKelp_Set`

### Reuse Notes (Save Modeling Time)
- **Floor slabs & grates:** Base geometry of `A1`/`A2` can be cloned directly from `F1_Floor_ConcreteSlab_4x4` and `F1_Floor_MetalGrate_4x4`, shifting palettes from warm sepia-rust to cool wet slate-blue (`#2B353B`) & aged brass (`#7A6334`).
- **Overhead pipes & corner pillars:** Reuse pipe curves from `F1_Dress_HangingCables_Set` and octagonal collision profiles from `F1_Cover_ReinforcedPillar_2x2`.
