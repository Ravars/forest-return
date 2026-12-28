# Forest Return — Project Documentation Hub

> **Game:** *Forest Return* — 3D Isometric Action Roguelite  
> **Engine:** Godot `4.7.2` (GL Compatibility, Jolt Physics, Desktop + Android) — [`forest-return/`](forest-return/)  
> **Visual Pillar:** **Dystopic Solarpunk — "Overgrown Inked Industrial"** (Weathered Industrial Steel vs. Bioluminescent Living Flora)  
> **Gameplay Pillars:** *Hades* (crisp combat readability & build flow) · *Curse of the Dead Gods* (deliberate telegraphs & punish windows) · *Hell Clock* (bold silhouettes & crowd clarity)  
> **Stitch UI Project:** [Forest Return UI Mockups](https://stitch.google.com/projects/9536865301762941315)

---

## 1. Live Project Status Dashboard

| Production Area | Progress | Source / Tracker | Notes |
| :--- | :--- | :--- | :--- |
| **Playable Hero (Form #1: Tank)** | ✅ Modeled, Rigged & Playable | [PlayerTankBible.md](docs/bibles/PlayerTankBible.md) · [ImplementedCharactersList.md](docs/bibles/ImplementedCharactersList.md) | 3-hit maul combo, charge spin, dash, `CombatJuiceController` + `IsometricFollowCamera` |
| **Playable Hero (Form #2: Briar Rose)** | ✅ Modeled, Rigged & Playable | [PlayerBriarRoseBible.md](docs/bibles/PlayerBriarRoseBible.md) | 4-step rapier combo, rosebuds and blooms, Rose Lance, Petal Tempest, 2 dash charges |
| **Playable Hero (Form #3: Bamboo Stalker)** | ✅ Modeled, Rigged & Playable | [PlayerBambooStalkerBible.md](docs/bibles/PlayerBambooStalkerBible.md) | 4-step spear combo, tip hits and sap joints, Vault Strike, Grove Burst |
| **Floor 1: The Trashbin (Enemies)** | ✅ **6 / 6** Modeled & Implemented | [EnemyModelingQueue.md](docs/bibles/EnemyModelingQueue.md) · [ImplementedCharactersList.md](docs/bibles/ImplementedCharactersList.md) | `01`–`05` + Boss `B1` (*The Harvester*) |
| **Floor 2: Hydroponics (Enemies)** | ✅ **8 / 8** Modeled & Implemented | [EnemyModelingQueue.md](docs/bibles/EnemyModelingQueue.md) · [ImplementedCharactersList.md](docs/bibles/ImplementedCharactersList.md) | `06`–`12` + Boss `B2` (*The Conduit-Centipede*) |
| **Floor 3: Greenhouse Core (Enemies)** | 🟡 **4 / 7** Modeled · **4 / 4** of those in Godot | [EnemyModelingQueue.md](docs/bibles/EnemyModelingQueue.md) · [ImplementedCharactersList.md](docs/bibles/ImplementedCharactersList.md) | Modeled: `13`–`15`, `B3`. Pending `.blend`: `16`, `17`, `18` |
| **Floor 4: The False Desert (Enemies & Boss)** | ✅ **5 / 5** Modeled & Implemented | [Floor4_FalseDesert_AssetBible.md](docs/bibles/Floor4_FalseDesert_AssetBible.md) · [ImplementedCharactersList.md](docs/bibles/ImplementedCharactersList.md) | `19`–`22` + Boss `B4` (*The Oasis Engine*; 23 sounds tracked in [Floor4_BossSoundList.md](docs/bibles/Floor4_BossSoundList.md)) |
| **Environments (Hub, F1–F4)** | 🟢 F1–F4 Built & Playable | [Floor1_EnvironmentAnimationList.md](docs/bibles/Floor1_EnvironmentAnimationList.md) · [Floor4_FalseDesert_AssetBible.md](docs/bibles/Floor4_FalseDesert_AssetBible.md) | Base Hub, Floor 1 (30 assets, 10/10 keyframed), Rat Hideout, Floor 2, Floor 3 (six rooms + boss rotunda), Floor 4 (Noon cycle + six rooms + pumphead arena) |
| **UI, HUD & Mobile Controls** | ✅ Overhauled | [UIAndHUDElementCatalog.md](docs/bibles/UIAndHUDElementCatalog.md) · [DESIGN.md](DESIGN.md) | One visual system: leaf-cut plates, sap gauges, own fonts, 40+ icons, 34 portraits, title screen, pause menu, settings |
| **VFX & Game Juice** | ✅ All 4 Forms & Bosses Wired | [VFXAndGameJuiceGuide.md](docs/guides/VFXAndGameJuiceGuide.md) | `SharedFx`, `BeamFx`, `TimeScaleCoordinator`, hit-stop, trauma shake, FOV kick, squash/stretch, per-form aura/juice |
| **Audio & SFX Pipeline** | ✅ **370 / 370** SA3 · **352 / 370** Wired | [MasterAudioAndSFXBible.md](docs/bibles/MasterAudioAndSFXBible.md) · [ImplementedAudiosList.md](docs/bibles/ImplementedAudiosList.md) · [SA3AudioUpgradeChecklist.md](docs/bibles/SA3AudioUpgradeChecklist.md) | 8-bus layout, `AudioMonitor` (`F1` → Audio tab), `EnemyAudioController`, `RoomAudioDirector`, `UIAudioHelper`; 100% of F1–F4, B1–B4, Hub & UI wired |

---

## 2. Source-of-Truth Hierarchy

When two documents overlap or disagree, follow this precedence order:

1. **Art, Colors, Silhouettes & Combat Mechanics:** [`EnemyArtAndCombatBible.md`](docs/bibles/EnemyArtAndCombatBible.md) and [`PlayerTankBible.md`](docs/bibles/PlayerTankBible.md) override early drafts (`ideia.md`, `charactersIdeias.md`).
2. **UI & HUD Styling Tokens:** [`forest-return/DESIGN.md`](DESIGN.md) and `forest-return/resources/ui/ui_tokens.gd` are the strict single source of truth for UI colors, borders, and typography.
3. **Environment Scale & Camera Rules:** Each floor's Asset Bible (`BaseLevel_RatVillage_AssetList.md`, `Floor1_Trashbin_AssetBible.md`, `Floor2_Hydroponics_AssetBible.md`) defines the `1 BU = 1m`, `4m × 4m` grid, and isometric cutaway contract (North/West tall walls, South/East low curbs).
4. **Audio Specs & Generation Progress:** [`MasterAudioAndSFXBible.md`](docs/bibles/MasterAudioAndSFXBible.md) defines sonic identity, bus routing, and SFX cues; [`SA3AudioUpgradeChecklist.md`](docs/bibles/SA3AudioUpgradeChecklist.md) tracks live Stable Audio 3 batch upgrades.

---

## 3. Master Documentation Index (35 Root Documents + `CodeReview/`)

Status tags: `⭐ Source of Truth` · `📊 Active Tracker` · `📘 Guide / Plan` · `💡 Proposal` · `🗄️ Early Draft`

### A. Core Vision & Concept
| Document | Status | What It Covers |
| :--- | :---: | :--- |
| [ideia.md](docs/plans/ideia.md) | `🗄️ Early Draft` | Original high-level game pitch: story premise (Mother Tree vs. megastructure), 3-form hero loop (Fast / Mid / Strong), Rat Society hub, and roguelite loop. |
| [charactersIdeias.md](docs/plans/charactersIdeias.md) | `🗄️ Early Draft` | Early brainstorming notes for Floor 1 & Floor 2 enemies. **Superseded by `EnemyArtAndCombatBible.md`.** |

### B. Player & Enemy Design, Animation, Modeling & Implementation
| Document | Status | What It Covers |
| :--- | :---: | :--- |
| [PlayerTankBible.md](docs/bibles/PlayerTankBible.md) | `⭐ Source of Truth` | Playable Form #1 (*The Tank* / Rootbound Maul): visual palette, proportions, moveset (3-hit combo, heavy spin, dash), and 16+ animations. |
| [PlayerBriarRoseBible.md](docs/bibles/PlayerBriarRoseBible.md) | `⭐ Source of Truth` | Playable Form #2 (*The Briar Rose*): look, moveset, numbers, form selection. |
| [PlayerBambooStalkerBible.md](docs/bibles/PlayerBambooStalkerBible.md) | `⭐ Source of Truth` | Playable Form #3 (*The Bamboo Stalker*): look, moveset, numbers. |
| [EnemyArtAndCombatBible.md](docs/bibles/EnemyArtAndCombatBible.md) | `⭐ Source of Truth` | Master visual, palette, silhouette, VFX color contract, and combat behavior bible for all **18 enemies + 3 bosses** across Floors 1–3. |
| [EnemyCombatAndAnimationGuide.md](docs/guides/EnemyCombatAndAnimationGuide.md) | `📘 Guide / Plan` | Deep-dive combat-animation architecture for Floor 1 (`01`–`05` + `B1`, 59 clips): Anticipation/Active/Recovery contract, movement authority, and form matchups. |
| [EnemyAnimationList.md](docs/bibles/EnemyAnimationList.md) | `⭐ Source of Truth` | Production animation checklist for every enemy with armature bone names, clip durations, motion notes, and VFX/Audio sync hooks. |
| [EnemyModelingQueue.md](docs/bibles/EnemyModelingQueue.md) | `📊 Active Tracker` | 3D `.blend` production queue across Floors 1–3 (Floor 1: 6/6, Floor 2: 8/8, Floor 3: 4/7 modeled; `16`, `17`, `18` remaining). |
| [ImplementedCharactersList.md](docs/bibles/ImplementedCharactersList.md) | `📊 Active Tracker` | Godot 4 character scene & AI implementation tracker (15 implemented: PlayerTank + Floor 1 + Floor 2; Floor 3 `13`–`15` included). |
| [NewEnemyProposalsAndCombos.md](docs/plans/NewEnemyProposalsAndCombos.md) | `💡 Proposal` | Design proposals for 12 non-dash enemy archetypes and 10 tactical encounter combo recipes to diversify room composition. |
| [EnemyImprovementsAndNewEnemies.md](docs/plans/EnemyImprovementsAndNewEnemies.md) | `💡 Proposal` | What makes the reworked `01` and `04` better, improvements for every other enemy, upgraded plans for the unbuilt ones, 10 new enemies, and a build order. |
| [PowersAndRewardsGuide.md](docs/guides/PowersAndRewardsGuide.md) | `📘 Guide` | Run powers, door rewards and Heartwood/Growth: what each does, how to test them (Dev Console Powers tab, Power Test Arena) and where to rebalance. |
| [IntroGuide.md](docs/guides/IntroGuide.md) | `📘 Guide` | The first two runs, which forms unlock when, and how to test each part. |
| [StoryGuide.md](docs/guides/StoryGuide.md) | `📘 Guide` | Story between runs: what the game remembers, how to attach lore to deaths and bosses, and testing with the Dev Console. |
| [DevConsoleGuide.md](docs/guides/DevConsoleGuide.md) | `📘 Guide` | Unified Dev Console (`F1` / `` ` ``): sandboxed story points, visual tabs (Points, Story, Powers, Audio), hotkeys, scripts, and all 51 commands. |

### C. Levels, Hub & Environment Bibles
| Document | Status | What It Covers |
| :--- | :---: | :--- |
| [BaseLevel_RatVillage_AssetList.md](docs/bibles/BaseLevel_RatVillage_AssetList.md) | `⭐ Source of Truth` | Start-of-Game (**Stage 0 / Derelict**) Hub asset list: Mother Tree atrium, warm canvas Rat Village alcove, trash mounds, and subterranean run entrance. |
| [RatAlliesGuide.md](docs/guides/RatAlliesGuide.md) | `⭐ Source of Truth` | Rat allies kit: shared body, clothes, equipment, clips, the 15 presets, and how to make a new rat. |
| [RatRoomsGuide.md](docs/guides/RatRoomsGuide.md) | `📘 Guide` | Rat rooms between fights: scrap, seeds and the plant experiments that give them, shop, rest, trades, charms, prices and how to test them. |
| [HubGardenGuide.md](docs/guides/HubGardenGuide.md) | `📘 Guide` | The hub as built: clearing trash for scrap, planting beds, how trees and the Mother Tree grow, prices, layout and how to test it. |
| [Floor1_Trashbin_AssetBible.md](docs/bibles/Floor1_Trashbin_AssetBible.md) | `⭐ Source of Truth` | **Floor 1: The Trashbin** — 30 modular 3D environment assets across 6 categories, muted "Overgrown Brutalist Scrapyard" palette, and `4m × 4m` grid rules. |
| [Floor1_EnvironmentAnimationList.md](docs/bibles/Floor1_EnvironmentAnimationList.md) | `📊 Active Tracker` | Animation specs & status for Floor 1 environment props (**10/10 keyframed Blender assets rigged & baked, 24/24 NLA actions** + shader-driven animations). |
| [Floor1_LevelDesignAndAssetUsageGuide.md](docs/guides/Floor1_LevelDesignAndAssetUsageGuide.md) | `📘 Guide / Plan` | Practical room-building manual for Floor 1, starting with the current generated rooms and how to rebuild them: room footprints (`16×16` to `24×20`), lane clearances, isometric cutaway rules, and enemy-prop synergies. |
| [Floor1_RatHideout_AssetPlan.md](docs/plans/Floor1_RatHideout_AssetPlan.md) | `📘 Guide / Plan` | Plan for the hidden `16m × 12m` Rat Hideout safe/rest/trade room in Floor 1, including door telegraph (`RH_A1`) and low-cost asset reuse. |
| [Floor2_Hydroponics_AssetBible.md](docs/bibles/Floor2_Hydroponics_AssetBible.md) | `⭐ Source of Truth` | **Floor 2: Hydroponics & Extraction Labs** — starts with the current generated rooms and how to rebuild them; then 30 modular 3D assets, "Sterile Wet-Lab Gone Overgrown" slate/brass/glass palette, and Floor 2 enemy support. |
| [Floor3_Conservatory_AssetBible.md](docs/bibles/Floor3_Conservatory_AssetBible.md) | `⭐ Source of Truth` | **Floor 3: The Sovereign Conservatory** — ivory, gold and stained-glass look, six combat rooms, boss rotunda, props, and how to rebuild them. |
| [Floor4_FalseDesert_AssetBible.md](docs/bibles/Floor4_FalseDesert_AssetBible.md) | `📘 Guide / Plan` | **Floor 4: The False Desert** — desert look, the Noon rule, six built rooms and their props, four built enemies and their fights, the built boss. |
| [Floor4_BossSoundList.md](docs/bibles/Floor4_BossSoundList.md) | `📋 To do` | **Sounds for the Oasis Engine** — file names, lengths and prompts for the 23 sounds still to generate. |

### D. UI, HUD & Mobile Controls
| Document | Status | What It Covers |
| :--- | :---: | :--- |
| [forest-return/DESIGN.md](DESIGN.md) | `⭐ Source of Truth` | Dystopic Solarpunk UI/HUD Design System: color tokens, ink outlines, beveled industrial panels, parchment reading surfaces, typography, and Godot 4 recipes. |
| [UIAndHUDElementCatalog.md](docs/bibles/UIAndHUDElementCatalog.md) | `📘 Guide / Plan` | Every UI part, screen and picture, where it lives and how to add more. |

### E. VFX, Game Juice & Audio
| Document | Status | What It Covers |
| :--- | :---: | :--- |
| [VFXAndGameJuiceGuide.md](docs/guides/VFXAndGameJuiceGuide.md) | `📘 Guide / Plan` | Action-roguelite game-feel pillars, `IsometricFollowCamera` + `CombatJuiceController` implementation matrix, and remaining artist/audio polish checklist. |
| [MasterAudioAndSFXBible.md](docs/bibles/MasterAudioAndSFXBible.md) | `⭐ Source of Truth` | "Dead Metal vs. Living Sap" sonic identity, Godot audio bus layout (`default_bus_layout.tres`), character-by-character SFX blueprint, ambience, and music specs. |
| [ImplementedAudiosList.md](docs/bibles/ImplementedAudiosList.md) | `📊 Active Tracker` | Auto-generated file-by-file tracker of all **370** WAVs on disk, their Godot script/scene wiring status (`352 / 370` wired), and Stable Audio 3 status (`370 / 370`). |
| [SA3AudioUpgradeChecklist.md](docs/bibles/SA3AudioUpgradeChecklist.md) | `📊 Active Tracker` | Batch-by-batch upgrade log replacing procedural/draft WAVs with local **Stable Audio 3 (`optimized/tflite`)** assets (**`370 / 370` completed**, `0` remaining). |

---

## 4. Workspace & Folder Map

```text
ForestReturnPhoenixPlanning/
├── README.md                        ← You are here (Documentation Hub)
├── *.md                             ← Planning bibles, guides, checklists & trackers (35 root docs)
├── CodeReview/                      ← Whole-codebase architectural reviews & refactor log
├── ClaudeModels/                    ← Procedural Blender/Godot generator kits (`Source/`) & exports
├── EnemiesReference/                ← Concept art & visual reference images
├── Models/                          ← Source Blender (.blend) character & environment rigs
├── AudioBackup_Old/                 ← Archived pre-rebuild test WAVs (kept outside Godot)
└── forest-return/                   ← Godot 4.7.2 Project (Git repository on `master`)
    ├── DESIGN.md                    ← UI/HUD Design System tokens
    ├── addons/                      ← Editor/export plugins (`smaller_textures`)
    ├── assets/audio/                ← 343 game-ready .wav files (SFX, ambience, music)
    ├── resources/ui/                ← UITokens (`ui_tokens.gd`) & `forest_return_theme.tres`
    ├── scenes/                      ← Characters, rooms, UI prefabs & screens
    ├── scripts/                     ← Player, enemies, VFX/juice, audio & UI controllers
    ├── tests/                       ← 71 headless SceneTree regression tests
    └── tools/                       ← CLI tooling (`run_tests.py`, `make_symbol_font.py`, `record_shader_warmup.gd`)
```

---

## 5. Quick Developer Workflows

- **Preview All UI Screens in Godot:** Open `forest-return/scenes/ui/ui_showcase.tscn` and press `F6` (keys `1`–`4` switch between HUD, Plant Liberation, Rat Trade, and Reabsorbed; click the HUD `CONFIG` button to test mobile button scaling).
- **Run Headless Godot Validation:**
  ```powershell
  & "C:\Programas\Godot\godot.exe" --headless --path "c:\Users\Albert\Documents\Projetos\ForestReturnPhoenixPlanning\forest-return" --quit
  ```
- **Stable Audio 3 Batch Generation (`optimized/tflite`):** Always pass **integer** `--seconds` (`1`, `2`, `3`, …) to `C:\Programas\stable-audio-3\optimized\tflite\scripts\sa3_tflite.py` via `.venv\Scripts\python.exe` (fractional `--seconds` triggers upstream TFLite Issue #124 static divergence), then trim/normalize to mono 16-bit WAV and update [`SA3AudioUpgradeChecklist.md`](docs/bibles/SA3AudioUpgradeChecklist.md).

---

## 6. Documentation Review Notes & Next Housekeeping Opportunities

During the audit of all 20 documents, the following gaps and opportunities were identified:

1. **Synced during this review:**
   - Updated [`MasterAudioAndSFXBible.md`](docs/bibles/MasterAudioAndSFXBible.md) header status (previously still read `0 audio files exist`).
   - Updated [`UIAndHUDElementCatalog.md`](docs/bibles/UIAndHUDElementCatalog.md) to document `TempConfigMenu` and `MobileControlsOverlay` button scaling (`0.70x–1.50x`, `user://temp_config.cfg`).
   - Wired all remaining Floor 2 enemies (`vial_hauler`, `pitcher_mortar`, `brood_hopper`, `glasswing_skimmer`, `centipede`) + `ChemicalFlaskProjectile` glass shatter SFX in `EnemyAudioController`.
2. **Engine Wiring Gaps Still Open:**
   - **Floor 3 Modeling & Implementation:** `13`–`15` and the boss `B3` are in the game (new models in `ClaudeModels/`); `16`, `17` and `18` still need `.blend` models.
   - **Floor 3 Environment:** Built ([Floor3_Conservatory_AssetBible.md](docs/bibles/Floor3_Conservatory_AssetBible.md)). Connected after Boss 2: five rooms, then the Sovereign Glasshouse (`B3`) in the rotunda, then the Mother Tree.
3. **Optional Folder Cleanup (Ask Before Moving):**
   - `ideia.md` and `charactersIdeias.md` are early drafts superseded by the active bibles; they can stay at the root for reference or be moved into an `Archive/` folder if you want a leaner root directory.
   - `forest-return/` currently has uncommitted changes for the mobile button-size config menu and Stable Audio 3 Batch 1–5 audio upgrades.
