# Forest Return — VFX & Game Juice Guide

> **Focus:** Making the Tank's dash (`Root-Step`) and heavy hammer attacks (`Combo 1–3`, `Timber-Breaker`, `Seismic Root-Slam`) feel weighty, visceral, and unmistakably strong — inspired by *Hades*, *Curse of the Dead Gods*, and *Hell Clock*.  
> **Validated In:** Godot `4.7` (`floor1_boss_fight.tscn` headless run, exit code `0`).

---

## 1. The 6 Pillars of Heavy Melee & Dash "Juice"

An attack or dash feels "empty" when it only changes position and HP. Strong game feel stacks **6 synchronized feedback channels** inside a `35–160ms` window:

1. **Anticipation (Wind-Up):** Pulling the maul back and compressing the Tank's stance tells the player *mass is gathering* before release.
2. **Squash & Stretch:** Subtle brief deformation on launch/impact (tall/narrow on dash, wide/flat on overhead slam) fools the eye into sensing momentum and weight.
3. **Hit-Stop (Freeze Frames):** Freezing `Engine.time_scale` for `35–85ms` on impact simulates bone/stone/metal resistance. Never exceed `140–160ms` or combat feels laggy.
4. **Trauma-Based Camera Shake + Directional Punch + FOV Kick:** Using `FastNoiseLite` scaled by `trauma²` makes heavy slams hit dramatically harder than light swings without looking like random jitter. Micro-FOV kicks (`-2°` to `-3.8°` on slams, `+2.4°` on dash) sell kinetic energy.
5. **Spatial VFX Readability:** Swing arcs, floor shockwave rings, vertical impact pillars, dash afterimages, and erupting root spikes instantly communicate **hitbox shape, range, and element** — using our strict **Player Palette** (`#E8A848` Heartwood Gold, `#66FFF0` Spirit-Cyan, `#4DFF33` Living-Sap Emerald) so player VFX never clash with enemy danger telegraphs (`#FF2A5F` Crimson, `#FF4D00` Furnace, `#AEE81E` Acid).
6. **Audio / Foley Layering:** Half of perceived weight comes from sound (low-end sub-thud + transient stone/metal crunch + swoosh tail).

---

## 2. What Is Already Implemented in Godot

The following scripts are live and attached directly inside `player_tank.tscn`, meaning **every combat arena, boss fight, and test scene automatically has them**:

- **[`isometric_follow_camera.gd`](forest-return/scripts/camera/isometric_follow_camera.gd)**
  - Added `add_trauma(amount)`, `punch(direction, strength)`, and `fov_kick(delta_fov)`.
  - Uses `FastNoiseLite` + **squared trauma (`trauma * trauma`)**.
  - Compensates for `Engine.time_scale` so shake & punches remain crisp **during** hit-stop freeze frames.
  - Auto-registers in group `&"main_camera"`.
- **[`combat_juice_controller.gd`](forest-return/scripts/vfx/combat_juice_controller.gd)**
  - Automatically connects to `PlayerTank`'s existing signals: `combat_vfx_event`, `hit_stop_requested`, and `charge_progress_changed`.
  - GL-Compatibility safe procedural 3D VFX (no external textures/shaders needed yet):

| Player Event | VFX Spawned | Squash & Stretch | Camera Juice | Hit-Stop |
| :--- | :--- | :--- | :--- | :--- |
| **`root_step_dash`** (`Space`) | Emerald sap launch ring (`#4DFF33`) + backward spark burst + **3 ghostly dash afterimages** | `(0.84, 1.18, 1.22)` | Trauma `0.18` · Forward punch `0.22` · FOV `+2.4°` | — |
| **`combo_swing_active`** (`Hit 1 / Hit 2`) | Alternating **Heartwood Gold (`#E8A848`) crescent swing arc** (`165°` tapered strip) + amber sparks | `(1.12, 0.90, 1.08)` | Trauma `0.16` · Punch `0.15` · FOV `-0.6°` | — |
| **`combo_swing_active`** (`Uppercut`) | **Spirit-Cyan (`#66FFF0`) rising arc** + gold sparks | `(0.86, 1.22, 0.86)` | Trauma `0.28` · Punch `0.22` · FOV `-1.0°` | — |
| **`combo_swing_active`** (`Hit 3 Earthshatter`) | Dual **Emerald + Gold shockwave rings** (`3.0m`) + flying bark & sap debris | `(1.24, 0.72, 1.24)` | Trauma `0.55` · Punch `0.35` · FOV `-2.2°` | Via `HitData` |
| **`charge_progress_changed`** (`Hold RMB`) | Live pulsing **Spirit-Cyan ground ring** scaling `0.6 → 1.85m`, flashes `#FFFFFF` at `100%` | — | — | — |
| **`timber_breaker_impact`** (`Release RMB`) | Huge cyan + emerald dual rings (`3.6–5.5m` scaled by charge) + **vertical cyan impact pillar** + bark/cyan debris | `(1.30, 0.66, 1.30)` | Trauma `0.55–0.85` · Punch `0.45` · FOV `-1.8° to -3.4°` | `55–85ms` |
| **`seismic_root_slam_shockwave`** (`Q / E`) | 360° dual shockwaves (`4.2m`) + **10 erupting bark/emerald root spikes** bursting upward & retracting | `(1.34, 0.62, 1.34)` | Trauma `0.90` · Down punch `0.50` · FOV `-3.8°` | `75ms` |
| **`maul_impact`** (Hit connects) | Stark white flash ring + directional amber/white sparks (scales with `LIGHT` / `MID` / `HEAVY`) | — | Trauma `0.18 / 0.30 / 0.52` · FOV `-0.4° to -1.2°` | From `HitData` |
| **`super_armor_absorb`** | Chest-level cyan shield ring flash | — | — | — |

### Tuning Knobs (In Godot Inspector on `PlayerTank/CombatJuiceController`)
- `enable_hit_stop` (`bool`)
- `enable_camera_shake` (`bool`)
- `enable_squash_stretch` (`bool`)
- `hit_stop_time_scale` (`float`, default `0.03`)

On `IsometricCamera`:
- `shake_decay` (`2.4`)
- `max_shake_offset` (`(0.65, 0.45, 0.65)`)
- `max_shake_roll_deg` (`1.6`)
- `punch_return_speed` (`16.0`) / `fov_return_speed` (`14.0`)

---

## 3. Next Steps That Need Artist / Audio Assets (Not Auto-Generated)

These remaining layers will elevate the game from "punchy prototype" to *Hades* / *Curse of the Dead Gods* indie-hit quality:

### A. Layered Audio / Foley SFX (Highest ROI!)
Add an `AudioStreamPlayer3D` bank triggered by the same `combat_vfx_event` signal. For the **complete character-by-character SFX list, AI generation prompts, and Godot 4 bus architecture**, see **[MasterAudioAndSFXBible.md](MasterAudioAndSFXBible.md)**:

| Move | Layer 1 (Transient) | Layer 2 (Body / Weight) | Layer 3 (Signature Tail) |
| :--- | :--- | :--- | :--- |
| **Root-Step Dash** | Crisp dry-leaf crunch | Low air-whoosh (`120–240 Hz`) | Faint wood-creak snap |
| **Combo 1 & 2** | Heavy air whistle | Low wooden swoosh (`80–160 Hz`) | Metal spark clang on hit |
| **Combo 3 Earthshatter** | Stone-on-iron crack | **Sub-bass boom (`45–90 Hz`)** | Tumbling pebbles |
| **Timber-Breaker Charge** | Rising harmonic drone | Tightening wood groan | Crisp crystal chime at `100%` |
| **Timber-Breaker Slam** | Huge thunderous crack | Deep sub-drop + glass shatter | Resonant spirit-cyan hum |
| **Seismic Root-Slam** | Earth rupture crunch | Massive bass impact | Creaking roots erupting |

*Tip:* Randomize `pitch_scale` between `0.92–1.08` on every swing and hit so repeated combos never sound robotic.

### B. Hand-Painted Inked Swing Smear Textures & Custom Shader
Replace the procedural solid-color strip in `_spawn_swing_arc()` with a **UV-scrolling painted smear texture** (`res://assets/vfx/maul_smear.png`) featuring:
- Bold `#141210` ink outer edges (matching `EnemyArtAndCombatBible.md`).
- Brush-stroke streaked gradient from `#FFFFFF` leading edge → `#E8A848` gold → `#4DFF33` emerald tail.
- A lightweight Godot `CanvasItem` / `spatial` dissolve shader scrolling a noise mask along `UV.x` over `0.18s`.

### C. Persistent Ground Crack Decals
For `Earthshatter`, `Timber-Breaker`, and `Seismic Root-Slam`, spawn a flat ground quad (or Godot `Decal` node) with an **inked radial crack texture** that glows briefly with `#4DFF33` / `#66FFF0` sap and fades out smoothly over `5–8 seconds`.

### D. Controller Rumble (`Input.start_joy_vibration`)
Pair every big moment with short haptics (easy to wire inside `CombatJuiceController._on_vfx_event`):
- **Dash:** `weak = 0.2, strong = 0.0, duration = 0.08`
- **Combo 1/2 hit:** `weak = 0.35, strong = 0.15, duration = 0.09`
- **Earthshatter / Heavy hit:** `weak = 0.6, strong = 0.85, duration = 0.16`
- **Seismic Root-Slam:** `weak = 0.7, strong = 1.0, duration = 0.22`

### E. Animation Timing & Anticipation Check
Test `Player_Tank_WithMaul.glb` in `combat_playground.tscn` and tune the `.tres` files in `resources/player/tank/`:
- **Rule of thumb for heavy weapons:** Spend ~`30–35%` of total duration on wind-up, `10–15%` on active hitbox frames, and `50–55%` on follow-through (with the **dash-cancel window** opening right after the hit lands so skilled players feel responsive!).
- **Dash responsiveness:** If `Root-Step` still feels too short or sluggish, bump `dash_speed` up slightly while shortening `dash_duration` and keeping `dash_end_brake_friction` crisp so it snaps into place instead of drifting.

### F. Accessibility Toggle
Connect your future Settings menu's **"Screen Shake Intensity"** slider (`0%–100%`) to `IsometricFollowCamera.max_shake_offset` / `CombatJuiceController.enable_camera_shake` and add a toggle for hit-flash intensity.

### G. Recommended Free / Open Tools
- **SFX Prototyping:** *jsfxr / ChipTone* (quick punchy transients), *Audacity* (layering & pitch/sub-bass boost), *Freesound.org* (CC0 stone, wood, metal foley).
- **Smear / Crack Textures:** *Krita* (free brush engine for crisp inked smears) or *Blender* (bake radial crack/shockwave planes).
- **Godot Addons:** Check Godot Asset Library for `Decal` pool managers and stylized shader packs tailored to `GL Compatibility`.
