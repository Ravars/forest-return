# Forest Return — Floor 1 Rat Hideout Asset Plan

> **Built:** how the finished rooms play is in [RatRoomsGuide.md](RatRoomsGuide.md).

> **Purpose:** A hidden safe/rest/trade room tucked inside **Floor 1: The Trashbin**, spawned occasionally between combat rooms via **player door choice** (e.g., choosing a lantern-marked *Rat Door* instead of a combat gate).  
> **Related Docs:** [ideia.md](ideia.md) · [Floor1_Trashbin_AssetBible.md](Floor1_Trashbin_AssetBible.md) · [BaseLevel_RatVillage_AssetList.md](BaseLevel_RatVillage_AssetList.md)  
> **Design Goal:** Immediately communicate **safety, warmth, secrecy, and scrappy Rat ingenuity** in stark contrast to the cold, hostile Trashbin arenas—while keeping modeling scope lean by reusing existing Floor 1 and Base Hub assets.

---

## 1. Visual Identity & Door Telegraph

### 1.1 Aesthetic Pillar: "Hidden Camp Inside a Maintenance Vault"
Unlike the open Mother Tree Hub (epic vertical atrium) or Floor 1 combat rooms (harsh dark iron + crimson lock lamps), the Rat Hideout feels like a **snug, barricaded side-pocket**:
- Heavy concrete walls patched with **wooden pallets, quilted tarps, and strung amber bulbs** to hide light from patrolling robots.
- Warm, low-contrast lighting pools (`#FFB347` lantern amber + `#FF7A33` brazier ember) against cool grimy shadows (`#24211C` / `#35332A`).
- A **secret crawl-grate / false bulkhead door** showing how Rats slip between floors unseen.

### 1.2 Combat Door vs. Rat Hideout Door Signifier
Before entering, the player picks between doors at the end of a cleared room:
- **Combat Door:** `F1_Door_CompactorGate_4m` with **crimson/mint status lamp** and hazard ochre trim.
- **Rat Hideout Door (New Asset `RH_A1`):** Same `4m` bulkhead footprint, draped with a **hanging patched tarp banner**, a **warm glowing amber lantern**, and a **subtle painted Rat/Cheese-or-Seed emblem** so players can spot the safe room from across the arena in half a second!

---

## 2. Recommended Room Layout (`16m × 12m` Compact Safe Pocket)

```mermaid
flowchart LR
    Entry["Entry Door (South / -Y)"] --> Plaza["Warm Carpet & Barrel Fire (Center)"]
    Plaza --> Rest["Rest Alcove (West / -X): Bunks, Hammock & Stove"]
    Plaza --> Trade["Trader Corner (East / +X): Counter, Scales & Stash"]
    Plaza --> Plants["Secret Planter Shelf (North-West): Sprouts & Lamps"]
    Plaza --> Exit["Next Floor/Room Exit Door (North / +Y)"]
    Rest -.-> Grate["Sealed Rat Crawl-Grate (Flavor / Lore)"]
```

- **Footprint:** `4 × 3` macro grid (`16m × 12m`), comfortably walkable with **zero combat cover clutter**.
- **Clear Sightline:** From `EntryPoint`, the player immediately sees the **flickering barrel fire**, the **Rat Trader**, the **rest nook**, and the **exit gate**.

---

## 3. Master Palette (Pure glTF-Native Principled PBR)

| Material Role | Primary Hex | Secondary / Shadow Hex | Emissive / Accent Hex | Usage Rule |
| :--- | :--- | :--- | :--- | :--- |
| **Patched Canvas & Blankets** | `#8A6A49` (Warm Khaki) | `#4F3B2B` (Stained Olive) | `#B5523B` (Patchwork Rust) | Wall drapes, bunks, awning, floor rug |
| **Salvaged Crate Wood** | `#5C4028` (Weathered Wood) | `#332216` (Soot Timber) | — | Pallets, shelves, crates, barricades |
| **Rusted Trashbin Metal** | `#4A352C` (Dark Rust) | `#261D1A` (Soot Iron) | `#8F6A2E` (Muted Brass) | Barricades, barrel stove, crawl-grate |
| **Warm Safe-Zone Glow** | `#FFB347` (Lantern Amber) | `#FF7A33` (Stove Ember) | `#FFF0C2` (Bulb Core) | String lights, fire barrel, door signifier |
| **Hidden Flora Accent** | `#5C8F3D` (Fresh Sprout) | `#365428` (Damp Leaf) | `#62E882` (Soft Tip Glow) | Small hidden jar-plants & herbs |

---

## 4. New Hideout-Specific Assets (**18 Assets**, 5 Categories)

> **Output Directory (when modeled):** `Models/Environment/Floor1_RatHideout/`  
> **Conventions:** `1 unit = 1m`, grounded at `Z = 0`, front `-Y`, up `+Z`, pure glTF-native Principled PBR (no procedural `Noise`/`ColorRamp`/`Bump` nodes), prefix `RH_`.

### Category A: Threshold, Secret Framing & Barricades *(4 Assets)*

| # | Asset ID | Est. Size | Visual & Gameplay Role |
| :-: | :--- | :---: | :--- |
| A1 | `RH_Door_HideoutGate_4m` | `4m W × 1.3m D × 4.5m H` | **Door-Choice Signifier:** Rusted bulkhead frame partially propped open with wood wedges, draped in a patched khaki tarp, marked with a **hanging amber lantern** and a **painted wooden Rat-clan emblem plaque**. Separate `Door_Slide_Pivot`. |
| A2 | `RH_Wall_TarpCurtain_4m` | `4m W × 0.3m D × 4.2m H` | Quilted patchwork blankets & canvas tarps bolted across cold concrete walls to muffle noise and insulate the hideout. Build **1 variant** with an angled corner drape. |
| A3 | `RH_Wall_RatCrawlGrate_2m` | `2m W × 0.8m D × 2.0m H` | Bent-open ventilation grate at floor level framed by chalk arrows & hanging beads—tells the story of how Rats travel unseen between building floors. |
| A4 | `RH_Cover_ScrapBarricade_3m` | `3.0m W × 0.9m D × 1.6m H` | Welded pallet, bent sheet metal, and chained crates reinforcing the hideout threshold against stray Trashbin bots. |

### Category B: Living & Rest Area *(4 Assets)*

| # | Asset ID | Est. Size | Visual & Gameplay Role |
| :-: | :--- | :---: | :--- |
| B1 | `RH_Prop_BarrelStove_Warm` | `0.85m Ø × 1.3m H` | **Centerpiece Focal Point:** Cut-open rusted oil drum fitted with a crooked stovepipe chimney, wire grate, and glowing `#FF7A33` wood embers. Casts the room's signature warm hearth light! |
| B2 | `RH_Prop_RatBunkBed` | `1.9m × 1.1m × 1.8m H` | Double-deck makeshift sleeping bunk built from pallet slats, bent rebar posts, mismatched cloth pillows, and rolled patchwork blankets. |
| B3 | `RH_Prop_HamperHammock` | `2.4m × 1.0m × 1.4m H` | Sagging burlap hammock strung between two rusted pipe posts/wall hooks with a tiny pillow tucked inside—adds cozy silhouette variety. |
| B4 | `RH_Prop_PatchworkRug_3x2` | `3.2m × 2.2m × 0.03m` | Low-profile flat stitched cloth rug (muted rust, ochre, olive stripes) laid beneath the barrel stove and seating to instantly anchor the "safe zone" floor. |

### Category C: Trading, Restock & Travel Props *(4 Assets)*

| # | Asset ID | Est. Size | Visual & Gameplay Role |
| :-: | :--- | :---: | :--- |
| C1 | `RH_Station_HideoutTraderCart` | `2.5m × 1.3m × 2.2m H` | **Main Shop Interactable:** Wheeled makeshift hand-cart converted into a traveling Rat shop—folded canvas awning, brass balance scale, hanging scrap charms, seed pouches, and glass jars. |
| C2 | `RH_Prop_HealingTeaKettle` | `1.1m × 0.8m × 0.95m H` | **Optional Rest/Heal Prop:** Small tripod/stove rack holding a dented tin kettle & stacked tin mugs (`#62E882` faint herbal steam hook) where the player can recover HP between rooms. |
| C3 | `RH_Prop_SalvageMapBoard` | `1.8m × 0.25m × 1.5m H` | Tilted plywood bulletin board pinned with scribbled floor sketches, red yarn strings, tiny keys, and hanging tags—visual storytelling for Rat scouting routes across Floors 1–3! |
| C4 | `RH_Prop_TravelPack_Stack` | `1.3m × 1.1m × 0.9m H` | Clutter cluster of bulging stitched canvas backpacks, coiled climbing rope, canteens, and a rolled sleeping mat parked near the crawl-grate. |

### Category D: Lighting & Atmosphere *(3 Assets)*

| # | Asset ID | Est. Size | Visual & Gameplay Role |
| :-: | :--- | :---: | :--- |
| D1 | `RH_Light_StringBulbs_4m` | `4.0m Span` | Sagging insulated wire strung with **5 mismatched warm amber glass bulbs (`#FFB347`)** in wire cages. Overhead framing at `Z = 3.2m–4.0m` with zero collision. |
| D2 | `RH_Prop_BottleCandles_Cluster` | `0.5m × 0.4m × 0.45m H` | Small group of 3 melted wax candles jammed into cracked glass lab bottles—placed on crates, shelves, and the map board. |
| D3 | `RH_Prop_HangingBanner_Clan` | `0.9m W × 0.08m D × 1.8m H` | Frayed vertical cloth pennant painted with a simple stylized **Rat-eye / Seed emblem** flanking the hideout doorway and trader cart. |

### Category E: Secret Hidden Flora *(3 Assets)*

| # | Asset ID | Est. Size | Visual & Gameplay Role |
| :-: | :--- | :---: | :--- |
| E1 | `RH_Plant_CrateHerbBed` | `1.8m × 0.9m × 0.85m H` | Repurposed shallow wooden shipping crate lined with damp cloth and soil, holding tidy rows of **small bright green herbs & glowing sprouts** under a dim warm bulb. |
| E2 | `RH_Plant_JarTerrarium_Shelf` | `1.6m × 0.55m × 1.6m H` | Salvaged metal shelf packed with **repurposed clear bottles & broken robot domes** nursing tiny glowing shoots and moss clippings. |
| E3 | `RH_Plant_DryingHerbBundle` | `0.6m × 0.3m × 0.75m H` | Tied bunches of dried olive-green herbs & seed pods hung upside-down from overhead beams and tent poles. |

---

## 5. Existing Assets to Reuse (Save Modeling Time!)

Reuse these already-exported/modeled assets so we only model the **18 genuinely new props**:

| Source Kit | Exact Asset to Reuse | Role in Rat Hideout |
| :--- | :--- | :--- |
| `Models/Environment/Floor1/` | `F1_Floor_ConcreteSlab_Clean.glb` & `_Cracked.glb` | Base `4 × 3` room floor shell |
| `Models/Environment/Floor1/` | `F1_Wall_BrutalistBay_4m.glb` & `F1_Wall_CornerPillar_2x2.glb` | North & West structural concrete shell behind tarp curtains |
| `Models/Environment/Floor1/` | `F1_Wall_LowCurb_4m.glb` | South/East camera-side cutaway wall |
| `Models/Environment/Floor1/` | `F1_Wall_PipeRack_4m.glb` | Background pipes feeding the Rat crawl-grate area |
| `Models/Environment/BaseHub/` | `Hub_Prop_CampTableAndStools` *(in `Hub_CatC_RatVillage.glb`)* | Seating beside the barrel stove |
| `Models/Environment/BaseHub/` | `Hub_Prop_WoodenCrate_Stack` *(in `Hub_CatC_RatVillage.glb`)* | Storage piles tucked in corners |
| `Models/Environment/BaseHub/` | `Hub_Prop_RatLantern_Post` *(in `Hub_CatC_RatVillage.glb`)* | Warm walkway beacon inside entry door |
| `Models/Environment/BaseHub/` | `Hub_Plant_PottedSapling_Scrap` *(in `Hub_CatE_FirstPlantsAndPlots.glb`)* | Extra potted sapling beside trader cart |
| `Models/Environment/BaseHub/` | `Hub_Trash_RustedDomeDroid` *(in `Hub_CatD_TrashAndWreckage.glb`)* | Hollowed-out scrap shell repurposed as storage decor |

---

## 6. Recommended Build Order & Godot Integration

| Phase | Assets | Count | Goal |
| :--- | :--- | :---: | :--- |
| **Phase 1 — Room Identity** | `A1–A2`, `B1`, `B4`, `D1` | 5 | Instantly make the room read as a warm, hidden Rat Hideout |
| **Phase 2 — Living & Trading** | `B2–B3`, `C1–C2` | 4 | Add bunks, hammock, traveling trader cart, and healing kettle |
| **Phase 3 — Lore & Flora** | `A3–A4`, `C3–C4`, `D2–D3`, `E1–E3` | 9 | Add crawl-grate, map board, travel packs, candles, banners & secret plants |
| **Total New Assets** | **5 Categories (A–E)** | **18 Assets** | Complete cozy hideout layered over reused Floor 1 + BaseHub shells |

### Godot Room Integration Notes
- **Special Room Scene:** `forest-return/scenes/rooms/floor1/room_special_rat_hideout.tscn` using the **same contract** as Floor 1 combat rooms (`Floors`, `Walls`, `Collision`, `InteriorSlots/EntryPoint`), **without** `EnemySpawns` (safe zone).
- **Door Choice Hook:** Add a `room_type` flag (`COMBAT` vs. `RAT_HIDEOUT`) on `room_exit_door.gd` / `floor1_room_pool.tres` so cleared rooms can occasionally spawn a choice between a crimson-lit combat gate and the amber-lit `RH_Door_HideoutGate_4m`.
- **Interactables:** Place `Area3D` markers at `RH_Station_HideoutTraderCart` (opens Rat Trade screen) and `RH_Prop_HealingTeaKettle` (optional heal/rest prompt).
