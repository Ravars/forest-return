# 3D Asset Quality Review Checklist (Model & Texture Audit)

> **Purpose:** Track which 3D models and textures are production-ready vs. which need a texture pass, mesh cleanup, or full rework.
> **Review Order:** **1. Playable Characters** → **2. Floor 1 Enemies & Boss** → **3. Floor 1 Rooms & Props** → **4. Hub, Rats & Floors 2–4 (Backlog)**.

### Status Legend
- `⬜` Pending review
- `✅` Approved (ship as-is)
- `🔧` Texture / Material rework needed
- `♻️` Model / Silhouette / Rig rework needed
- `❌` Full redo

> **Tip for inspecting live in Godot:** Open the game, press **`F1`** (or `` ` ``) to open the Dev Console, and use:
> - `goto arena.enemy` or `goto f1` / `goto hub` to inspect assets in-engine
> - `pause on` + `freecam on` (drag to orbit, **WASD/QE** to fly, **Wheel** for speed)
> - `render lighting` (clay view without materials), `render wireframe`, `render unshaded`, `render normal`

---

## Priority 1 — Playable Characters *(Start Here)*

| Asset | Godot `.glb` (`forest-return/...`) | Blender `.blend` Source | Model | Texture | Status | Artist Notes |
|:--|:--|:--|:--:|:--:|:--:|:--|
| **P0 — The Sprout** | `assets/player/sprout/P0_TheSprout.glb` | `ArtSource/01_Playable_Characters/P0_TheSprout_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **P1 — The Tank (with Maul)** | `assets/player/tank/Player_Tank_WithMaul.glb` | `ArtSource/01_Playable_Characters/Player_Tank_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **P2 — The Briar Rose** | `assets/player/rose/P2_TheBriarRose.glb` | `ArtSource/01_Playable_Characters/P2_TheBriarRose_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **P3 — The Bamboo Stalker** | `assets/player/stalker/P3_TheBambooStalker.glb` | `ArtSource/01_Playable_Characters/P3_TheBambooStalker_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| *VFX:* Tank Root Spikes | `assets/vfx/tank/root_spikes.glb` | — | ⬜ | ⬜ | ⬜ | |
| *VFX:* Stalker Bamboo Stalks | `assets/vfx/stalker/bamboo_stalks.glb` | — | ⬜ | ⬜ | ⬜ | |

---

## Priority 2 — Floor 1: Enemies, Boss & Intro NPC

### Core Floor 1 Enemies & Boss
| Asset | Godot `.glb` (`forest-return/...`) | Blender `.blend` Source | Model | Texture | Status | Artist Notes |
|:--|:--|:--|:--:|:--:|:--:|:--|
| **01 — The Compactor** | `assets/enemies/compactor/01_TheCompactor.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/01_TheCompactor.blend` | ⬜ | ⬜ | ⬜ | |
| **02 — The Weed-Wacker** | `assets/enemies/weed_wacker/02_TheWeedWacker.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/02_TheWeedWacker_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **03 — The Mulch-Spitter** | `assets/enemies/mulch_spitter/03_TheMulchSpitter.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/03_TheMulchSpitter.blend` | ⬜ | ⬜ | ⬜ | |
| **04 — The Scrap-Isopod** | `assets/enemies/scrap_isopod/04_TheScrapIsopod.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/04_TheScrapIsopod.blend` | ⬜ | ⬜ | ⬜ | |
| **05 — The Care-Pod** | `assets/enemies/care_pod/05_TheCarePod.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/05_TheCarePod.blend` | ⬜ | ⬜ | ⬜ | |
| **B1 — The Harvester (Boss)** | `assets/enemies/harvester/B1_TheHarvester.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/B1_TheHarvester_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **Intro NPC — Cleanup Robot** | `assets/npc/cleanup_robot/NPC_04CLN_CleanupRobot.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/NPC_04CLN_CleanupRobot_Claude.blend` | ⬜ | ⬜ | ⬜ | |

### Extended Floor 1 Roster
| Asset | Godot `.glb` (`forest-return/...`) | Blender `.blend` Source | Model | Texture | Status | Artist Notes |
|:--|:--|:--|:--:|:--:|:--:|:--|
| **N1 — The Sprinkler-Spire** | `assets/enemies/sprinkler_spire/N1_TheSprinklerSpire.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/N1_TheSprinklerSpire_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **N2 — The Pollen-Gyro** | `assets/enemies/pollen_gyro/N2_ThePollenGyro.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/N2_ThePollenGyro.blend` | ⬜ | ⬜ | ⬜ | |
| **N3 — The Magnet-Wench** | `assets/enemies/magnet_wench/N3_TheMagnetWench.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/N3_TheMagnetWench_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **N6 — The Crate-Dropper** | `assets/enemies/crate_dropper/N6_TheCrateDropper.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/N6_TheCrateDropper.blend` | ⬜ | ⬜ | ⬜ | |
| **N8 — The Thumper-Pylon** | `assets/enemies/thumper_pylon/N8_TheThumperPylon.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/N8_TheThumperPylon_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **N13 — The Scrap-Magpie** | `assets/enemies/scrap_magpie/N13_TheScrapMagpie.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/N13_TheScrapMagpie_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **N15 — The Junk-Hermit** | `assets/enemies/junk_hermit/N15_TheJunkHermit.glb` | `ArtSource/02_Enemies_And_Bosses/Floor1_Trashbin/N15_TheJunkHermit_Claude.blend` | ⬜ | ⬜ | ⬜ | |

---

## Priority 3 — Floor 1: Rooms, Boss Arena & Props

### Floor 1 Room Shells & Boss Arena
| Asset | Godot `.glb` (`forest-return/...`) | Blender `.blend` Source | Model | Texture | Status | Artist Notes |
|:--|:--|:--|:--:|:--:|:--:|:--|
| **Room 01 — Square** | `assets/environment/floor1/kit/F1_room_01_square.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_room_01_square.blend` | ⬜ | ⬜ | ⬜ | |
| **Room 02 — Wide Rect** | `assets/environment/floor1/kit/F1_room_02_wide_rect.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_room_02_wide_rect.blend` | ⬜ | ⬜ | ⬜ | |
| **Room 03 — L-Shape** | `assets/environment/floor1/kit/F1_room_03_l_shape.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_room_03_l_shape.blend` | ⬜ | ⬜ | ⬜ | |
| **Room 04 — Cross** | `assets/environment/floor1/kit/F1_room_04_cross.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_room_04_cross.blend` | ⬜ | ⬜ | ⬜ | |
| **Room 05 — T-Shape** | `assets/environment/floor1/kit/F1_room_05_t_shape.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_room_05_t_shape.blend` | ⬜ | ⬜ | ⬜ | |
| **Room 06 — Crusher Hall** | `assets/environment/floor1/kit/F1_room_06_crusher_hall.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_room_06_crusher_hall.blend` | ⬜ | ⬜ | ⬜ | |
| **Room 07 — Trashbin Expanse** | `assets/environment/floor1/kit/F1_room_07_trashbin_expanse.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_room_07_trashbin_expanse.blend` | ⬜ | ⬜ | ⬜ | |
| **Boss Arena — Harvester** | `assets/environment/floor1/boss_arena/F1_BossArena.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_BossArena_Claude.blend` | ⬜ | ⬜ | ⬜ | |
| **Intro Corridor** | `assets/environment/floor1/kit/F1_intro_corridor.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_intro_corridor.blend` | ⬜ | ⬜ | ⬜ | |
| **Intro Ambush** | `assets/environment/floor1/kit/F1_intro_ambush.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_intro_ambush.blend` | ⬜ | ⬜ | ⬜ | |
| **Hideout 01 Shell (Cozy Camp)** | `assets/environment/floor1/kit/F1_hideout_01_shell.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_hideout_01_shell.blend` | ⬜ | ⬜ | ⬜ | |
| **Hideout 02 Shell (Supply Alley)** | `assets/environment/floor1/kit/F1_hideout_02_shell.glb` | `ArtSource/04_Environments/Floor1_Rooms/F1_hideout_02_shell.blend` | ⬜ | ⬜ | ⬜ | |

### Floor 1 Interactive & Animated Props (`F1P_*` — 10 Assets)
| Asset | Godot `.glb` (`forest-return/assets/environment/floor1/kit/...`) | Model | Texture | Status | Artist Notes |
|:--|:--|:--:|:--:|:--:|:--|
| Compactor Gate | `F1P_CompactorGate.glb` | ⬜ | ⬜ | ⬜ | |
| Chute Flap | `F1P_ChuteFlap.glb` | ⬜ | ⬜ | ⬜ | |
| Conveyor Bale | `F1P_ConveyorBale.glb` | ⬜ | ⬜ | ⬜ | |
| Crane Claw | `F1P_CraneClaw.glb` | ⬜ | ⬜ | ⬜ | |
| Crusher Rollers | `F1P_CrusherRollers.glb` | ⬜ | ⬜ | ⬜ | |
| Exhaust Fan | `F1P_Fan.glb` | ⬜ | ⬜ | ⬜ | |
| Oil Barrel | `F1P_OilBarrel.glb` | ⬜ | ⬜ | ⬜ | |
| Scrap Crate | `F1P_ScrapCrate.glb` | ⬜ | ⬜ | ⬜ | |
| Scrap Pile | `F1P_ScrapPile.glb` | ⬜ | ⬜ | ⬜ | |
| Terrarium | `F1P_Terrarium.glb` | ⬜ | ⬜ | ⬜ | |

### Floor 1 Rat Hideout Props (`F1H_*` — 18 Assets)
| Asset | Godot `.glb` (`forest-return/assets/environment/floor1/kit/...`) | Model | Texture | Status | Artist Notes |
|:--|:--|:--:|:--:|:--:|:--|
| Hideout Gate (4m) | `F1H_Door_HideoutGate_4m.glb` | ⬜ | ⬜ | ⬜ | |
| Hideout Trader Cart | `F1H_Station_HideoutTraderCart.glb` | ⬜ | ⬜ | ⬜ | |
| Barrel Stove (Warm) | `F1H_Prop_BarrelStove_Warm.glb` | ⬜ | ⬜ | ⬜ | |
| Healing Tea Kettle | `F1H_Prop_HealingTeaKettle.glb` | ⬜ | ⬜ | ⬜ | |
| Rat Bunk Bed | `F1H_Prop_RatBunkBed.glb` | ⬜ | ⬜ | ⬜ | |
| Patchwork Rug (3×2) | `F1H_Prop_PatchworkRug_3x2.glb` | ⬜ | ⬜ | ⬜ | |
| Crate Herb Bed | `F1H_Plant_CrateHerbBed.glb` | ⬜ | ⬜ | ⬜ | |
| Jar Terrarium Shelf | `F1H_Plant_JarTerrarium_Shelf.glb` | ⬜ | ⬜ | ⬜ | |
| Drying Herb Bundle | `F1H_Plant_DryingHerbBundle.glb` | ⬜ | ⬜ | ⬜ | |
| String Bulbs (4m) | `F1H_Light_StringBulbs_4m.glb` | ⬜ | ⬜ | ⬜ | |
| Bottle Candles Cluster | `F1H_Prop_BottleCandles_Cluster.glb` | ⬜ | ⬜ | ⬜ | |
| Hamper Hammock | `F1H_Prop_HamperHammock.glb` | ⬜ | ⬜ | ⬜ | |
| Hanging Clan Banner | `F1H_Prop_HangingBanner_Clan.glb` | ⬜ | ⬜ | ⬜ | |
| Salvage Map Board | `F1H_Prop_SalvageMapBoard.glb` | ⬜ | ⬜ | ⬜ | |
| Travel Pack Stack | `F1H_Prop_TravelPack_Stack.glb` | ⬜ | ⬜ | ⬜ | |
| Scrap Barricade (3m) | `F1H_Cover_ScrapBarricade_3m.glb` | ⬜ | ⬜ | ⬜ | |
| Rat Crawl Grate (2m) | `F1H_Wall_RatCrawlGrate_2m.glb` | ⬜ | ⬜ | ⬜ | |
| Tarp Curtain (4m) | `F1H_Wall_TarpCurtain_4m.glb` | ⬜ | ⬜ | ⬜ | |

### Floor 1 Intro & Seed Film Props (`F1I_*` — 7 Assets)
| Asset | Godot `.glb` (`forest-return/assets/environment/floor1/kit/...`) | Model | Texture | Status | Artist Notes |
|:--|:--|:--:|:--:|:--:|:--|
| Captive Pod | `F1I_CaptivePod.glb` | ⬜ | ⬜ | ⬜ | |
| Compost Heap | `F1I_CompostHeap.glb` | ⬜ | ⬜ | ⬜ | |
| Pipe (Roots) | `F1I_PipeRoots.glb` | ⬜ | ⬜ | ⬜ | |
| Pipe (Rust) | `F1I_PipeRust.glb` | ⬜ | ⬜ | ⬜ | |
| Tank Seed | `F1I_TankSeed.glb` | ⬜ | ⬜ | ⬜ | |
| Bamboo Seed | `F1I_BambooSeed.glb` | ⬜ | ⬜ | ⬜ | |
| Rose Seed | `F1I_RoseSeed.glb` | ⬜ | ⬜ | ⬜ | |

### Floor 1 Standalone Modular Pieces (`assets/environment/floor1/F1_*`)
- **Floors (7):** `F1_Floor_ConcreteSlab_Clean`, `Cracked`, `Moss`, `HazardTrim_4x1`, `MetalGrate_4x4`, `ScrapPath_4x4`, `SludgeDrain_4x4`, `F1_Hazard_HeatedGrate_4x4`
- **Walls & Cover (7):** `F1_Wall_BrutalistBay_4m`, `CornerPillar_2x2`, `LowCurb_4m`, `PipeRack_4m`, `TrashChute_4m`, `F1_Cover_ReinforcedPillar_2x2`, `F1_Door_CompactorGate_4m`
- **Dressing & Boss Props (12):** `F1_Dress_DeadVineMat`, `HangingCables_8m/12m`, `Rubble_Medium/Large`, `ScrapRobotWreck`, `Sprout_Medium/Tall`, `F1_Light_CagedWorklamp`, `F1_Boss_CraneRail_Overhead`, `ElevatorLift_6x6`, `FurnaceBackdrop_8m`, `PlantPedestal_2m`

---

## Priority 4 — Backlog (Hub, Rat Allies & Floors 2–4)

### Rat Allies & Base Hub
- **Rat Allies Kit:** `assets/allies/rats/RatKit.glb` (shared body, clothes, hats, equipment for all 15 rat presets)
- **Hub Architecture & Mother Tree:** `assets/environment/hub/Hub_Hall.glb`, `Hub_MotherTree.glb`, `Hub_Tunnel.glb`
- **Hub Village & Garden Props (19):** `Hub_Bed`, `Hub_Sapling`, `Hub_Tree_Blossom/Maple/Willow`, `Hub_Tuft`, `Hub_Smithy`, `Hub_ShamanTable`, `Hub_TentLarge/Small`, `Hub_TinHut`, `Hub_LanternPost`, `Hub_Sign`, `Hub_Heap_Giant/L1-L3/M1-M3`, `Hub_Scatter_1/2`
- **Seed Experiments (3):** `assets/environment/seed_experiments/SX_GraftRig.glb`, `SX_SproutGarden.glb`, `SX_TestPot.glb`

### Floor 2 — Hydroponics
- **Enemies & Boss (12):** `06_ThePruner`, `07_TheSapSiphon`, `08_TheBarkGolem`, `09_TheVialHauler`, `10_ThePitcherMortar`, `11_TheBroodHopper`, `12_TheGlasswingSkimmer`, `N10_TheThornRifleman`, `N11_TheAegisCanister`, `N17_TheValveMonk`, `N19_TheMirrorLily`, `B2_TheConduitCentipede`
- **Rooms & Props:** `F2_room_01..06`, `F2_BossArena`, `F2P_*` (11 props), `F2_*` modular kit

### Floor 3 — Sovereign Conservatory
- **Enemies & Boss (5):** `13_TheLotusTender`, `14_TheBioVatSentinel`, `15_ThePrismScarab`, `B3_TheSovereignGlasshouse`, `B3T_SovereignTendril`
- **Rooms & Props:** `F3_room_01..06`, `F3_room_boss_rotunda`, `F3P_*` (12 props)

### Floor 4 — False Desert
- **Enemies & Boss (5):** `19_TheChollaBurr`, `20_TheTumbleDrone`, `21_TheSaguaroBruiser`, `22_TheNightCereus`, `B4_TheOasisEngine`
- **Rooms & Props:** `F4_room_01..06`, `F4_room_boss_pumphead`, `F4P_*` (15 props)
