# Forest Return — Floor 1 ("The Trashbin") Environment Asset & Modeling Bible

> **Sources of Truth:** [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md) & Concept Art [`Imagem do ChatGPT ... 13_11_11.png`](EnemiesReference/Imagem%20do%20ChatGPT%2019%20de%20dez.%20de%202026,%2013_11_11.png)  
> **Scope:** Modular 3D environment kit, combat cover, breakables, dressing, and boss arena landmarks for **Floor 1: The Trashbin** (the first combat floor of enemies — *excludes* the Rat Society base hub).  
> **Total Assets:** **30 Assets** across 6 categories, designed specifically to support Floor 1 enemy mechanics (`01` Compactor through `B1` The Harvester).

---

## 1. Visual Direction, Palette & Isometric Readability

### 1.1 Aesthetic Pillar: "Overgrown Brutalist Scrapyard"
Anchored directly in [`Imagem do ChatGPT ... 13_11_11.png`](EnemiesReference/Imagem%20do%20ChatGPT%2019%20de%20dez.%20de%202026,%2013_11_11.png), Floor 1 is the cavernous bottom of the megastructure where broken machines, crushed scrap, and failed plant hybrids are dumped:
- **Architecture:** Heavy, stepped brutalist concrete walls, recessed structural ribs, rusted iron chutes, exposed pipes, and thick sagging cables crossing the murky upper air.
- **Strict Value & Saturation Discipline:** Floor 1 environments must stay **dark, dusty, and low-saturation** so Floor 1 enemies (weathered ochre `#C88A2E`, crimson `#9E2B25`, glowing moss `#7EA83B`, cyan coolant `#4AC8D9`) and combat VFX (`#FF9E2C`, `#FF2A5F`, `#AEE81E`) pop instantaneously at isometric distance.
- **No Hub Warmth:** Reserve warm lantern amber (`#E89B3C`) and cozy wood brown (`#5C4028`) strictly for the Rat Society hub. Combat rooms use sickly olive haze, cold iron shadows, and muted grime.

### 1.2 Floor 1 Environment Master Palette

| Material Role | Primary Hex | Shadow / Grime Hex | Highlight / Wear Hex | Usage Rule |
| :--- | :--- | :--- | :--- | :--- |
| **Weathered Concrete** | `#35332A` (Dirty Olive) | `#24211C` (Dark Sepia) | `#4C4A3E` (Dusty Edge) | Base floors, brutalist walls, pillars, rubble |
| **Rusted Structural Iron** | `#4A352C` (Dark Rust) | `#261D1A` (Soot Iron) | `#6E4432` (Chipped Rust) | Grates, trash chutes, I-beams, gates, dumpsters |
| **Grimy Painted Metal** | `#464E3B` (Dead Olive) | `#2B3025` (Oil Stain) | `#8F6A2E` (Muted Hazard Ochre) | Hazard strips, crates, worklamps (kept duller than enemies) |
| **Stagnant Oil & Sludge** | `#232919` (Dark Oil) | `#141710` (Abyssal Pit) | `#3D4728` (Murky Sheen) | Floor drains, pit interiors (must not look like Mulch-Spitter's bright `#7EA83B` acid!) |
| **Environmental Flora** | `#44522E` (Dry Vine) | `#2C361E` (Deep Moss) | `#628236` (Stubborn Sprout) | Tangled wall vines & tiny floor sprouts (muted so living enemies pop) |
| **Ink Outline / Crease** | `#141210` (Deep Ink) | `#1B1E1A` (Charcoal) | — | Heavy beveled outer silhouettes; thinner interior panel grooves |

### 1.3 Isometric Camera & Modular Modeling Standards
- **Scale & Grid:** `1 Blender Unit = 1 meter`. Modular floor & wall kit snaps cleanly to a **4m × 4m** macro grid (with **2m × 2m** sub-grid for cover/pillars and **1m** props).
- **Orientation & Origin:**
  - All assets sit cleanly on `Z = 0` (except floor pits/drains which recess to `-Z`).
  - Front faces `-Y`, Up is `+Z`.
  - Floor tiles: Origin at center `(0, 0, 0)` or corner `(0, 0, 0)` (pick one consistently; **center-origin** is recommended for fast 90° rotation variants).
  - Wall modules: Origin at bottom-center of the inner floor edge so walls snap flush to floor tiles.
- **Camera Cutaway Rule:**
  - **North (`+Y`) & West (`-X`) Walls:** Full height (`4.5m–6.0m`) to frame the arena with vertical megastructure scale.
  - **South (`-Y`) & East (`+X`) Walls:** Low curbs/railings (`0.6m–1.1m`) so the isometric camera never obscures the player or enemy telegraphs.
- **Stylized Inked Geometry:** Avoid razor-sharp 90° CAD edges; bevel major corners (`0.03m–0.06m`) and slightly exaggerate bolt heads, pipe flanges, and concrete chips so they read cleanly from isometric distance.
- **Material Naming:** `Mat_F1_<Asset>_<Part>` (e.g., `Mat_F1_Pillar_Concrete`, `Mat_F1_Pillar_BumperRust`).
- **Collision Proxies:** Include a clean simplified `UCX_` / `_Col` mesh (cylinders for pillars, boxes for dumpsters/walls) so Weed-Wacker charges (`WallCrash_Impact`) and Scrap-Isopod rebounds (`Roll_WallBounce`) never snag on decorative bolts or rubble.

---

## 2. Category A: Modular Floor Tiles *(Walkable Arena Surfaces)*

> **Art Goal:** Low-frequency noise, subtle tile seams, and clear value separation from combat floor decals (red charge rails, chartreuse puddles, orange circles).

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Technical Notes |
| :-: | :--- | :-: | :--- | :--- |
| A1 | `F1_Floor_ConcreteSlab_4x4` | `4m × 4m × 0.2m` | Poured industrial olive-sepia concrete (`#35332A`) with chamfered expansion joints, subtle spalling/cracks, oil stains, and recessed metal tie-down rings. Build **3 variants** (Clean, Cracked, Moss-Crevice). | Flat walkable top at `Z = 0`. Keep crack displacement shallow (`≤ 0.02m`) so decals project cleanly without clipping. |
| A2 | `F1_Floor_MetalGrate_4x4` | `4m × 4m × 0.2m` | Heavy bolted iron frame (`#4A352C`) surrounding a dark criss-cross steel floor grating with a blacked-out sub-floor void (`#141710`) underneath. | Use thick chunky grate bars (`0.06m` wide) rather than thin wire mesh so it doesn't shimmer/alias at isometric distance. |
| A3 | `F1_Floor_SludgeDrain_4x4` | `4m × 4m` | Concrete slab split down the middle by a `1.0m`-wide recessed drainage trench (`-0.25m` deep) covered by broken/missing grate slats, showing dark stagnant oil (`#232919`) below. | Walkable collision bridge stays flat at `Z = 0` so player movement & Compactor wheels never snag in the gutter. |
| A4 | `F1_Floor_ScrapPath_4x4` | `4m × 4m` | Packed grime/earth (`#24211C`) over broken concrete with half-buried rusted gears, bent rebar, and crushed pipe segments pressed flush into the mud. | Keep all embedded scrap silhouette relief `≤ 0.04m` high so it reads as rich texture without looking like solid cover. |
| A5 | `F1_Floor_HazardTrim_4x1` | `4m × 1m × 0.05m` | Chipped, faded ochre-and-soot diagonal hazard stripe curb (`#8F6A2E` / `#24211C`) with heavy rust scuffing along the edges. | Modular border strip placed in front of Trash Chutes, Compactor Pits, and Doorways to give players instant spatial cues. |

---

## 3. Category B: Modular Walls, Chutes & Room Boundaries

> **Art Goal:** Towering, oppressive megastructure silhouettes on the North/West edges; clean low-profile boundaries on the South/East edges.

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Technical Notes |
| :-: | :--- | :-: | :--- | :--- |
| B1 | `F1_Wall_BrutalistBay_4m` | `4m W × 1m D × 5.5m H` | Directly inspired by the concept art: stepped concrete buttresses, deep recessed upper window/vent alcoves, weeping dark rust streaks, and sparse dry olive vines (`#44522E`) hanging from the upper ledge. | Build **2 variants** (Standard Bay, Damaged/Cracked Bay with exposed rebar). Flat inner collision plane at `Y = 0`. |
| B2 | `F1_Wall_TrashChute_4m` | `4m W × 1.8m D × 5.5m H` | Slanted, riveted dark-iron garbage chute (`#4A352C`) jutting out of a concrete wall with a hinged rusted flap and piled scrap at its mouth. **Gameplay role:** Spawn chute where Compactors and Scrap-Isopods drop into the room! | Separate pivot `ChuteFlap_Pivot` at top hinge so the flap can clatter open when enemies spawn. |
| B3 | `F1_Wall_PipeRack_4m` | `4m W × 1.2m D × 5.5m H` | Concrete wall bolted with 3 massive vertical/horizontal corroded coolant & exhaust pipes, rusted valve wheels, and a broken pressure dial. | Great attachment point for subtle environmental steam puff VFX (purely ambient, low opacity `#B8B5A8` so it never looks like Care-Pod vent steam). |
| B4 | `F1_Wall_LowCurb_4m` | `4m W × 0.6m D × 0.9m H` | Camera-side (South/East) boundary: battered knee-high concrete retaining curb topped with bent, broken iron safety railings and chipped yellow warning paint. | Keeps the isometric camera 100% unobstructed while clearly marking the solid arena wall for Scrap-Isopod bounces and Weed-Wacker crashes. |
| B5 | `F1_Wall_CornerPillar_2x2` | `2m × 2m × 6.0m H` | Massive chamfered concrete-and-steel corner column with riveted iron corner-guards and heavy anchor bolts. | Masks seams cleanly wherever two perpendicular `4m` walls meet; works for both inner and outer corners. |
| B6 | `F1_Door_CompactorGate_4m` | `4m W × 1.2m D × 4.5m H` | Heavy industrial bulkhead doorway with jagged interlocking metal blast-teeth (echoing The Compactor's jaws) and an overhead status lamp housing. | Rigged/separated `Gate_Upper` & `Gate_Lower` meshes for open/close sliding. Overhead lamp swaps material: dim crimson (`#9E2B25`) when room is locked, pale bio-mint (`#4DFFBE`) when cleared. |

---

## 4. Category C: Combat Cover & Gameplay-Critical Obstacles

> **Combat Design Goal:** Every obstacle in Floor 1 exists to supercharge Floor 1 enemy mechanics—giving players walls to stun the **Weed-Wacker** (`WallCrash_Impact`), rebound angles for the **Scrap-Isopod** (`Roll_WallBounce`), cover against **The Harvester's** `P1_MissileBarrage`, and pits for **Strong** form knockback.

| # | Asset ID | Dimensions | Art & Visual Details | Gameplay & Modeling Notes |
| :-: | :--- | :-: | :--- | :--- |
| C1 | `F1_Cover_ReinforcedPillar_2x2` | `2m × 2m × 4.5m H` | Thick octagonal concrete column wrapped at waist height (`0.6m–1.8m`) in scarred, bolted iron bumper plates (`#4A352C`) with stenciled faded numbers (`01`, `B-4`) and hanging vines near the top. | **#1 Floor 1 Gameplay Prop:** Primary bait target for Weed-Wacker charges and Harvester missiles. Keep footprint cleanly octagonal/cylindrical (`Col` cylinder `R = 0.95m`) so players glide smoothly around it while baiting. |
| C2 | `F1_Cover_CompressedTrashCube_2x2` | `2m × 2m × 1.6m H` | Crushed bale of compacted scrap metal, protruding wheel rims, bent pipes, and dead tangled vines tightly bound by thick steel strapping bands. | **Mid-Height Cover:** Blocks Weed-Wackers, Scrap-Isopods, and line-of-sight projectiles, while **Care-Pods** (`Hop_AirLoop`) and **Mulch-Spitter** lobs (`Attack_Lob`) arc cleanly *over* it! |
| C3 | `F1_Cover_RustDumpster_3x2` | `3m × 2m × 1.5m H` | Heavy trapezoidal rusted industrial skip (`#464E3B` / `#4A352C`) with ribbed steel sides, lifted/broken lid, and overflowing scrap junk inside. | Asymmetric lane-divider that creates interesting ricochet geometry for Scrap-Isopods and funnels Compactor packs into choke points for **Strong** cleaves. |
| C4 | `F1_Hazard_CompactorPit_4x4` | `4m × 4m × 1.2m Deep` | Recessed square floor pit framed by chipped hazard trim, housing 2 massive slow-turning rusted interlocking crusher gears inside a dark oil void. | **Environmental Hazard:** Player can dash *over* it; knocking low-weight enemies (**Compactor** `Stagger_Knockback` or **Care-Pod**) into the pit instantly crushes them! Separate `Gear_L` & `Gear_R` pivots for slow continuous rotation. |
| C5 | `F1_Hazard_HeatedGrate_4x4` | `4m × 4m × 0.2m` | **Harvester Boss Arena Tile:** Heavy cast-iron grate over glowing recessed smelter coils. Dormant dark ash-iron in Phase 1; coils flare searing furnace orange (`#FF4D00` → `#FFF07C`) during Phase 2 (`P2_Transition_OpenFurnace` & `P2_VacuumPull_Loop`). | Use a dedicated emissive sub-mesh `Grate_Coils` (`Mat_F1_BossGrate_Emissive`) so code can cleanly animate heat-up warning → active burn → cool-down. |

---

## 5. Category D: Breakable Props & Loot Containers

> **Art Goal:** Slightly lighter edge wear or subtle glass/metal sheen so players intuitively recognize them as smashable clutter that explodes satisfyingly on dash or attack.

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Destruction Notes |
| :-: | :--- | :-: | :--- | :--- |
| D1 | `F1_Break_ScrapCrate_1m` | `1.0m × 1.0m × 1.0m` | Riveted sheet-metal & timber utility crate bound with rusted corner brackets and a faded stencil. | Model both **Intact** mesh and **3–4 loose Debris Chunks** (bent lid, side panels) for instant swap + physics burst on hit. Drops **Scrap** currency. |
| D2 | `F1_Break_OilBarrel_1m` | `0.7m Ø × 1.1m H` | Dented cylindrical industrial drum in muted ochre (`#8F6A2E`) or dark rust (`#6E4432`) with embossed ribs and a weeping black oil streak. | On break: crumples/pops with a crisp dark oil-smoke puff (`#1E1D1B`) and brief knockback stagger to adjacent Compactors. |
| D3 | `F1_Break_BrokenTerrarium_1m` | `0.9m Ø × 1.3m H` | Discarded, cracked glass dome cylinder sitting on a rusted brass ring, holding a trapped glowing sprout (`#628236`). | **Signature Prop:** Uses the *Glass-Break* VFX loop (sparkling glass triangles + floating green spores) and drops **Seeds** for the Rat Society! |
| D4 | `F1_Break_ScrapPile_2m` | `2.0m × 1.5m × 0.7m H` | Low mound of broken robot gears, tangled dead vines, and dented chassis plates. | Destructible clutter placed along room edges; shatters cleanly on **Strong** cleaves or Weed-Wacker charges (`Charge_Run`) so charges feel devastating! |

---

## 6. Category E: Environmental Storytelling, Overhead Framing & Dressing

> **Art Goal:** Give Floor 1 the moody, vertical megastructure atmosphere of [`Imagem do ChatGPT ... 13_11_11.png`](EnemiesReference/Imagem%20do%20ChatGPT%2019%20de%20dez.%20de%202026,%2013_11_11.png) without adding visual clutter to the playable floor.

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Technical Notes |
| :-: | :--- | :-: | :--- | :--- |
| E1 | `F1_Dress_HangingCables_Set` | `4m / 8m / 12m Spans` | 3 modular sagging catenary bundles of thick insulated power cables, coiled hoses, and dry hanging vines draped high between walls (`Z = 4.0m–6.5m`). | Signature silhouette from the concept art. Keep geometry clean (6–8 sided tubes) with no collision; adds massive depth in perspective/isometric camera parallax. |
| E2 | `F1_Dress_ScrapRobotWreck` | `1.6m × 1.4m × 1.1m H` | Half-buried, hollowed-out vintage gardener-bot torso (reusing visual language from the concept art & Weed-Wacker) with rusted joints and a tiny living sprout growing out of its cracked visor. | Non-playable background/edge prop reinforcing the lore of discarded robot-plant hybrids. |
| E3 | `F1_Dress_RubbleCluster_Set` | `0.8m–1.8m Clusters` | 3 modular piles of chunky inked concrete blocks, bent steel rebar rods, and scattered bolts. | Used to break up straight geometric intersections where `F1_Wall_*` modules meet `F1_Floor_*` tiles (non-blocking or merged into wall collision). |
| E4 | `F1_Dress_DeadVineMat` | `2m × 3m Drapes` | Clumps of dry, tangled brown-olive vines (`#44522E`) and wilted leaves draped over wall ledges, pipes, and pillars. | Use stylized chunky leaf cards/clusters with thick ink outlines (not noisy photorealistic alpha foliage). |
| E5 | `F1_Dress_StubbornSprout_Set` | `0.3m–0.6m H` | 3 tiny stylized plant sprouts (`#628236`) pushing bravely up through cracks in concrete corners. | Purely decorative (zero collision); gently sways in shader/wind. Visually guides the player's eye toward room exits and the trapped Floor 1 Plant. |
| E6 | `F1_Light_CagedWorklamp` | `0.4m × 0.4m × 0.6m` | Rusted industrial wall-mounted or hanging caged bulkhead lamp with a grimy glass bulb emitting dim, dusty olive-amber light. | Keep emissive low-intensity so it creates atmospheric pools along walls without ever competing with `#FF9E2C` melee telegraphs. |

---

## 7. Category F: Floor 1 Boss Arena & Progression Landmarks *(The Harvester's Furnace Bay)*

> **Art Goal:** Frame the capstone fight against **B1. The Harvester** and deliver the emotional payoff of freeing the Floor 1 Plant and unlocking the Floor 2 elevator.

| # | Asset ID | Dimensions | Art & Visual Details | Modeling & Gameplay Notes |
| :-: | :--- | :-: | :--- | :--- |
| F1 | `F1_Boss_FurnaceBackdrop_8m` | `8m W × 2.5m D × 7.5m H` | Colossal riveted cast-iron smelter wall crowning the North end of the boss arena: giant barred slag furnace, twin belching smokestacks, pressure gauges, and glowing magma-orange intake pipes feeding the floor grates. | Iconic boss room backdrop that visually ties the arena to The Harvester's crimson furnace chassis. |
| F2 | `F1_Boss_CraneRail_Overhead` | `12m Span × 1.5m H` | Heavy rusted steel overhead I-beam gantry with a stalled scrap-claw hook dangling in the far north background (`Z = 6.0m+`). | Pure vertical framing & shadow-casting depth; reinforces the industrial trash-processing scale. |
| F3 | `F1_Boss_ElevatorLift_6x6` | `6m × 6m × 5.0m H` | Heavy industrial freight elevator platform behind the boss arena: bolted iron diamond-plate floor, folding scissor-gate, thick hoist chains, and a glowing key-slot console. | **Progression Exit:** Locked with rusted chains until The Harvester drops the elevator key during `Death_PlantLiberation`; interacting opens the scissor-gate to ascend to Floor 2 (Hydroponics). |
| F4 | `F1_Boss_PlantPedestal_2m` | `2.0m Ø × 0.6m H` | Circular cracked concrete grate/basin in the center-north of the arena where the freed **Floor 1 Plant** takes root and blooms after defeating The Harvester. | Pairs with a clean burst of emerald moss/petals when activated—visually transforming the bleakest room on Floor 1 into a beacon of returning nature. |

---

## 8. Production Priority & Blender Modeling Queue

> **Output Directory:** `Models/Environment/Floor1/` (one `.blend` per asset or grouped modular kit file per category).

### Tier 1 — Playable Combat Room MVP *(Complete — 9/9 Modeled + [Showcase Room](Models/Environment/Floor1/F1_Tier1_MVP_Showcase.blend) & [Preview](Models/Environment/Floor1/Previews/F1_Tier1_MVP_Showcase.png))*
- [x] **A1.** `Models/Environment/Floor1/F1_Floor_ConcreteSlab_4x4.blend` *(3 variants: Clean, Cracked, Moss)*
- [x] **A2.** `Models/Environment/Floor1/F1_Floor_MetalGrate_4x4.blend`
- [x] **A5.** `Models/Environment/Floor1/F1_Floor_HazardTrim_4x1.blend`
- [x] **B1.** `Models/Environment/Floor1/F1_Wall_BrutalistBay_4m.blend`
- [x] **B4.** `Models/Environment/Floor1/F1_Wall_LowCurb_4m.blend`
- [x] **B5.** `Models/Environment/Floor1/F1_Wall_CornerPillar_2x2.blend`
- [x] **B6.** `Models/Environment/Floor1/F1_Door_CompactorGate_4m.blend` *(Separated `Gate_Upper_Pivot` & `Gate_Lower_Pivot` + locked/open lamp materials)*
- [x] **C1.** `Models/Environment/Floor1/F1_Cover_ReinforcedPillar_2x2.blend` *(Cylinder `UCX_` proxy for Weed-Wacker & Scrap-Isopod testing)*
- [x] **C2.** `Models/Environment/Floor1/F1_Cover_CompressedTrashCube_2x2.blend` *(Mid-height cover for Care-Pod & Mulch-Spitter arcs)*

### Tier 2 — Room Variety, Hazards & Breakable Juice *(Complete — 11/11 Modeled + [Showcase Room](Models/Environment/Floor1/F1_Tier2_Showcase.blend) & [Preview](Models/Environment/Floor1/Previews/F1_Tier2_Showcase.png))*
- [x] **A3.** `Models/Environment/Floor1/F1_Floor_SludgeDrain_4x4.blend`
- [x] **A4.** `Models/Environment/Floor1/F1_Floor_ScrapPath_4x4.blend`
- [x] **B2.** `Models/Environment/Floor1/F1_Wall_TrashChute_4m.blend` *(Separated `ChuteFlap_Pivot` at top hinge for enemy spawns)*
- [x] **B3.** `Models/Environment/Floor1/F1_Wall_PipeRack_4m.blend`
- [x] **C3.** `Models/Environment/Floor1/F1_Cover_RustDumpster_3x2.blend`
- [x] **C4.** `Models/Environment/Floor1/F1_Hazard_CompactorPit_4x4.blend` *(Separated `Gear_L_Pivot` & `Gear_R_Pivot` twin crusher rollers)*
- [x] **D1.** `Models/Environment/Floor1/F1_Break_ScrapCrate_1m.blend` *(Intact crate + 4-piece `Debris` sub-collection)*
- [x] **D2.** `Models/Environment/Floor1/F1_Break_OilBarrel_1m.blend`
- [x] **D3.** `Models/Environment/Floor1/F1_Break_BrokenTerrarium_1m.blend` *(Translucent glass dome + glowing trapped sprout)*
- [x] **D4.** `Models/Environment/Floor1/F1_Break_ScrapPile_2m.blend`
- [x] **E6.** `Models/Environment/Floor1/F1_Light_CagedWorklamp.blend`

### Tier 3 — Boss Arena & Megastructure Atmosphere *(Complete — 10/10 Modeled + [Boss Arena Showcase](Models/Environment/Floor1/F1_Tier3_BossArena_Showcase.blend) & [Preview](Models/Environment/Floor1/Previews/F1_Tier3_BossArena_Showcase.png))*
- [x] **C5.** `Models/Environment/Floor1/F1_Hazard_HeatedGrate_4x4.blend` *(Dedicated `Grate_Coils_Pivot` emissive coils for Harvester Phase 2)*
- [x] **F1.** `Models/Environment/Floor1/F1_Boss_FurnaceBackdrop_8m.blend` *(Twin smokestacks, barred slag furnace, glowing intake pipes)*
- [x] **F2.** `Models/Environment/Floor1/F1_Boss_CraneRail_Overhead.blend` *(12m steel I-beam gantry + `Crane_Trolley_Pivot` scrap-claw)*
- [x] **F3.** `Models/Environment/Floor1/F1_Boss_ElevatorLift_6x6.blend` *(Folding `Elevator_Gate_Pivot` + glowing key-slot console)*
- [x] **F4.** `Models/Environment/Floor1/F1_Boss_PlantPedestal_2m.blend` *(Cooling-glow basin for freed Floor 1 Plant)*
- [x] **E1.** `Models/Environment/Floor1/F1_Dress_HangingCables_Set.blend` *(4m, 8m, and 12m sagging cable & vine bundles)*
- [x] **E2.** `Models/Environment/Floor1/F1_Dress_ScrapRobotWreck.blend` *(Half-buried gardener-bot torso with living visor sprout)*
- [x] **E3.** `Models/Environment/Floor1/F1_Dress_RubbleCluster_Set.blend` *(Small, Medium, and Large concrete + rebar clusters)*
- [x] **E4.** `Models/Environment/Floor1/F1_Dress_DeadVineMat.blend` *(Chunky stylized wall vine drape)*
- [x] **E5.** `Models/Environment/Floor1/F1_Dress_StubbornSprout_Set.blend` *(Tiny, Medium, and Tall floor crack sprouts)*
