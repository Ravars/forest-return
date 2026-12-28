# Forest Return — Implemented Characters List

> **Source of Truth:** [EnemyAnimationList.md](EnemyAnimationList.md) & [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md)  
> **Godot Project:** `forest-return/` (Godot 4.7.2)

---

## Summary Progress

| Category | Modeled & Animated (`.blend`) | Implemented in Godot (`.tscn` + AI + Tests) | Remaining |
| :--- | :-: | :-: | :-: |
| **Player Characters** | 4 | **4** (`PlayerSprout` — Intro Body, `PlayerTank` — Strong Form, `PlayerStalker` — Balanced Form, `PlayerRose` — Fast Form) | 0 |
| **Floor 1 Enemies + Boss** | 6 (`01`–`05`, `B1`) | **6 / 6** (100%) | 0 |
| **Floor 2 Enemies + Boss** | 8 (`06`–`12`, `B2`) | **8 / 8** (100%) | 0 |
| **Floor 3 Enemies** | 4 (`13`–`15`, `B3`) | **4 / 4** | 0 (`16`, `17`, `18` not modeled) |
| **Floor 4 Enemies + Boss** | 5 (`19`–`22`, `B4`) | **5 / 5** | 0 (`23`, `24` not modeled) |
| **New Proposals (`N1`–`N12`)** | 12 | **7** (`N1`, `N2`, `N3`, `N6`, `N8`, `N10`, `N11`) | 5 |
| **Newer Proposals (`N13`–`N22`), see EnemyImprovementsAndNewEnemies.md** | 10 | `N13`, `N15`, `N17`, `N19` ✅; others as marked there | — |
| **Total Roster** | **43** | **38** | **5** |

---

## Player Character

| ID | Character | Role / Form | Status | Animations | Godot Scene | Balancing Resources | Verification Test |
| :-: | :--- | :--- | :-: | :-: | :--- | :--- | :--- |
| **P0** | **The Sprout** *(Intro Body)* | Playable — Intro / Rescue | ✅ Implemented | Complete | `forest-return/scenes/player/sprout/player_sprout.tscn` | `resources/player/sprout/` | `tests/test_intro.gd` |
| **P1** | **The Tank** *(Rootbound Maul)* | Playable — Strong Form | ✅ Implemented | Complete | `forest-return/scenes/player/tank/player_tank.tscn` | `resources/player/tank/` | `tests/test_player_tank.gd` |
| **P2** | **The Briar Rose** *(Rapier)* | Playable — Fast Form | ✅ Implemented | 21/21 | `forest-return/scenes/player/rose/player_rose.tscn` | `resources/player/rose/` | `tests/test_player_rose.gd` |
| **P3** | **The Bamboo Stalker** *(Spear)* | Playable — Balanced Form | ✅ Implemented | 20/20 | `forest-return/scenes/player/stalker/player_stalker.tscn` | `resources/player/stalker/` | `tests/test_player_stalker.gd` |

---

## Floor 1: The Trashbin *(6 / 6 Implemented)*

| # | Character | Role | Modeled & Animated | Godot Status | Clips | Godot Scene | Balancing Resources | Verification Test |
| :-: | :--- | :--- | :-: | :-: | :-: | :--- | :--- | :--- |
| **01** | **The Compactor** | Swarm / Fodder | ✅ `01_TheCompactor.blend` | ✅ Implemented | 8/8 | `scenes/enemies/compactor/compactor.tscn` | `resources/enemies/compactor/` | `tests/test_compactor.gd` |
| **02** | **The Weed-Wacker** | Melee Rusher | ✅ `ClaudeModels/02_TheWeedWacker_Claude.blend` | ✅ Implemented | 13/13 | `scenes/enemies/weed_wacker/weed_wacker.tscn` | `resources/enemies/weed_wacker/` | `tests/test_weed_wacker.gd` |
| **03** | **The Mulch-Spitter** | Ranged / Area Denial | ✅ `03_TheMulchSpitter.blend` | ✅ Implemented | 10/10 | `scenes/enemies/mulch_spitter/mulch_spitter.tscn` | `resources/enemies/mulch_spitter/` | `tests/test_mulch_spitter.gd` |
| **04** | **The Scrap-Isopod** | Armored Roller / Ricochet | ✅ `04_TheScrapIsopod.blend` | ✅ Implemented | 10/10 | `scenes/enemies/scrap_isopod/scrap_isopod.tscn` | `resources/enemies/scrap_isopod/` | `tests/test_scrap_isopod.gd` |
| **05** | **The Care-Pod** | Overgrown Hopper / Turret | ✅ `05_TheCarePod.blend` | ✅ Implemented | 9/9 | `scenes/enemies/care_pod/care_pod.tscn` | `resources/enemies/care_pod/` | `tests/test_care_pod.gd` |
| **B1** | **The Harvester** | Floor 1 Boss — Furnace-Mech | ✅ `ClaudeModels/B1_TheHarvester_Claude.blend` | ✅ Implemented | 21/21 | `scenes/enemies/harvester/harvester_boss.tscn` | `resources/enemies/harvester/` | `tests/test_harvester_boss.gd` |

---

## Floor 2: Hydroponics & Extraction Labs *(8 / 8 Implemented)*

| # | Character | Role | Modeled & Animated | Godot Status | Clips | Godot Scene | Balancing Resources | Verification Test |
| :-: | :--- | :--- | :-: | :-: | :-: | :--- | :--- | :--- |
| **06** | **The Pruner** | Assassin / Dasher | ✅ `06_ThePruner.blend` | ✅ Implemented | 10/10 | `scenes/enemies/pruner/pruner.tscn` | `resources/enemies/pruner/` | `tests/test_pruner.gd` |
| **07** | **The Sap-Siphon** | Support / Buffer | ✅ `07_TheSapSiphon.blend` | ✅ Implemented | 9/9 | `scenes/enemies/sap_siphon/sap_siphon.tscn` | `resources/enemies/sap_siphon/` | `tests/test_sap_siphon.gd` |
| **08** | **The Bark-Golem** | Heavy / Tank (Hybrid) | ✅ `ClaudeModels/08_TheBarkGolem_Claude.blend` | ✅ Implemented | 11/11 | `scenes/enemies/bark_golem/bark_golem.tscn` | `resources/enemies/bark_golem/` | `tests/test_bark_golem.gd` |
| **09** | **The Vial-Hauler** | Ranged Lobber / Hazard Spawner | ✅ `09_TheVialHauler.blend` | ✅ Implemented | 10/10 | `scenes/enemies/vial_hauler/vial_hauler.tscn` | `resources/enemies/vial_hauler/` | `tests/test_vial_hauler.gd` |
| **10** | **The Pitcher-Mortar** | Area Denial / Bio-Artillery | ✅ `10_ThePitcherMortar.blend` | ✅ Implemented | 9/9 | `scenes/enemies/pitcher_mortar/pitcher_mortar.tscn` | `resources/enemies/pitcher_mortar/` | `tests/test_pitcher_mortar.gd` |
| **11** | **The Brood-Hopper** | Spawner / Bio-Mech Leaper | ✅ `11_TheBroodHopper.blend` | ✅ Implemented | 10/10 | `scenes/enemies/brood_hopper/brood_hopper.tscn` | `resources/enemies/brood_hopper/` | `tests/test_brood_hopper.gd` |
| **12** | **The Glasswing Skimmer** | Fast Aerial Strafer | ✅ `12_TheGlasswingSkimmer.blend` | ✅ Implemented | 9/9 | `scenes/enemies/glasswing_skimmer/glasswing_skimmer.tscn` | `resources/enemies/glasswing_skimmer/` | `tests/test_glasswing_skimmer.gd` |
| **B2** | **The Conduit-Centipede** | Floor 2 Boss — Multi-Segment Spine | ✅ `B2_TheConduitCentipede.blend` | ✅ Implemented | 12/12 | `scenes/enemies/conduit_centipede/conduit_centipede_boss.tscn` | `resources/enemies/conduit_centipede/` | `tests/test_conduit_centipede_boss.gd` |

---

## Floor 3: The Sovereign Conservatory *(4 / 4 modeled enemies implemented; `16`, `17`, `18` have no model yet)*

| # | Character | Role | Modeled & Animated | Godot Status | Clips | Godot Scene | Balancing Resources | Verification Test |
| :-: | :--- | :--- | :-: | :-: | :-: | :--- | :--- | :--- |
| **13** | **The Lotus-Tender** | Elite Healer / Solar Buffer | ✅ `ClaudeModels/13_TheLotusTender_Claude.blend` | ✅ Implemented | 10/10 | `scenes/enemies/lotus_tender/lotus_tender.tscn` | `resources/enemies/lotus_tender/` | `tests/test_lotus_tender.gd` |
| **14** | **The Bio-Vat Sentinel** | Beam Turret / Breakable Tank | ✅ `ClaudeModels/14_TheBioVatSentinel_Claude.blend` | ✅ Implemented | 13/13 | `scenes/enemies/bio_vat_sentinel/bio_vat_sentinel.tscn` | `resources/enemies/bio_vat_sentinel/` | `tests/test_bio_vat_sentinel.gd` |
| **15** | **The Prism-Scarab** | Reflective Tank / Beam-Splitter | ✅ `ClaudeModels/15_ThePrismScarab_Claude.blend` | ✅ Implemented | 10/10 | `scenes/enemies/prism_scarab/prism_scarab.tscn` | `resources/enemies/prism_scarab/` | `tests/test_prism_scarab.gd` |
| **B3** | **The Sovereign Glasshouse** | Floor 3 Boss / Rooted Light Fortress | ✅ `ClaudeModels/B3_TheSovereignGlasshouse_Claude.blend` | ✅ Implemented | 24/24 (+ 9 tendril) | `scenes/enemies/sovereign_glasshouse/sovereign_glasshouse_boss.tscn` · fight: `scenes/rooms/floor3_boss_fight.tscn` | `resources/enemies/sovereign_glasshouse/` | `tests/test_sovereign_glasshouse.gd` |

---

## Floor 4 Enemies

| # | Character | Role | Modeled & Animated | Godot Status | Clips | Godot Scene | Balancing Resources | Verification Test |
| :-: | :--- | :--- | :-: | :-: | :-: | :--- | :--- | :--- |
| **19** | **The Cholla-Burr** | Swarm / Sticky Burrs | ✅ `ClaudeModels/19_TheChollaBurr_Claude.blend` | ✅ Implemented | 7/7 | `scenes/enemies/cholla_burr/cholla_burr.tscn` | `resources/enemies/cholla_burr/` | `tests/test_floor4_enemies.gd` |
| **20** | **The Tumble-Drone** | Roller / Hit It Back | ✅ `ClaudeModels/20_TheTumbleDrone_Claude.blend` | ✅ Implemented | 8/8 | `scenes/enemies/tumble_drone/tumble_drone.tscn` | `resources/enemies/tumble_drone/` | `tests/test_floor4_enemies.gd` |
| **21** | **The Saguaro-Bruiser** | Heavy / Breakable Arms | ✅ `ClaudeModels/21_TheSaguaroBruiser_Claude.blend` | ✅ Implemented | 11/11 | `scenes/enemies/saguaro_bruiser/saguaro_bruiser.tscn` | `resources/enemies/saguaro_bruiser/` | `tests/test_floor4_enemies.gd` |
| **22** | **The Night-Cereus** | Shade Hunter | ✅ `ClaudeModels/22_TheNightCereus_Claude.blend` | ✅ Implemented | 11/11 | `scenes/enemies/night_cereus/night_cereus.tscn` | `resources/enemies/night_cereus/` | `tests/test_floor4_enemies.gd` |
| **B4** | **The Oasis Engine** | Floor 4 Boss / Storm and Rain | ✅ `ClaudeModels/B4_TheOasisEngine_Claude.blend` | ✅ Implemented (no sounds yet) | 26/26 | `scenes/enemies/oasis_engine/oasis_engine_boss.tscn` · fight: `scenes/rooms/floor4_boss_fight.tscn` | `resources/enemies/oasis_engine/` | `tests/test_oasis_engine.gd` |

---

## New Enemies from `NewEnemyProposalsAndCombos.md` *(7 / 12 Implemented)*

| # | Character | Role | Modeled & Animated | Godot Status | Clips | Godot Scene | Balancing Resources | Verification Test |
| :-: | :--- | :--- | :-: | :-: | :-: | :--- | :--- | :--- |
| **N1** | **The Sprinkler-Spire** | F1 — Bullet-Fan Turret | ✅ `ClaudeModels/N1_TheSprinklerSpire_Claude.blend` | ✅ Implemented | 6/6 | `scenes/enemies/sprinkler_spire/sprinkler_spire.tscn` | `resources/enemies/sprinkler_spire/` | `tests/test_sprinkler_spire.gd` |
| **N2** | **The Pollen-Gyro** | F3 — Orbiting Seed-Ring | ✅ `N2_ThePollenGyro.blend` | ✅ Implemented | 6/6 | `scenes/enemies/pollen_gyro/pollen_gyro.tscn` | `resources/enemies/pollen_gyro/` | `tests/test_pollen_gyro.gd` |
| **N3** | **The Magnet-Wench** | F1 — Stationary Puller | ✅ `ClaudeModels/N3_TheMagnetWench_Claude.blend` | ✅ Implemented | 8/8 | `scenes/enemies/magnet_wench/magnet_wench.tscn` | `resources/enemies/magnet_wench/` | `tests/test_magnet_wench.gd` |
| **N6** | **The Crate-Dropper** | F1 — Aerial Cover Bomber | ✅ `N6_TheCrateDropper.blend` | ✅ Implemented | 6/6 | `scenes/enemies/crate_dropper/crate_dropper.tscn` | `resources/enemies/crate_dropper/` | `tests/test_crate_dropper.gd` |
| **N8** | **The Thumper-Pylon** | F1 — Seismic Stomper | ✅ `ClaudeModels/N8_TheThumperPylon_Claude.blend` | ✅ Implemented | 10/10 | `scenes/enemies/thumper_pylon/thumper_pylon.tscn` | `resources/enemies/thumper_pylon/` | `tests/test_thumper_pylon.gd` |
| **N10** | **The Thorn-Rifleman** | F2 — Piercing Laser Sniper | ✅ `ClaudeModels/N10_TheThornRifleman_Claude.blend` | ✅ Implemented | 8/8 | `scenes/enemies/thorn_rifleman/thorn_rifleman.tscn` | `resources/enemies/thorn_rifleman/` | `tests/test_thorn_rifleman.gd` |
| **N11** | **The Aegis-Canister** | F2 — Mobile Shield Projector | ✅ `ClaudeModels/N11_TheAegisCanister_Claude.blend` | ✅ Implemented | 7/7 | `scenes/enemies/aegis_canister/aegis_canister.tscn` | `resources/enemies/aegis_canister/` | `tests/test_aegis_canister.gd` |
| **N13** | **The Scrap-Magpie** | F1 — Scrap Thief & Feeder | ✅ `ClaudeModels/N13_TheScrapMagpie_Claude.blend` | ✅ Implemented | 12/12 | `scenes/enemies/scrap_magpie/scrap_magpie.tscn` | `resources/enemies/scrap_magpie/` | `tests/test_scrap_magpie.gd` |
| **N15** | **The Junk-Hermit** | F1 — Living Cover | ✅ `ClaudeModels/N15_TheJunkHermit_Claude.blend` | ✅ Implemented | 13/13 | `scenes/enemies/junk_hermit/junk_hermit.tscn` | `resources/enemies/junk_hermit/` | `tests/test_junk_hermit.gd` |
| **N17** | **The Valve-Monk** | F2 — Pressure Keeper | ✅ `ClaudeModels/N17_TheValveMonk_Claude.blend` | ✅ Implemented | 8/8 | `scenes/enemies/valve_monk/valve_monk.tscn` | `resources/enemies/valve_monk/` | `tests/test_valve_monk.gd` |
| **N19** | **The Mirror-Lily** | F2 — Angle Maker | ✅ `ClaudeModels/N19_TheMirrorLily_Claude.blend` | ✅ Implemented | 11/11 | `scenes/enemies/mirror_lily/mirror_lily.tscn` | `resources/enemies/mirror_lily/` | `tests/test_mirror_lily.gd` |

---

## Next Up in Queue
Nothing modeled is waiting. Floor 3 still needs models for `16` Canopy-Crawler, `17` Shear-Stag and `18` Maw-Weaver.
