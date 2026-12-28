# Forest Return — Base Level (Mother Tree & Rat Village) Asset List

> **Scope:** **Start-of-Game (Stage 0 / Derelict State)** of the playable hub level where the player respawns after dying, chooses their form (Strong / Mid / Fast), upgrades gear with the Rats, and enters runs.  
> **Primary Visual References:**  
> - [TreeHouse.png](EnemiesReference/TreeHouse.png) — Industrial atrium shell, colossal Mother Tree, warm canvas-tent Rat Village ("RATOS") alcove, and root-framed subterranean run entrance ("SUBTERRÂNEO").  
> - [TreeHouse2.png](EnemiesReference/TreeHouse2.png) — Massive flanking piles of discarded tech-trash (dead robots, CRTs, cables) and the tiny fragile glowing root-hollow oasis with a small bio-spring and struggling sprouts.  
> **Later-Phase Exclusion:** Lush endgame garden blooms, restored wooden/stone houses, and full green canopy overgrowth are intentionally deferred to a later task—this document defines **only the start-of-game assets** plus lightweight empty plot/socket placeholders so the village can grow cleanly during progression.
>
> **Built:** the hall, its areas and the garden that grows in it are described in [HubGardenGuide.md](HubGardenGuide.md).

---

## 1. Visual Direction & Color Contrast

Unlike Floor 1 combat rooms ([Floor1_Trashbin_AssetBible.md](Floor1_Trashbin_AssetBible.md)), the Base Hub introduces **two pockets of fragile warmth and hope** inside the cold, derelict megastructure atrium:

| Zone / Material Role | Primary Hex | Shadow / Secondary Hex | Accent / Glow Hex | Usage Rule |
| :--- | :--- | :--- | :--- | :--- |
| **Atrium Concrete & Shell** | `#2E3538` (Cold Slate) | `#1B2022` (Deep Shadow) | `#536166` (Window Rim) | Tall surrounding walls, mezzanine balconies, cracked floor slabs |
| **Rusted Iron & Pipes** | `#4A352C` (Dark Rust) | `#251C19` (Soot Iron) | `#6E4A36` (Chipped Rust) | I-beams, ladders, wall pipes, scaffolding, cable trays |
| **Mother Tree Bark & Roots** | `#473A2E` (Gnarled Bark) | `#241D17` (Root Crevice) | `#62E882` (Sap Glow Vein) | Towering central trunk & floor-cracking root system |
| **Rat Village Warmth** | `#7A5E42` (Patched Canvas) | `#543E2B` (Scrap Wood) | `#FFB347` (Lantern Amber) | Tents, workbench tables, stools, hanging amber lanterns |
| **Trash & Dead Tech** | `#3B4248` (Scrap Steel) | `#1E2124` (Cable Rubber) | `#8C5338` (Rusted Droid) | CRT monitors, broken robot shells, server boxes, cables |
| **Fragile First Flora** | `#4D7D3A` (Stubborn Moss) | `#2D4728` (Dark Fern) | `#5CFFE6` / `#FF8F5E` / `#9B7DFF` | Bio-spring puddle, sparse glowing sprouts & cave mushrooms |

### Technical Standards
- **Scale & Grid:** `1 Blender Unit = 1 meter`, front faces `-Y`, up is `+Z`, all assets grounded cleanly at `Z = 0` (`Mat_Hub_<Asset>_<Part>`).
- **Material Rule:** Pure **glTF-native Principled PBR** (no procedural `Noise`/`ColorRamp`/`Bump` nodes) so Godot 4 imports colors, emissions, and glass transparency intact.
- **Camera Cutaway Rule:** Keep North (`+Y`), West (`-X`, Rat Village alcove), and East (`+X`, Subterranean tunnel) walls full height (`6.0m–9.0m`) to frame the atrium; keep the South (`-Y`) camera side open with low concrete curbs and foreground scrap mounds.

---

## 2. Category A: Hero Landmark — The Mother Tree & Respawn Hollow *(Priority 1)*

> **Gameplay Role:** Exact spawn point where the player's body is dropped and reabsorbed/reborn between runs. Visual centerpiece of the entire base.

| # | Asset ID | Est. Size | Reference Cue | Visual & Modular Notes |
| :-: | :--- | :--- | :--- | :--- |
| A1 | `Hub_MotherTree_Trunk` | `5.5m Ø × 11.0m H` | `TreeHouse.png`, `TreeHouse2.png` | Colossal ancient gnarled trunk rising through the atrium ceiling opening. Sculpt sparse dead/struggling branches with only a few dry leaves (`~10%` canopy at game start). Include recessed **emissive sap-vein strips (`#62E882`)** pulsing softly inside bark cracks. |
| A2 | `Hub_MotherTree_RootArch_A/B/C` | `3.5m–6.5m L` | `TreeHouse.png`, `TreeHouse2.png` | 3 modular sweeping root buttresses arching out from the trunk base to crack through concrete floor tiles and frame the central spawn hollow. Separate assets so roots can bridge into floor/alcove seams cleanly. |
| A3 | `Hub_MotherTree_SpawnHollow` | `3.2m × 2.8m` | `TreeHouse2.png` | Packed mossy soil mound nested directly under the main root arch where the player reawakens. Includes soft edge stones and root sockets for the **3 Form pedestals** (Strong / Mid / Fast) if toggled at spawn. |
| A4 | `Hub_MotherTree_BioSpring` | `1.8m × 1.3m` | `TreeHouse2.png` | Small shallow turquoise-emerald puddle (`#5CFFE6` translucent surface + soft glowing submerged pebbles) tucked at the side of the root hollow. Subtle water shimmer VFX hook. |
| A5 | `Hub_MotherTree_HangingVines` | `2.0m–4.5m L` | `TreeHouse.png` | 2 sparse, dry olive-green drooping vine ribbons attached to lower branches and upper mezzanine beams (lightweight start-of-game state). |

---

## 3. Category B: Atrium Architecture & Run Entrance *(Priority 1)*

> **Gameplay Role:** Frames the base inside the lowest floor of the ruined megastructure and provides the clear exit gate into **Floor 1: The Trashbin**.

| # | Asset ID | Est. Size | Reference Cue | Visual & Modular Notes |
| :-: | :--- | :--- | :--- | :--- |
| B1 | `Hub_Floor_CrackedConcrete_4x4` | `4m × 4m` | `TreeHouse.png` | Flat walkable hub floor tiles (`2–3` variants: intact, root-cracked with sparse moss seams, cable-littered). Origin centered at `Z = 0`. *(Can reuse/recolor `F1_Floor_ConcreteSlab_4x4` from Floor 1.)* |
| B2 | `Hub_Wall_AtriumBay_4m` | `4m W × 1.2m D × 8.5m H` | `TreeHouse.png` | 2-story derelict concrete & rusted I-beam wall module with dark recessed upper mezzanine walkway, broken industrial windows letting in cool slate-teal daylight, and peeling rust plates. |
| B3 | `Hub_Wall_MezzanineRailing_4m` | `4m W × 0.3m D × 1.1m H` | `TreeHouse.png` | Bent, rusted tubular steel safety rail & I-beam trim for upper balconies (visual depth framing). |
| B4 | `Hub_Wall_PipeBundle_5m` | `1.2m W × 0.8m D × 5.5m H` | `TreeHouse.png` | Clustered vertical industrial drain/coolant pipes with flanges and a rusted valve wheel bolted to atrium corners. |
| B5 | `Hub_Prop_ScaffoldingFrame` | `2.4m W × 1.2m D × 4.0m H` | `TreeHouse.png` | Rusted metal construction scaffolding with worn wooden plank platforms tucked near the right atrium corner (later supports village expansion!). |
| B6 | `Hub_Overhead_CableSwag_A/B` | `5.0m–8.0m Span` | `TreeHouse.png`, `TreeHouse2.png` | Thick sagging bundles of black rubber overhead cables crossing high above the atrium to frame the Mother Tree silhouette without blocking the camera. |
| B7 | `Hub_Entrance_SubterraneanTunnel` | `5.0m W × 3.2m D × 4.5m H` | `TreeHouse.png` | **Run Entrance ("SUBTERRÂNEO"):** Craggy dark rock cavern mouth carved into the East wall, wrapped in twisting Mother Tree roots, framing a glowing dim portal/depth void that transitions the player into Floor 1. |
| B8 | `Hub_Prop_TunnelSign_Wood` | `1.8m W × 0.1m D × 0.45m H` | `TreeHouse.png` | Weathered scrap-wood plank sign mounted over the tunnel/village alcove (blank painted texture slot ready for localized text like `"RATOS"` / `"SUBTERRÂNEO"` or icon decals). |

---

## 4. Category C: Rat Village — Start-of-Game Houses & Workstations *(Priority 1)*

> **Gameplay Role:** Gives the Rat Society a cozy, scrappy, lived-in starting camp on the left (`-X`) alcove under the atrium mezzanine, clearly set up to upgrade into sturdier timber/stone cottages later.

| # | Asset ID | Est. Size | Reference Cue | Visual & Modular Notes |
| :-: | :--- | :--- | :--- | :--- |
| C1 | `Hub_RatHouse_TarpTent_Small` | `2.6m × 2.2m × 2.1m H` | `TreeHouse.png` | **Basic Rat Dwelling:** A-frame lean-to shelter built from lashed scavenged wood poles, patched khaki/brown canvas tarp, folded entrance flaps, and rusted tin patch plates. |
| C2 | `Hub_RatHouse_TarpTent_Large` | `3.8m × 3.0m × 2.6m H` | `TreeHouse.png` | **Elder / Communal Shelter:** Wider patchwork tent with twin wood ridge-poles, side crate storage awning, rope guy-lines tied to floor rebar, and warm interior lamp socket. |
| C3 | `Hub_RatHouse_TinHut_Starter` | `2.8m × 2.6m × 2.4m H` | `TreeHouse.png` | **Scrap Shanty Hut:** Early-stage makeshift house framed from corrugated rusted sheet-metal panels, nailed wood slats, arched doorway, and a stovepipe chimney. Adds variety next to the canvas tents! |
| C4 | `Hub_Station_BlacksmithBench` | `2.2m × 1.1m × 1.0m H` | `ideia.md`, `TreeHouse.png` | **Weapon Upgrade Station:** Heavy scrap-wood workbench topped with a small rusted anvil, hammer, tongs, spare metal plates, and a tiny glowing ember brazier. |
| C5 | `Hub_Station_ShamanTable` | `1.8m × 1.2m × 0.95m H` | `ideia.md`, `TreeHouse.png` | **Shaman Rat Mask Station:** Weathered wooden table draped with a torn cloth runner, holding **2–3 small carved wooden Masks**, seed bowls, dried herb bundles, and a warm flickering candle/jar. |
| C6 | `Hub_Station_SeedTradeStall` | `2.4m × 1.4m × 2.1m H` | `ideia.md`, `TreeHouse.png` | **Scrap & Seed Trader Stall:** Scavenged pallet counter with a small tilted tarp awning, hanging glass seed jars, stacked scrap bins, and a miniature hanging scale. |
| C7 | `Hub_Prop_CampTableAndStools` | `1.4m × 0.9m × 0.8m H` | `TreeHouse.png` | Rough mismatched wooden table with 2–3 round stump/crate stools for ambient Rat NPCs to gather around. |
| C8 | `Hub_Prop_RatLantern_Hanging` | `0.3m Ø × 0.55m H` | `TreeHouse.png` | **Key Warmth Light:** Rusted wire-cage glass bulb lantern hanging from tent poles, beam hooks, or short crooked wood posts (`#FFB347` warm amber emission). Build **1 Post Variant** + **1 Hanging Variant**. |
| C9 | `Hub_Prop_WoodenCrate_Stack` | `1.2m × 1.0m × 1.1m H` | `TreeHouse.png` | Cluttered stacks of rough slatted wood crates, rolled canvas bedding, tin buckets, and burlap sacks of seeds/scrap tucked beside tents. |

---

## 5. Category D: Trash Piles & Discarded Tech Wreckage *(Priority 2)*

> **Visual Role:** Frames the outer perimeter and foreground corners (`TreeHouse2.png`) with unmistakable storytelling—this *is* the bottom of a robotic megastructure where broken machines get dumped.

| # | Asset ID | Est. Size | Reference Cue | Visual & Modular Notes |
| :-: | :--- | :--- | :--- | :--- |
| D1 | `Hub_Trash_Mound_Large_A/B` | `4.5m × 3.5m × 2.2m H` | `TreeHouse2.png` | Two broad silhouette-breaking perimeter mounds of crushed metal panels, tangled wires, bent girders, and computer casings. Used to wall off the back/side edges naturally. |
| D2 | `Hub_Trash_Mound_Low` | `2.8m × 1.8m × 0.8m H` | `TreeHouse2.png` | Low foreground/transition scrap pile separating the trash boundary from walkable hub concrete. |
| D3 | `Hub_Trash_DeadHumanoidBot` | `1.0m W × 1.4m L × 1.2m H` | `TreeHouse2.png` | Half-buried, slump-shouldered deactivated humanoid robot torso/head (`#8C5338` rusted plates & hollow dark eye sockets) leaning dramatically against a trash mound! |
| D4 | `Hub_Trash_RustedDomeDroid` | `0.9m Ø × 1.1m H` | `TreeHouse2.png` | Tilted, dented cylindrical utility droid shell (rusted copper/cream hull, cracked optic lens) tucked near the Mother Tree roots. |
| D5 | `Hub_Trash_CRTMonitor_Stack` | `1.1m × 0.9m × 1.0m H` | `TreeHouse2.png` | Cluster of 2–3 chunky vintage CRT computer monitors (one cracked screen, one dangling power cable) and boxy server towers. |
| D6 | `Hub_Trash_FloorCableSprawl_A/B` | `2.5m–4.0m L` | `TreeHouse2.png` | Low-profile (`≤ 0.08m` tall) tangled black rubber cable coils snaking from the trash piles toward the Mother Tree roots. |
| D7 | `Hub_Trash_RobotPartsScatter` | `0.4m–0.9m` | `TreeHouse2.png` | Small loose scatter kit: a cracked helmet shell, loose hydraulic arm, bent gear wheel, and rusted circuit box for filling empty gaps cleanly. |

---

## 6. Category E: First Struggling Plants & Future Garden Plots *(Priority 2)*

> **Narrative Role:** Shows the Rats *trying* to nurture life back from the rubble—just a handful of delicate, small plants around the roots and camp, plus **empty tilled dirt plots** ready to bloom when the player frees Floor 1–3 Plants later!

| # | Asset ID | Est. Size | Reference Cue | Visual & Modular Notes |
| :-: | :--- | :--- | :--- | :--- |
| E1 | `Hub_Plant_GlowSprout_Cluster` | `0.5m × 0.5m × 0.45m H` | `TreeHouse2.png` | Small cluster of 3–4 delicate curled seedlings with tiny pale emerald-cyan leaves (`#5CFFE6` / `#62E882` soft tip glow). Placed sparingly right inside the Mother Tree root hollow. |
| E2 | `Hub_Plant_TinyGlowFlowers` | `0.6m × 0.5m × 0.55m H` | `TreeHouse2.png` | Fragile miniature bioluminescent blossoms in **3 color swaps** using one shared mesh: Soft Cyan (`#5CFFE6`), Warm Coral-Orange (`#FF8F5E`), and Pale Violet (`#9B7DFF`). |
| E3 | `Hub_Plant_CaveMushroom_Cluster` | `0.6m × 0.4m × 0.45m H` | `TreeHouse.png` | Small cluster of glowing amber-ochre shelf/cap mushrooms (`#FFB84D`) growing along damp roots inside the tunnel mouth and shaded corners. |
| E4 | `Hub_Plant_PottedSapling_Scrap` | `0.55m Ø × 0.75m H` | `ideia.md`, `TreeHouse.png` | **Signature Rat Storytelling Prop:** A tiny fragile green sapling planted by the Rats inside a **repurposed rusted tin bucket / cracked CRT casing / broken oil can**. Placed near the Rat tents! |
| E5 | `Hub_Plant_MossPatch_A/B` | `1.2m–2.2m` | `TreeHouse.png`, `TreeHouse2.png` | Flat low-relief organic moss decal/mesh mats (`≤ 0.04m` high) hugging root bases, concrete cracks, and the edge of the bio-spring. |
| E6 | `Hub_GardenPlot_Empty_2x2` | `2.0m × 2.0m × 0.25m H` | Progression Hook | **Future Expansion Slot:** Low rectangular planter bed framed with scavenged scrap-wood planks & stones, filled with dark bare dirt (`#2E2219`) and a tiny watering can/stick marker. Ready to swap with released Floor 1–3 Plants later! |

---

## 7. Quick Start-of-Game Build Checklist & Recommended Order

| Phase | Assets | Count | Goal |
| :--- | :--- | :---: | :--- |
| **Phase 1 — Blockout & Landmark** | `A1–A3`, `B1–B2`, `B7` | 6 | Establish atrium scale, Mother Tree respawn hollow, and Subterranean tunnel entrance |
| **Phase 2 — Rat Village Core** | `C1–C8` | 8 | Build the warm "RATOS" camp with tents, Blacksmith, Shaman, Seed Stall & amber lanterns |
| **Phase 3 — Trash Framing** | `D1–D6` | 6 | Wrap the outer perimeter in dead robots, CRTs, cables & scrap mounds |
| **Phase 4 — First Life & Details** | `A4–A5`, `B3–B6`, `B8`, `C9`, `D7`, `E1–E6` | 15 | Add the bio-spring, first fragile plants, potted saplings, pipes, scaffolding & empty garden plots |
| **Total Start-of-Game Kit** | **5 Categories (A–E)** | **35 Assets** | Complete atmospheric base hub ready for progressive growth |

### Reuse Notes (Save Modeling Time)
- **Concrete slabs & wall pipes:** Reuse/recolor `F1_Floor_ConcreteSlab_4x4` and `F1_Wall_PipeRack_4m` from [Floor1_Trashbin_AssetBible.md](Floor1_Trashbin_AssetBible.md) shifted cooler toward `#2E3538`.
- **Breakable crates/scrap scatter:** Reuse `F1_Break_ScrapCrate_1m` and `F1_Break_ScrapPile_2m` as static set dressing inside the trash mounds and camp stacks.
- **Rat NPCs:** ✅ Built, see [RatAlliesGuide.md](RatAlliesGuide.md) (cloaked villager, elder with cane, blacksmith rat, shaman rat, trader rat).
