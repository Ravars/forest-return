# 10 — Assets, 3D Source Models, Reference Media & Repo Hygiene Audit

**Phase:** Phase 3 — Assets, 3D Source Models, Reference Media & Repo Hygiene  
**Status:** Reviewed  
**Repository Root:** `c:\Users\Albert\Documents\Projetos\ForestReturnPhoenixPlanning\`  
**Scope:** `forest-return/assets/*`, `forest-return/` disk footprint & `.gitignore`, `ClaudeModels/` (exports & backups), `Models/`, `AudioBackup_Old/`, `EnemiesReference/`, `GameIntroductionConcept/`, `mobile-controls-1/`, `.agents/`, and root `Claude Setup.exe`.

---

## 1. Verified Disk Footprint Inventory

### 1.1 Workspace Root Directories (`ForestReturnPhoenixPlanning/`)

| Root Entry | Verified Size (MB) | File Count | Git Tracked? | Role & Hygiene Notes |
| :--- | :---: | :---: | :---: | :--- |
| `forest-return/` | `4,704.07 MB` | 10,913 | Yes (`forest-return/.git`) | Main Godot 4.7.2 project (see breakdown below) |
| `ClaudeModels/` | `758.01 MB` | 679 | No | Procedural `.blend`/`.glb` exports, `Backup_Original/`, `Previews/`, and 24 `Source/` kits |
| `Models/` | `71.66 MB` | 222 | No | Hand-modeled source `.blend` character/environment rigs and previews |
| `AudioBackup_Old/` | `10.27 MB` | 392 | No | Pre-SA3 WAV audio archive kept outside Godot |
| `EnemiesReference/` | `8.55 MB` | 21 | No | Concept art and visual reference sheets |
| `Claude Setup.exe` | `7.85 MB` | 1 | No | Standalone Windows installer binary left at repo root (hygiene candidate for deletion) |
| `GameIntroductionConcept/` | `5.04 MB` | 4 | No | Early intro pitch doc and concept images |
| `mobile-controls-1/` | `3.25 MB` | 1,435 | No | Full upstream Kenney mobile controls pack (only 28 files / `0.04 MB` imported into `forest-return/assets/third_party/kenney_mobile_controls/`) |
| `CodeReview/` | `0.20 MB` | 10 | No | Whole-codebase architectural review plan, reports, and refactor log |
| `.agents/` | `0.02 MB` | 2 | No | Local `godot-gdscript-patterns` agent skill reference |

### 1.2 `forest-return/` Top-Level & `assets/` Breakdown

| `forest-return/` Entry | Verified Size (MB) | Notes |
| :--- | :---: | :--- |
| `builds/` | `2,677.27 MB` | Gitignored (`/builds/`): Windows, Linux, Android, Web, and `itchio/` packages |
| `.godot/` | `1,311.30 MB` | Gitignored (`.godot/`): Godot import/shader cache |
| `assets/` | `711.54 MB` | **99.4% of tracked project payload** (see `assets/` breakdown below) |
| `.git/` | `472.86 MB` | Binary `.glb`/`.wav` history committed directly without Git LFS |
| `scripts/` + `scenes/` + `resources/` + `tests/` + `tools/` + `addons/` | `3.92 MB` | All GDScript, `.tscn`, `.tres`, tests, and plugins combined |

| `forest-return/assets/` Subdir | Verified Size (MB) | File Count | Share of `assets/` |
| :--- | :---: | :---: | :---: |
| `environment/` | `470.73 MB` | 1,227 | **66.2%** (`floor1/`: 160.99 MB [703 files], `floor2/`: 100.09 MB, `floor4/`: 93.25 MB, `floor3/`: 85.45 MB, `hub/`: 28.95 MB, `base_hub/`: 0.91 MB, `seed_experiments/`: 0.88 MB, `floor1_rat_hideout/`: 0.19 MB) |
| `enemies/` | `118.84 MB` | 122 | **16.7%** (34 enemy/boss `.glb` rigs + `.import`) |
| `player/` | `52.61 MB` | 16 | **7.4%** (4 player `.glb` rigs + `.import`) |
| `audio/` | `34.23 MB` | 686 | **4.8%** (343 uncompressed `.wav` + 343 `.import`) |
| `npc/` | `15.87 MB` | 4 | **2.2%** (`NPC_04CLN_CleanupRobot.glb` = `10.35 MB`) |
| `allies/` | `13.58 MB` | 4 | **1.9%** (`RatKit.glb` = `9.92 MB`) |
| `ui/` | `5.31 MB` | 208 | **0.7%** (fonts, icons, portraits — **0** VRAM-compressed) |
| `vfx/` | `0.34 MB` | 98 | **0.05%** |
| `third_party/` | `0.04 MB` | 28 | **0.01%** |

---

## 2. Compliance & Architectural Hygiene Findings

### 2.1 `DESIGN.md` UI Texture Import Compliance — **PASS**
- Verified across all `.import` sidecars under `forest-return/assets/ui/`: **0 files** use `compress/mode=2` (VRAM compression). All UI icons and portraits strictly follow `DESIGN.md`'s lossless/lossy UI rule.

### 2.2 Root Cause of the 250 MiB Web `.pck` Cap Overrun (`03_` Category A Issue #1)
- **Top 10 Largest Single Assets (all `.glb`):**
  1. `assets/environment/floor1/boss_arena/F1_BossArena.glb` — `23.52 MB`
  2. `assets/environment/floor2/boss_arena/F2_BossArena.glb` — `16.26 MB`
  3. `assets/enemies/sovereign_glasshouse/B3_TheSovereignGlasshouse.glb` — `10.67 MB`
  4. `assets/player/stalker/P3_TheBambooStalker.glb` — `10.43 MB`
  5. `assets/npc/cleanup_robot/NPC_04CLN_CleanupRobot.glb` — `10.35 MB`
  6. `assets/environment/hub/Hub_Hall.glb` — `10.21 MB`
  7. `assets/allies/rats/RatKit.glb` — `9.92 MB`
  8. `assets/environment/floor3/kit/F3_room_boss_rotunda.glb` — `9.15 MB`
  9. `assets/environment/floor1/kit/F1_room_06_crusher_hall.glb` — `8.79 MB`
  10. `assets/enemies/conduit_centipede/B2_TheConduitCentipede.glb` — `8.79 MB`
- **Structural Causes:**
  1. `assets/environment/floor1/` alone holds **703 files (`160.99 MB`)**, mixing older modular props/tiles with baked per-room `kit/F1_room_*.glb` files; with `export_filter="all_resources"` in `export_presets.cfg`, every unreferenced `.glb` or texture in `assets/environment/` is packed into `index.pck`.
  2. All **343 audio clips (`34.23 MB`)** are stored as uncompressed `.wav` (including long looping music & ambience tracks and 20 unused/unreachable clips noted in Phase 2D).
  3. `addons/smaller_textures/texture_exporter.gd` caps textures at `1280` (color) / `640` (normal) for Web/Android; lowering Web color/normal caps to `1024`/`512` and switching `export_presets.cfg` Web preset from `"all_resources"` to `"scenes"` (plus explicit resource includes) would immediately drop unreferenced legacy assets.

### 2.3 Repository & Workspace Hygiene
- **Stray Installer Binary:** `Claude Setup.exe` (`7.85 MB`) sits at the workspace root and serves no project purpose.
- **Unpacked Upstream Zip (`mobile-controls-1/`):** 1,435 upstream Kenney files sit at the workspace root even though only 28 sprites were imported into `forest-return/assets/third_party/kenney_mobile_controls/`.
- **`.git/` Binary Growth (`472.86 MB`):** Large `.glb` exports are committed directly into `forest-return/.git` without Git LFS, causing `.git/` to grow rapidly whenever Blender kits re-export `.glb` files.

---

## 3. Recommended Hygiene Actions (Non-Destructive Checklist)

1. **Shrink Web `index.pck` Below 200 MiB:**
   - Audit `assets/environment/floor1/` (703 files) for unreferenced legacy modular `.glb`s superseded by `kit/F1_room_*.glb`.
   - Convert long looping music/ambience `.wav` tracks in `assets/audio/{music,ambience}/` to `.ogg` (Ogg Vorbis) and exclude the 20 unused/unreachable WAVs from Web exports.
   - Optionally tune `addons/smaller_textures/texture_exporter.gd` Web `LIMITS` from `1280/640` to `1024/512` (bumping `VERSION` to invalidate export cache).
2. **Clean Workspace Root:** Remove `Claude Setup.exe`, archive or remove `mobile-controls-1/` and `AudioBackup_Old/` once confirmed unneeded, and consider Git LFS for `*.glb` / `*.wav` in `forest-return/.gitattributes` for future commits.
