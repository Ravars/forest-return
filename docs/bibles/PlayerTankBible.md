# Forest Return — Player Character Bible: The Tank ("Strong Form")

> **Character Role:** Playable Form #1 — **The Strong Form** (Heavy 2-Handed Hammer Bruiser / Armor-Breaker)  
> **3D Character Asset:** [Player_Tank_WithMaul.blend](Models/Player_Tank_WithMaul.blend) *(upgraded from [low_tank_animated.blend](Models/low_tank_animated.blend))*  
> **Preview Image:** [Player_Tank_WithMaul_Preview.png](Models/Previews/Player_Tank_WithMaul_Preview.png)  
> **Weapon Asset:** **The Rootbound Maul** *(Modeled & socketed to `TankRig → Weapon.R`)*  
> **Gameplay Inspiration:** *Hades* (Arthur Aspect / heavy cleave momentum), *Curse of the Dead Gods* (deliberate weight, stamina/commit windows, guard-breaking), *Hell Clock* (screen-shaking horde clears)  
> **Related Docs:** [ideia.md](ideia.md) | [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md) | [EnemyAnimationList.md](EnemyAnimationList.md)

---

## 1. Character Concept & Lore Identity

Born from the thickest heartwood of the **Last Tree**, the Tank is the heaviest and most resilient vessel the Tree can shape when reabsorbing your fallen body in the Trashbin. Where the **Fast** form darts between lasers and the **Mid** form adapts on the fly, the **Strong** form is an unstoppable force of nature — built to shatter enemy shields, crack pressurized glass terrariums in a single overhead slam, and sweep entire packs of scrap-drones across the room.

- **Progression Tie-Ins (`ideia.md`):**
  - **Blacksmith Rat (Weapon Upgrades):** Reinforces the **Rootbound Maul**'s stone caps, spiral carvings, and vine bindings (adding glowing sap veins or forged scrap-iron bands at higher tiers).
  - **Shaman Rat (Masks):** Swaps or empowers the Tank's carved wooden face mask, subtly altering eye glow color and unlocking passive combat boons.

---

## 2. Visual Direction, Silhouette & Color Palette

### 2.1 Character Silhouette & Materials ([low_tank_animated.blend](Models/low_tank_animated.blend))
- **Silhouette:** Broad, heroic V-tapered upper body with massive shoulders, crowned by wide **branching wooden antlers** that make the player unmistakably readable from an isometric top-down camera even inside chaotic swarms.
- **Asymmetric Armor Storytelling:**
  - **Carved Wooden Mask:** Plated bark face mask with **glowing chartreuse-yellow eyes (`#D9FF26`)**.
  - **Left Shoulder Pauldron & Right Bracer:** Thick carved warm-amber hardwood plates (`#A86228`) lashed on with knotted living green vines (`#3A6624`) — visually reinforcing the Tank's heavy diagonal 2-handed swing posture.
  - **Spirit-Rune Chest & Sap-Cracked Legs:** Bioluminescent **Spirit-Cyan runes (`#66FFF0`)** etched across the right chest/shoulder and glowing **Living-Sap Emerald cracks (`#4DFF33`)** pulsing along the dark bark shins — acts as an organic **charge/fury meter**!
  - **Bark Kilt & Moss Patches:** Overlapping carved wood slats belted with a thick knotted green vine rope, softened by patches of deep forest moss (`#3E5922`).

### 2.2 Master Color Palette (Player vs. Enemy Contrast)
To ensure the player NEVER blends into Floor 1's rust/ochre, Floor 2's slate/acid, or Floor 3's white/crimson:

| Element | Material / Role | Primary Hex | Shadow / Accent Hex | Visual Purpose |
| :--- | :--- | :--- | :--- | :--- |
| **Bark Skin (Torso/Arms)** | Sculpted Olive-Heartwood | `#7C7A3E` | `#4A4A24` | Grounded organic silhouette against dark industrial floors |
| **Carved Wood Armor** | Pauldron, Bracer, Kilt, Mask | `#A86228` | `#633514` | Warm amber-wood focal anchor matching the Rat Hub's warmth |
| **Antlers & Dark Bark** | Antler Crown & Lower Legs | `#6B4226` | `#3B2214` | High-contrast top-down crown silhouette |
| **Living Vines & Moss** | Belt, Bindings, Moss Patches | `#3A6624` | `#234015` | Ties character directly to the living forest theme |
| **Mask Eyes (Emissive)** | Focal Face Glow | `#D9FF26` | `#FFFFFF` | Instant facing direction read in isometric view |
| **Chest Spirit Runes** | Charge / Power Indicator | `#66FFF0` | `#00C8D4` | Pulses brighter as heavy attacks / specials charge! |
| **Leg Sap Cracks** | Grounding / Stomp Energy | `#4DFF33` | `#1EA81E` | Flares on dashes, heavy foot-plants, and seismic slams |

---

## 3. Weapon Design Spec: The Rootbound Maul *(2-Handed Great Hammer)*

> **Status:** Reference approved — ready to be modeled in Blender and socketed to `low_tank_animated.blend`.

### 3.1 Visual & 3D Modeling Breakdown
- **Overall Length:** `~1.65m–1.85m` (roughly equal to the Tank's height so its sweeping arcs look colossal from above).
- **Haft (Handle):** Gnarled, twisted dark-oak branch (`#5E3A1E`) flaring into a sturdy root-knuckle pommel at the base; wrapped tightly in spiraling olive-green vines (`#5C6E2E`) with 2–3 small bright sprouting leaves.
- **Hammerhead (Barrel Core):** Oversized, chunky octagonal/cylindrical carved hardwood drum (`#9C5B24`) featuring deep vertical wood-plank grooves and carved **spiral rune motifs** on the upper faces.
- **Stone Striking Caps:** Heavy, chiseled faceted grey granite slabs (`#8C8A82` / `#52504B`) protruding cleanly from both ends of the wooden barrel — delivers the tactile *CRUNCH* of stone-on-metal!
- **Vine Bindings & Central Boss:** Thick crossed olive vine-ropes lashing the head to the haft, framing a raised hexagonal **carved grey stone inset boss** on the side of the hammerhead.
- **Blacksmith Upgrade Visual Progression (Future Tiers):**
  - *Tier 1 (Base):* Raw wood, granite caps, green vines.
  - *Tier 2 (Reinforced):* Rat-forged iron bands & glowing emerald sap seeping between the stone cracks.
  - *Tier 3 (Awakened):* Spirit-Cyan runes (`#66FFF0`) etched into the granite striking faces that flare on every charged slam.

### 3.2 Rigging & Attachment Convention (`TankRig` Audit)
Verified directly from [low_tank_animated.blend](Models/low_tank_animated.blend) (`TankRig`, 22 bones, `0` unweighted vertices across all 25 meshes, scale `1.0`, facing `-Y`, height `2.21m` to antler tips):
- **Existing Bones (22):** `Root` (`deform=False`) → `Hips` → `Spine` → `Chest` → `Neck` → `Head`; `Clavicle.L/R` → `UpperArm.L/R` → `Forearm.L/R` → `Hand.L/R`; `Thigh.L/R` → `Shin.L/R` → `Foot.L/R` → `Toe.L/R`.
- **Existing NLA Actions (3):** `Idle` (`1–73`), `Walk` (`1–49`), `Attack` (`1–60`).
- **Recommended Rig Additions for 2-Handed Hammer Combat:**
  1. **`Weapon.R` Socket Bone** (`deform=False`, child of `Hand.R`): Clean attachment point for **The Rootbound Maul** and Blacksmith weapon tiers.
  2. **Simplified Fist-Grip Bones (`Fingers.L/R`, `Thumb.L/R`):** Only 4 bones needed so both hands curl firmly around the hammer haft instead of staying open/flat.
  3. **Optional `Grip_L` IK Target:** Parented to `Weapon.R` near the pommel so `Forearm.L` stays locked onto the handle during 2-handed swings.
  4. **Foot Grounding Check:** Current `Idle` pose dips `4.2 cm` below `Z = 0` (`min Z = -0.042m`) — lift `Hips` slightly so feet rest cleanly at `Z = 0.000`.

---

## 4. Combat Style & Gameplay Kit

### 4.1 Core Fantasy: "Weighty Momentum & Armor-Breaking"
The Tank feels **deliberate, heavy, and devastating**. Every swing has clear wind-up anticipation, generous cleave width, meaty hit-stop (45–80ms), and high **Stagger / Armor-Break** value.

- **Strengths:**
  - Huge 160°–180° horizontal cleaves that wipe entire packs of fodder (*The Compactor*, *Brood-Hopper* tadpoles).
  - Innate **Armor-Break & Glass-Shatter Bonus**: Charged heavies crack *Scrap-Isopod* shells mid-roll, shatter *Bark-Golem* wooden shields, and insta-break *Mulch-Spitter* / *Bio-Vat Sentinel* glass domes.
  - High base HP + brief **Super Armor (Hyper-Armor)** during the active slam frames of Charged Heavy & Special attacks.
- **Trade-offs (Balancing vs. Fast & Mid Forms):**
  - Slower swing startup and longer recovery frames — reckless spamming leaves you open to *The Pruner*'s X-dash or *The Weed-Wacker*'s charge.
  - Shorter, heavier dash (**Root-Step**) with slightly longer cooldown, encouraging smart positioning and dash-canceling recovery frames.

### 4.2 Full Moveset Breakdown

| Ability | Input | Mechanics & Feel | Visual & VFX Signature |
| :--- | :--- | :--- | :--- |
| **Combo Hit 1: Wide Cleave** | `LMB` (1) | Right-to-left 160° horizontal sweep. Fast enough to catch rushers, knocks light enemies sideways. | Warm amber-gold motion smear (`#E8A848`) + drifting leaf/bark specks |
| **Combo Hit 2: Reverse Backhand** | `LMB` (2) | Left-to-right upward diagonal return swing, pulling stragglers into front center. | Crisp amber-cyan dual smear + metallic spark burst on robot hits |
| **Combo Hit 3: Earthshatter Finisher** | `LMB` (3) | Heavy two-handed overhead slam straight down. High damage, high stagger, small forward cone shockwave. | **65ms hit-stop**, radial stone/earth dust ring + glowing emerald ground cracks (`#4DFF33`) |
| **Charged Heavy: Timber-Breaker** | `Hold RMB` | Plants wide stance, pulls Maul behind shoulder as chest Spirit-Runes glow bright cyan (`#66FFF0`). Release for a lunging crushing smash with **2× Armor/Glass Break** & heavy knockback! | Charging cyan-emerald rune surge up the arms into the Maul's granite caps; impact erupts in a cyan-emerald shockwave ring |
| **Dash: Root-Step** | `Space` | Short, forceful low shoulder-charge dash with i-frames. Can **dash-cancel** the end of Combo Hit 3 recovery. | Burst of emerald sap-sparks (`#4DFF33`) + kicking dirt/moss trail |
| **Dash-Attack: Ramming Uppercut** | `Space → LMB` | Swings the Maul upward out of a Root-Step, popping light enemies slightly off the ground. | Rising crescent cyan-amber arc |
| **Special: Seismic Root-Slam** | `Q / E` *(Cooldown)* | Leaps slightly and drives the Maul vertically into the floor, sending out a **360° ring of erupting wooden roots & shockwaves** that briefly **Stun / Root** nearby robots and reflect light projectiles! | Glowing `#66FFF0` + `#4DFF33` fissure web radiating outward + temporary wooden root spikes bursting from the floor |

### 4.3 Floor 1 Enemy Matchup Snapshot
- **vs. The Compactor:** Single Combo Hit 1 cleaves entire packs; Hit 3 sends them skidding in `Stagger_Knockback`.
- **vs. The Weed-Wacker:** Bait wall-crash with *Root-Step*, then punish the 2.5s stun window with a fully charged *Timber-Breaker*.
- **vs. The Mulch-Spitter:** Close distance with *Root-Step* and shatter its glass terrarium dome in one heavy hit.
- **vs. The Scrap-Isopod:** *Timber-Breaker* cracks its curled armored sphere mid-roll, flipping it straight into `Uncurl_DizzyLoop`!
- **vs. B1. The Harvester:** Super-armor through Phase 2's furnace vacuum pull while landing massive overhead slams on its open furnace core.

---

## 5. VFX & Combat Feedback Guidelines (Player Readability)

To prevent player VFX from clashing with enemy danger telegraphs (`#FF2A5F` Crimson / `#FF4D00` Furnace / `#AEE81E` Acid):
1. **Player Swing Arcs:** Always use **Warm Heartwood Gold (`#E8A848`)** for normal swings, shifting to **Spirit-Cyan (`#66FFF0`) + Living Emerald (`#4DFF33`)** for Charged Heavies and Specials.
2. **Dynamic Rune Charge Feedback:** Drive the emission strength of the Tank's chest runes (`#66FFF0`) and leg cracks (`#4DFF33`) directly from Charge % (`1.0 → 6.0` at full charge + a crisp white-cyan ring flash on the hammerhead when max charge is reached!).
3. **Hit-Stop & Micro-Shake:**
   - Hit 1 & 2: `35ms` hit-stop, subtle camera nudge.
   - Hit 3 & Charged Heavy: `65–80ms` hit-stop, crisp directional camera punch, flying wood/stone chips + metallic robot sparks.

---

## 6. Complete Tank Character Animation Production List

> **Target Frame Rate:** 24–30 fps authoring (60 fps engine interpolation)  
> **Status:** ✅ **16 Core Gameplay Animations authored & saved** as named Actions (`Tank_*`) + NLA tracks in [Player_Tank_WithMaul.blend](Models/Player_Tank_WithMaul.blend) using a 2-bone `TwoHand_Grip_IK` constraint (`Forearm.L → Grip_L`) so both hands stay locked on **The Rootbound Maul**! *(Your 3 original `Idle`, `Walk`, `Attack` tracks are also preserved.)*

### A. Locomotion & Stance (5 Clips)
| # | Animation Name | Loop | Duration | Motion & Weight Notes | VFX / Audio Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Tank_Idle_Combat` | Yes | 1.8s | Wide grounded stance; Maul held diagonally across body in both hands (or resting heavy across right shoulder), rhythmic heavy chest breathing. | Soft creaking wood + subtle rune pulse |
| 2 | `Tank_Idle_Hub` | Yes | 2.4s | Relaxed stance for the Rat Society hub; Maul planted vertically on the ground with both hands resting atop the pommel, gentle head glance. | Warm lantern-lit calm |
| 3 | `Tank_Move_Run` | Yes | 0.75s | Heavy, purposeful forward lean; Maul carried low to the right side in two hands, thick stomping stride with strong shoulder sway. | Heavy wooden footsteps + tiny moss specks |
| 4 | `Tank_Dash_RootStep` | No | 0.28s | Low, explosive shoulder-first lunge forward; Maul trails behind hip, legs push hard off the floor. | Emerald sap-spark burst (`#4DFF33`) + dust streak |
| 5 | `Tank_Dash_Recover` | No | 0.22s | Quick heavy foot-plant skid back into `Idle_Combat` (interruptible into attacks). | Floor skid dust |

### B. Primary 3-Hit Hammer Combo (6 Clips — Active + Recovery/Cancel Windows)
| # | Animation Name | Loop | Duration | Motion & Weight Notes | VFX / Audio Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 6 | `Tank_Combo1_Cleave` | No | 0.55s | **0.18s windup → 0.12s active → 0.25s follow-through:** Big right-to-left horizontal sweep twisting hips & shoulders fully; Maul follows through to left side. | Warm amber swing ribbon (`#E8A848`) + heavy whoosh |
| 7 | `Tank_Combo2_Reverse` | No | 0.55s | **0.16s windup → 0.12s active → 0.27s follow-through:** Chains seamlessly from left side; powerful left-to-right upward diagonal backhand sweep. | Dual amber-cyan ribbon + spark impact |
| 8 | `Tank_Combo3_Earthshatter` | No | 0.85s | **0.28s windup → 0.14s active → 0.43s recovery:** Hoists Maul high overhead with both arms, steps forward, and slams it straight into the floor with massive body weight! | **65ms hit-stop**, stone dust ring, `#4DFF33` ground cracks |
| 9 | `Tank_DashAttack_Uppercut` | No | 0.50s | Flows directly from `RootStep`; scoops the Maul from low ground height in a rising vertical uppercut arc. | Rising cyan-amber crescent |
| 10 | `Tank_Combo_Recovery` | No | 0.35s | Heavy heaving lift pulling the Maul back up off the floor into `Idle_Combat` if the player doesn't chain the next hit. | Heavy wood-groan lift |

### C. Charged Heavy & Special Abilities (6 Clips)
| # | Animation Name | Loop | Duration | Motion & Weight Notes | VFX / Audio Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 11 | `Tank_Heavy_ChargeStart` | No | 0.30s | Plants boots wide, twists torso right, drawing the Maul far back behind the right shoulder. | Charging hum + chest runes brighten |
| 12 | `Tank_Heavy_ChargeLoop` | Yes | 0.60s | Coiled, trembling muscular tension holding the heavy Maul back; antlers tilt low, eyes locked forward. | Pulsing `#66FFF0` rune glow + max-charge ring ping |
| 13 | `Tank_Heavy_ReleaseSlam` | No | 0.75s | Explosive forward lunge step + devastating two-handed crushing smash (highest Armor-Break & Glass-Shatter impact!). | **80ms hit-stop**, cyan-emerald shockwave ring, heavy camera shake |
| 14 | `Tank_Special_Windup` | No | 0.35s | Grips Maul vertically in front of chest, crouches deep, then hops slightly upward lifting the hammer high. | Rising `#66FFF0` + `#4DFF33` energy gather |
| 15 | `Tank_Special_RootSlam` | No | 0.65s | Drives the flat stone face of the Maul straight down between both feet, unleashing a 360° seismic root shockwave! | Radial fissure web + erupting wooden root spikes |
| 16 | `Tank_Special_Recover` | No | 0.35s | Wrestles the Maul free from the cracked floor back into combat stance. | Falling pebbles |

### D. Reactions, Rebirth & Interaction (6 Clips)
| # | Animation Name | Loop | Duration | Motion & Weight Notes | VFX / Audio Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 17 | `Tank_Hit_Light` | No | 0.22s | Quick stoic flinch (additive upper-body stagger; Tank barely budges). | Brief hit flash + flying bark chips |
| 18 | `Tank_Hit_Heavy` | No | 0.45s | Skids backward a half-step, bracing the Maul diagonally across chest to absorb a boss hit. | Heavy slide dust + spark |
| 19 | `Tank_Death_Collapse` | No | 0.95s | Drops to one knee planting the Maul upright as support, eyes & chest runes dim, then slumps forward dissolving into roots/leaves (ready to be thrown to the Trashbin & reabsorbed by the Last Tree!). | Fading cyan runes + drifting leaves |
| 20 | `Tank_Rebirth_Rise` | No | 1.40s | **Run Start (Last Tree):** Rises powerfully up out of tangled roots at the base of the Tree, eyes ignite `#D9FF26`, hoists the Maul onto his shoulder ready to ascend! | Swirling emerald leaves + glowing rune ignition |
| 21 | `Tank_Interact_FreePlant` | No | 1.10s | Plants Maul beside him, kneels respectfully, and reaches out with his glowing rune-etched hand to release a trapped Floor Plant! | Warm golden-emerald liberation burst |
| 22 | `Tank_Interact_TradeMask` | No | 0.90s | Holds a newly acquired Shaman Mask up to his face (or nods firmly to the Blacksmith Rat) when upgrading in the hub. | Warm lantern shimmer |
