# Forest Return — 3D Artist Skill Test & Art Direction Brief
## Asset: Enemy 04 — *The Scrap-Isopod* *(Armored Roller / Ricochet)*

> **Project:** *Forest Return* — 3D Isometric Action Roguelite  
> **Engine & Target Platforms:** Godot `4.7.2` (GL Compatibility, glTF 2.0 PBR) — Desktop & Android  
> **Visual Pillar:** **Dystopic Solarpunk — "Overgrown Inked Industrial"**  
> **Location in Game:** Floor 1 — *The Trashbin* (Lower Scrapyards & Compactors)

---

## 1. Test Objective

This brief is a standalone **3D character modeling & texturing skill test** for *Forest Return*. Your goal is to model, unwrap, and texture a game-ready 3D asset of **Enemy 04: The Scrap-Isopod** that fits seamlessly into our stylized isometric world.

We are evaluating:
1. **Isometric Silhouette & Readability** — Does it read clearly in under 0.2 seconds from a pulled-back top-down/isometric camera?
2. **Style Translation** — Can you translate a real-world biological reference (a segmented pill bug) into our **"Overgrown Inked Industrial"** stylized scrap-metal aesthetic?
3. **Mechanical Function & Curlability** — Are the segmented armor plates and tucked legs designed so the creature can believably fold into a tight armored sphere without ugly clipping?
4. **Material Storytelling & Color Discipline** — Tactile contrast between matte weathered scrap, metallic beveled edges, dusty joints, and hot emissive warning seams.
5. **Game-Ready Technical Hygiene** — Clean topology, efficient UVs, sensible polycount for Desktop + Android, and clean glTF/Godot PBR setup.

*(Note: Rigging and animation are **not required** for this modeling test unless you wish to include a quick curled pose check, but the mesh **must be built rig-ready** for the articulation described in Section 5.)*

---

## 2. Project Art Direction: "Overgrown Inked Industrial"

*Forest Return* takes place inside a decaying industrial megastructure where nature is trapped inside and weaponized by heavy machinery. Our visual pillars blend the crisp readability of *Hades*, the high-contrast mood and telegraphs of *Curse of the Dead Gods*, and the bold inked silhouettes of *Hell Clock*.

### Core Style Rules
- **Bold Inked Industrial Feel:** Stylized, chunky hard-surface proportions with crisp dark-ink crevices (`#141210` to `#1B1E1A`). Avoid razor-sharp 90° CAD edges—use generous stylized bevels (`0.03m–0.05m` equivalent) and slightly exaggerated rivets, seams, and plate overlaps so edges catch light at isometric distance.
- **High-Readability Silhouette over Micro-Noise:** Because the camera is isometric and combat gets chaotic, **large-to-medium shape hierarchy** matters far more than tiny surface scratches. Keep surface wear intentional (chipped paint, rust pooling in joints, pale scuffed plate edges) rather than noisy photoreal grunge.
- **Environment Contrast (Floor 1 — *The Trashbin*):** Floor 1 arenas are dark, dusty, and low-saturation—weathered olive-sepia concrete (`#35332A` / `#24211C`), dark rust iron (`#4A352C`), and muted oil grime. The Scrap-Isopod's **matte plum-charcoal shell** with **pale silver-violet beveled edges** and **fiery orange warning seams** is specifically designed to pop against these muddy olive-brown floors.
- **No "Hub Warmth":** Warm lantern amber (`#E89B3C`) and cozy wood tones belong strictly to our safe Hub. Keep this enemy's industrial metals cool-plum/charcoal and reserve high-saturation orange (`#FF6B2B`) strictly for its mechanical warning seams and optic slit.

---

## 3. Character Design: *The Scrap-Isopod*

### Gameplay Role & Personality
The Scrap-Isopod is an **Armored Roller / Ricochet** enemy—a compact, heavy, mechanical pill bug built from riveted scrap plates.
- **Uncurled:** Skitters rapidly across the floor on 10 short mechanical legs to close distance. Vulnerable to normal hits.
- **Curled & Rolling:** Tucks its legs underneath and folds its 7 dorsal plates into a **tight, spiked armored sphere**. Glowing orange warning seams flare between the locked plates as it revs in place like a tire, then launches at high speed—**deflecting light frontal attacks** and **ricocheting twice off arena walls** like a pinball.
- **Dizzy / Exposed:** After its second wall bounce (or when cracked by a Heavy hammer strike), it flips open onto its side/back for 1.5 seconds, **exposing its soft olive-ochre underbelly** as a clear punish window.

### Anatomy & Silhouette Breakdown
- **Overall Form:** Low, wide, heavily segmented bug-bot. From an isometric top-down view, it should read immediately as a **layered armored pill-shape** when uncurled and a **tight, ridged metallic sphere** when curled.
- **Segmented Carapace (7 Plates):** Overlapping dorsal armor plates running from head to tail (`Seg_00_Head` through `Seg_06_Tail`). Each plate should overlap the next cleanly like real isopod tergites—crafted from hammered, slightly mismatched scrap metal with subtle rivets, welded seams, or small blunt dorsal ridges/studs (not overly thin spikes that alias at distance).
- **Beveled Plate Edges:** The lip/rim of each overlapping plate has a distinct **pale silver-violet metallic bevel** (`#9E93A6`) that catches top-down light and visually separates every segment from the isometric camera.
- **Head & Face (`Seg_00_Head`):** Rounded, armored hood plate with a recessed horizontal **warning optic slit** (`#FF6B2B`) and **two short segmented mechanical antennae** extending forward.
- **Legs (10 Total — 5 Pairs):** Clusters of short, sturdy, articulated **olive-ochre mechanical legs** (`Leg_01..05_L/R`) tucked underneath the carapace—tapered metal struts/claws that look snappy when skittering and tuck cleanly inside the shell when curled.
- **Soft Underbelly:** **Must be modeled cleanly** (not left open or flat). Ribbed/plated olive-ochre mechanical belly housing hydraulics/cables so it looks clearly vulnerable when flipped upside-down during its dizzy punish state and death animation.
- **Warning Seam Channels:** Recessed inner channels/grooves tucked just under the lip of each overlapping plate where the `#FF6B2B` emissive glow shines through when curling and revving.

### Visual Reference Notes
- **Primary Biological Reference:** `EnemiesReference/2ff9028e2c9c767b030baeb79dcbcf54.jpg` *(Segmented plum-charcoal pill bugs—both uncurled and rolled into a tight sphere)*.
  - *What to capture:* The rhythmic overlapping carapace plates, the plum-charcoal shell sheen with pale silvery-violet plate rims, the dense cluster of short olive-ochre legs tucked underneath, and the remarkably tight interlocking sphere silhouette when curled.
  - *How to stylize it:* Translate the organic chitin into **bolted, weathered scrap-metal plates** with chunky stylized bevels, subtle weld marks/rivets, and glowing industrial warning seams between segments.
- **World Tone Anchors (if provided):**
  - `EnemiesReference/Imagem do ChatGPT 19 de dez. de 2026, 13_11_11.png` — Overall *Forest Return* mood, hazy industrial atmosphere, and chunky stylized robot proportions.
  - `EnemiesReference/802bedc245fdc25c919c939ee81572a9.jpg` — Inked outline weight and stylized hard-surface readability.

---

## 4. Color Palette & Material Guide

Use the following exact color targets as your base albedo/emissive anchors (subtle value variation, edge wear, and AO/grime darkening in crevices are encouraged):

| Role | Material Description | Hex Code | Roughness / Metallic Feel |
| :--- | :--- | :---: | :--- |
| **Primary Shell** | Matte Plum-Charcoal Chitin / Painted Scrap | `#4A3B47` | Semi-matte painted/oxidized metal (`Roughness ~0.55–0.70`, `Metallic ~0.25–0.45`) with subtle hammered wear |
| **Plate Edges & Rivets** | Pale Silver-Violet Scuffed Metal Bevels | `#9E93A6` | Brighter worn metal rims (`Roughness ~0.35–0.45`, `Metallic ~0.70–0.85`) to define segment silhouettes from above |
| **Legs & Soft Underbelly** | Olive-Ochre Mechanical Struts & Belly | `#736E38` | Dusty industrial olive-ochre (`Roughness ~0.60–0.75`, `Metallic ~0.20–0.35`), slightly darker grime at joints |
| **Warning Seams & Optic** | Emissive Warning Glow (between plates & visor) | `#FF6B2B` | Emissive (`Emission Strength` driven in-engine; visible in crevices/seams and optic slit) |
| **Crevices / Ink Accents** | Deep Ink / Oil Grime in Panel Gaps | `#141210` | High roughness (`~0.85–0.95`), non-metallic dark AO/ink darkening along deep seams |

> **Readability Check:** View your model from a **45°–55° isometric angle** against a dark olive-brown floor (`#35332A`). The 7 overlapping plate edges (`#9E93A6`), the plum-charcoal mass (`#4A3B47`), and the orange seam accents (`#FF6B2B`) must read distinctly without turning into a dark muddy blob.

---

## 5. Rig-Readiness & Mechanical Articulation

In-game, the Scrap-Isopod performs 10 animations (`Idle`, `Move_Skitter`, `Curl_Enter`, `Roll_ChargeWindup`, `Roll_AttackLoop`, `Roll_WallBounce`, `Roll_Deflect`, `Uncurl_DizzyLoop`, `Hit_React`, `Death`). Even if you are only delivering the static model, **please design the geometry to support these deformations cleanly**:

- **7 Independent / Overlapping Dorsal Segments:**
  - `Seg_00_Head` (front hood + antennae + optic)
  - `Seg_01`, `Seg_02`, `Body_Center` (mid-back), `Seg_04`, `Seg_05`
  - `Seg_06_Tail` (rear cap)
  - Each segment must have clean overlapping "under-lip" geometry so no gaps or hollow holes appear when the spine curls into a full 360° sphere.
- **10 Articulated Legs (`Leg_01_L/R` through `Leg_05_L/R`):**
  - Attached cleanly to the lower chassis/underbelly with enough clearance to swing in a rapid wave (`Move_Skitter`) and fold inward flush beneath the belly during `Curl_Enter`.
- **Separate Emissive Seam Material / Mask:**
  - The `#FF6B2B` warning seams and optic slit should be driven by a dedicated Emission map (or separate material slot) so Godot can pulse and flare them during `Curl_Enter` and turn them off on `Death`.

---

## 6. Technical Specifications (Godot 4.7.2 — Desktop + Android)

| Spec | Requirement |
| :--- | :--- |
| **Unit Scale** | `1 Blender Unit = 1 meter` |
| **Target Dimensions** | Compact, low-slung enemy matching a **`0.48m` radius** collision sphere when curled (`~0.95m–1.05m` curled diameter). Uncurled: approx. **`1.15m–1.30m` long × `0.85m–0.95m` wide × `0.60m–0.75m` tall**. *(For scale: our Player Tank hero is `~2.2m` tall to antler tips.)* |
| **Orientation & Origin** | **Front faces `-Y`**, **Up is `+Z`** (standard Blender convention). Origin at `(0, 0, 0)` with feet resting cleanly on **`Z = 0`**. All transforms applied (`Location 0`, `Rotation 0`, `Scale 1`). |
| **Triangle Budget** | **3,500 – 7,500 tris** (optimized for Desktop + Android mobile GPUs; clean quad-dominant topology ready for deformation). |
| **UV & Texture Budget** | **1× Texture Set (`1024×1024` or `2048×2048` PNG)**, non-overlapping UVs (symmetrical UV mirroring on legs/bolts is welcome to maximize texel density). |
| **PBR Workflow (glTF 2.0)** | Standard Metallic-Roughness PBR: `BaseColor`, `Roughness`, `Metallic`, `Normal` (OpenGL `+Y`), `Emission` (and optional `AO`). Avoid Blender-only procedural nodes that do not bake/export to `.glb`. |
| **Naming Convention** | Root: `ScrapIsopod_Root` · Materials: `Mat_ScrapIsopod_<Part>` (or single atlas `Mat_ScrapIsopod_Main` + `Mat_ScrapIsopod_Emissive`). |
| **Ink Outline Support** | Keep normals clean and continuous on major shell forms (optional: include a preview with a subtle inverted-hull dark ink outline `#141210` if desired, but keep the main mesh clean and separate). |

---

## 7. Expected Deliverables

Please submit the following:
1. **3D Source & Export Files:**
   - Source file (`.blend` preferred, or `.fbx`) with organized hierarchy/collections.
   - Game-ready **`.glb` (glTF 2.0)** export with embedded or packed PBR textures, tested cleanly in a glTF viewer or Godot 4.
2. **Texture Maps:**
   - Exported PNG texture set (`BaseColor`, `Roughness`, `Metallic`, `Normal`, `Emission`).
3. **Presentation Renders (PNG):**
   - **Isometric Gameplay View** (45°–55° angle, zoomed out to approximate in-game scale on a dark muted olive-grey floor `#35332A`).
   - **3/4 Beauty Turnaround** (front 3/4, rear 3/4, side, and underside view showing the soft belly & legs).
   - **Wireframe Overlay** (showing topology flow and tri count).
   - **UV Layout Sheet** (showing packing efficiency).
   - *(Bonus / Highly Appreciated):* A quick **Curled Sphere Pose** render (even roughly posed) demonstrating how the 7 plates interlock into a ball and reveal the `#FF6B2B` warning seams.

---

## 8. Evaluation Criteria (Internal Rubric)

| Category | What We Look For |
| :--- | :--- |
| **Silhouette & Isometric Clarity** | Reads immediately as an armored pill-bug bot from top-down isometric distance; segments and bevels don't blur together. |
| **Style & Aesthetic Fit** | Captures *Overgrown Inked Industrial*—chunky stylized bevels, weathered scrap storytelling, and strong value contrast without noisy photoreal clutter. |
| **Mechanical Plausibility** | Overlapping plates, hinge clearance, leg placement, and modeled underbelly prove the asset can actually curl into a ball and flip over in-engine. |
| **Color & Material Execution** | Faithful to the plum-charcoal (`#4A3B47`), silver-violet (`#9E93A6`), olive-ochre (`#736E38`), and orange emissive (`#FF6B2B`) palette; clear roughness/metallic separation. |
| **Technical & Pipeline Quality** | Within tri budget, clean topology, efficient UVs, applied transforms, grounded at `Z = 0`, facing `-Y`, and clean `.glb` export. |
