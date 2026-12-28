# 09 — Generator Kits & Doc-vs-Code Drift Audit

**Phase:** Phase 2D — `ClaudeModels/Source/*` Generator Kits & Root `*.md` Doc-vs-Code Drift Audit  
**Status:** Reviewed  
**Repository Root:** `c:\Users\Albert\Documents\Projetos\ForestReturnPhoenixPlanning\`  
**Scope:** All 24 procedural generator kits under `ClaudeModels/Source/` and all 35 root `*.md` design bibles, guides, checklists, and trackers verified against `forest-return/`.

---

## 1. Scope & Verified Inventory

### 1.1 `ClaudeModels/Source/` Generator Kits (24 Kits)

| Category | Verified Kits (`ClaudeModels/Source/<kit>/`) | Runtime / Tooling | Outputs Targeted in `forest-return/` |
| :--- | :--- | :--- | :--- |
| **Floor Rooms & Hub** | `f1_arena_kit`, `f1_rooms_kit`, `f2_rooms_kit`, `f3_rooms_kit`, `f4_rooms_kit`, `hub_kit`, `seed_props_kit` | Blender Python (`build.py`, `gen_scenes.py`, `gen_hub.py`, `gen_intro.py`, `gen_rescue.py`) + Godot CLI (`seed_props_kit/find_slots.gd`) | Modular room `.glb` assets, `scenes/rooms/floor{1..4}/*.tscn`, `scenes/rooms/base_level.tscn`, `scenes/intro/*.tscn`, `scenes/environment/experiments/*.tscn` |
| **Bosses & Enemies** | `b3_kit`, `b4_kit`, `bark_golem_kit`, `enemy_kit`, `f3_enemies_kit`, `f4_enemies_kit`, `magnet_wench_kit`, `n8_kit`, `n13_kit`, `n15_kit`, `n17_kit`, `n19_kit`, `sprinkler_spire_kit`, `weed_wacker_kit` | Blender Python (`*_model.py`, `*_anim.py`, `*_build.py`, `*_bake.py`) | `.blend` / `.glb` character rigs & baked animations under `ClaudeModels/` and `forest-return/assets/enemies/` |
| **Intro, Allies & UI** | `intro_kit`, `rat_kit`, `ui_kit` | Blender Python (`intro_build.py`, `rat_build.py`, `build_scenes.py`, `icons.py`, `fonts.py`) + Godot `SceneTree` (`ui_kit/build_theme.gd`, `portraits.gd`, `portraits_finish.gd`, `title_art.gd`) | `PlayerSprout`, `PlayerStalker`, `CleanupRobot`, rat ally kit, `resources/ui/forest_return_theme.tres`, UI icons, portraits, and `.tscn` screens |

### 1.2 Root Planning & Tracker Docs (35 `*.md` Files)
35 root `*.md` files verified on disk (the 34 previously inventoried + `Floor4_BossSoundList.md` added alongside `b4_kit`).

---

## 2. Structural Risks in `ClaudeModels/Source/`

1. **Generator Source Lives Outside Git Version Control:**
   - The Git repository is initialized at `forest-return/.git`, leaving all 24 generator kits in `ClaudeModels/Source/` (including `ui_kit/build_theme.gd`, which `forest-return/DESIGN.md` cites as the source of truth for `forest_return_theme.tres`) **untracked by Git**.
2. **Bidirectional Clobber Risk Between Generators & Hand-Edited Godot Files:**
   - Scripts like `ui_kit/build_theme.gd`, `ui_kit/build_scenes.py`, `f{1..4}_rooms_kit/gen_scenes.py`, and `hub_kit/gen_hub.py` write directly over `.tres` and `.tscn` files inside `forest-return/`. Without a manifest marking which generated files are read-only vs. detached/hand-edited, re-running a kit can overwrite manual Godot edits.
3. **No Unified Build Index & Mixed Artifacts in Source Tree:**
   - Only `hub_kit/` contains a shell entrypoint (`run.sh`); the other 23 kits rely on ad-hoc CLI invocations documented only in scattered root `*.md` files. `ClaudeModels/Source/__pycache__/` and `magnet_wench_kit/T_N3_Grime.png` are mixed directly into the generator source directory.

---

## 3. Verified Doc-vs-Code Drift Audit (Root `*.md` vs. `forest-return/`)

| Document | Drift / Discrepancy Verified Against Disk | Severity |
| :--- | :--- | :---: |
| **`README.md` (Root)** | • Section 3 header says *"All 22 Documents"* while **35** root `*.md` files exist on disk (omitting `todolist.md`, `ArtistTest_Enemy04_ScrapIsopod_ArtBrief.md`, and `CodeReview/`).<br>• Section 1 dashboard reports **"195 / 195 Base WAVs · 41 / 195 SA3 Upgraded (Batch 5/24)"** and Section 3 reports **"259 / 271 wired"**, whereas `forest-return/assets/audio/` has **343 `.wav` files** (`343 / 343` SA3 upgraded, `323 / 343` wired) and `Floor4_BossSoundList.md` tracks 23 pending Oasis Engine cues.<br>• Section 1 dashboard omits **Floor 4 (The False Desert)** and **B4 (The Oasis Engine)** entirely, and lists VFX/Juice only for Tank.<br>• Section 4 Workspace Map omits `ClaudeModels/`, `CodeReview/`, `GameIntroductionConcept/`, `mobile-controls-1/`, and `forest-return/{addons,builds,tests,tools}/`. | **High** |
| **`todolist.md`** | All 4 items (joypad UI selection/dialogue, post-boss seed unlock animation, F1/F2 enemy model/VFX upgrades) are **already implemented** (`test_joypad_ui.gd`, `SeedFilm`, rebuilt kits in `ClaudeModels/Source/`). File is completely stale. | **Medium** |
| **`ImplementedCharactersList.md`** | • Summary table says **"32"** implemented while the tables below list **37** implemented entries (3 main forms + 34 enemies/bosses).<br>• Omits **P0 (`PlayerSprout` — `scenes/player/sprout/player_sprout.tscn`)** from the Player Character table. | **Low** |
| **`ImplementedAudiosList.md`** | Accurately reflects the 343 `.wav` files on disk, and surfaces **20 unused/unreachable WAVs** shipped inside `forest-return/assets/audio/`: 2 wired-but-unreachable clips (`hub_shaman_mask_equip.wav`, `tank_interact_trademask.wav` gated on dead `"mask"`/`"shaman"` title checks in `RatTradeScreen`), 6 unused legacy player clips (`player/fast/` [4], `player/mid/` [2]), and 12 reserved clips for unmodeled F3 enemies (`canopy_crawler`, `shear_stag`, `maw_weaver`). | **Medium (Web Size)** |

---

## 4. Follow-Up Recommendations

1. **Refresh Root `README.md` & Archive `todolist.md`:** Update `README.md`'s dashboard (343 WAVs, Floor 4 + B4 Oasis Engine, 35 root docs, `CodeReview/`, `ClaudeModels/`, `tools/run_tests.py`) and clear or archive `todolist.md`.
2. **Track Critical Generator Kits:** Either version-control `ClaudeModels/Source/ui_kit/` (at minimum `build_theme.gd`) alongside `forest-return/` or add a short `ClaudeModels/Source/README.md` indexing active kits vs. archived one-offs.
3. **Prune or Exclude Unused Audio Before Web Export:** Exclude or remove the 6 unused legacy player clips (`player/fast/`, `player/mid/`), 2 unreachable trade clips, and 12 unmodeled F3 enemy clips from release Web exports to help bring `builds/web/index.pck` under the 200 MiB Itch.io cap.
