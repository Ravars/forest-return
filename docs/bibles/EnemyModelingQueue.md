# Forest Return — Enemy 3D Modeling Queue

> **Source of Truth:** [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md)  
> **Output Directory:** `Models/` (one clean `.blend` file per enemy, game-ready stylized proportions, grounded at `Z = 0`, facing `-Y`, with matching color palette materials and optional grease-pencil/inverted-hull ink outline support).

## Modeling Progress

### Floor 1: The Trashbin (Rust, Scrap & Discarded Hybrids)
- [x] **01. The Compactor** *(Swarm / Fodder)* — `Models/01_TheCompactor.blend` — [Preview](Models/Previews/01_TheCompactor_Preview.png) *(Rigged & Animated: 8 clips)*
- [x] **02. The Weed-Wacker** *(Melee Rusher)* — `Models/02_TheWeedWacker.blend` — [Preview](Models/Previews/02_TheWeedWacker_Preview.png) *(Rigged & Animated: 10 clips)*
- [x] **03. The Mulch-Spitter** *(Ranged / Area Denial)* — `Models/03_TheMulchSpitter.blend` — [Preview](Models/Previews/03_TheMulchSpitter_Preview.png) *(Rigged & Animated: 10 clips)*
- [x] **04. The Scrap-Isopod** *(Armored Roller / Ricochet)* — `Models/04_TheScrapIsopod.blend` — [Preview](Models/Previews/04_TheScrapIsopod_Preview.png) *(Rigged & Animated: 10 clips)*
- [x] **05. The Care-Pod** *(Overgrown Hopper / Unstable Turret)* — `Models/05_TheCarePod.blend` — [Preview](Models/Previews/05_TheCarePod_Preview.png) *(Rigged & Animated: 9 clips)*
- [x] **B1. The Harvester** *(Floor 1 Boss — Furnace-Mech)* — `Models/B1_TheHarvester.blend` — [Preview](Models/Previews/B1_TheHarvester_Preview.png) *(Rigged & Animated: 12 boss clips — Floor 1 100% Complete!)*

### Floor 2: Hydroponics & Extraction Labs (Mid-Floors)
- [x] **06. The Pruner** *(Assassin / Dasher)* — `Models/06_ThePruner.blend` — [Preview](Models/Previews/06_ThePruner_Preview.png) *(Rigged & Animated: 10 clips — glTF-ready PBR)*
- [x] **07. The Sap-Siphon** *(Support / Buffer)* — `Models/07_TheSapSiphon.blend` — [Preview](Models/Previews/07_TheSapSiphon_Preview.png) *(Rigged & Animated: 9 clips — glTF-ready PBR)*
- [x] **08. The Bark-Golem** *(Heavy / Tank — Robot-Plant Hybrid)* — `Models/08_TheBarkGolem.blend` — [Preview](Models/Previews/08_TheBarkGolem_Preview.png) *(Rigged & Animated: 11 clips — glTF-ready PBR)*
- [x] **09. The Vial-Hauler** *(Ranged Lobber / Hazard Spawner)* — `Models/09_TheVialHauler.blend` — [Preview](Models/Previews/09_TheVialHauler_Preview.png) *(Rigged & Animated: 10 clips — glTF-ready PBR)*
- [x] **10. The Pitcher-Mortar** *(Area Denial / Bio-Artillery)* — `Models/10_ThePitcherMortar.blend` — [Preview](Models/Previews/10_ThePitcherMortar_Preview.png) *(Rigged & Animated: 9 clips — glTF-ready PBR)*
- [x] **11. The Brood-Hopper** *(Spawner / Bio-Mech Leaper)* — `Models/11_TheBroodHopper.blend` — [Preview](Models/Previews/11_TheBroodHopper_Preview.png) *(Rigged & Animated: 10 clips — glTF-ready PBR)*
- [x] **12. The Glasswing Skimmer** *(Fast Aerial Strafer)* — `Models/12_TheGlasswingSkimmer.blend` — [Preview](Models/Previews/12_TheGlasswingSkimmer_Preview.png) *(Rigged & Animated: 9 clips — glTF-ready PBR)*
- [x] **B2. The Conduit-Centipede** *(Floor 2 Boss — Multi-Segment Spine)* — `Models/B2_TheConduitCentipede.blend` — [Preview](Models/Previews/B2_TheConduitCentipede_Preview.png) *(Rigged & Animated: 12 boss clips — Floor 2 100% Complete!)*

### Floor 3: The Sovereign Conservatory (Upper Bio-Core)
- [x] **13. The Lotus-Tender** *(Elite Healer / Solar Buffer)* — `ClaudeModels/13_TheLotusTender_Claude.blend` (in game; older version `Models/13_TheLotusTender.blend`) — [Preview](Models/Previews/13_TheLotusTender_Preview.png) *(Rigged & Animated: 9 clips — glTF-ready PBR)*
- [x] **14. The Bio-Vat Sentinel** *(Beam Turret / Breakable Tank)* — `ClaudeModels/14_TheBioVatSentinel_Claude.blend` (in game; older version `Models/14_TheBioVatSentinel.blend`) — [Preview](Models/Previews/14_TheBioVatSentinel_Preview.png) *(Rigged & Animated: 9 clips — glTF-ready PBR)*
- [x] **15. The Prism-Scarab** *(Reflective Tank / Beam-Splitter)* — `ClaudeModels/15_ThePrismScarab_Claude.blend` (in game; older version `Models/15_ThePrismScarab.blend`) — [Preview](Models/Previews/15_ThePrismScarab_Preview.png) *(Rigged & Animated: 9 clips — glTF-ready PBR)*
- [ ] **16. The Canopy-Crawler** *(Mobile Bunker / Terrain Walker)* — `Models/16_TheCanopyCrawler.blend`
- [ ] **17. The Shear-Stag** *(Floor 2–3 Elite Duelist)* — `Models/17_TheShearStag.blend`
- [ ] **18. The Maw-Weaver** *(Feral Bio-Hybrid Assassin / Elite)* — `Models/18_TheMawWeaver.blend`
- [x] **B3. The Sovereign Glasshouse** *(Floor 3 Boss — Apex Bio-Core)* — `ClaudeModels/B3_TheSovereignGlasshouse_Claude.blend` + its flytrap `ClaudeModels/B3T_SovereignTendril_Claude.blend`

---

## Standard 3D Asset Conventions
- **Scale:** 1 Blender Unit = 1 meter (Human/Mid-character reference height ≈ 1.5–1.7m; Swarm fodder ≈ 0.55–0.75m; Heavies ≈ 2.0–2.4m; Bosses ≈ 3.2–4.5m).
- **Orientation:** Front faces `-Y`, Up is `+Z`, feet/treads/wheels sit cleanly on `Z = 0`.
- **Hierarchy:** Root Empty `EnemyName_Root` with organized sub-parts (`Chassis`, `Jaw_Upper`, `Jaw_Lower`, `Wheels`, `Vines`, `Optics`, etc.) so rigging and animation are effortless.
- **Materials:** Named `Mat_<Enemy>_<Part>` using the exact hex colors from [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md), with procedural subtle weathering/roughness variation and crisp readability from an isometric camera.
