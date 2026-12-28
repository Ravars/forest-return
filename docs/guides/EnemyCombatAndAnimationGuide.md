# Forest Return — Enemy Combat & Animation Deep-Dive Guide

> **Sources of Truth:** [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md) & [EnemyAnimationList.md](EnemyAnimationList.md)  
> **Scope:** All 6 created Floor 1 characters (`01` through `05` + Floor 1 Boss `B1`), covering **59 total animation clips**.  
> **Combat Pillars:** *Hades* (fast readability & target priority), *Curse of the Dead Gods* (deliberate telegraphs & punish windows), *Hell Clock* (bold silhouettes & chaotic crowd clarity).

---

## 1. Shared Combat-Animation Architecture

In *Forest Return*, animations are not cosmetic wrappers placed on top of AI timers—**the animation state machine *is* the combat readability contract**. Because the camera is isometric and encounters can become crowded, every enemy attack pattern is divided into three unmistakable animation phases:

1. **Anticipation (Telegraph):** Exaggerated silhouette wind-up (squashing, pulling back, inflating, revving) synchronized with a universal VFX color cue and audio tell. Enemy aiming/tracking generally locks near the end of this clip so skilled players can commit to a dodge.
2. **Active (Execution):** Snappy, high-velocity commitment where hitboxes turn on. Most enemies have **hyper-armor** or **uninterruptible commitment** during active frames unless hit by a specific counter (such as **Strong** form's heavy armor-break).
3. **Recovery / Punish:** Clear physical settle, recoil, overheat, or dizziness where hitboxes turn off and the enemy is maximally vulnerable.

### 1.1 Universal Combat Rules Across All Created Characters
- **Authoring & Interpolation:** Authored at 24–30 fps for snappy keyframe poses (smears/holds on anticipation and impact) and interpolated to 60 fps in-engine.
- **Additive Hit Feedback (Shader-Driven):** Every successful player hit triggers a **1-frame `#FFFFFF` solid flash**, a **1-frame `#FF9E2C` rim flash**, and **35–60ms hit-stop** on heavy impacts—handled in the shader/engine rather than baked into animation keyframes.
- **Movement Authority:**
  - *Code-Driven Velocity (In-Place Clips):* `Idle`, `Move_*`, `Charge_Run`, `Roll_AttackLoop`, `Hop_AirLoop`, and `P2_VacuumPull_Loop` keep the root in place so roguelite pathfinding, knockback, and arena bounds stay responsive.
  - *Impulse / Curve-Driven Clips:* `Attack_LeapBite`, `WallCrash_Impact`, `Roll_WallBounce`, and `Stagger_Knockback` pair animation curves with burst velocity impulses.
- **Universal VFX Color Contract:**
  - `#FF9E2C` + `#FFFFFF` = Melee Telegraph / Impact
  - `#FF2A5F` = Unblockable / Heavy Slam / Danger Zone
  - `#AEE81E` = Ranged / Toxic / Slowing Hazard
  - `#FF4D00` / `#FFF07C` = Thermal / Vacuum / Burn
  - `#FFE14D` + `#40C4FF` = Stun / Short-Circuit / Armor Break
- **Player Form Matchup Triad:**
  - **Fast Form:** High mobility and dash chaining; excels at weaving through synchronized wind-ups, diving backliners, and punishing short recovery windows.
  - **Mid Form:** Balanced spacing, poke, and counter-combos; excels at baiting charges, kiting, and punishing mid-length recoveries.
  - **Strong Form:** Heavy cleave, knockback, and poise/armor break; excels at wiping swarms, shattering glass domes/shells, and forcing stagger states (`Stagger_Knockback`, `DomeBreak_Stagger`, `Stagger_Overheat`).

---

## 2. `01` — The Compactor *(Swarm / Fodder)*

- **Model & Rig:** [01_TheCompactor.blend](Models/01_TheCompactor.blend) — `Compactor_Armature` (`Root`, `Chassis`, `Jaw_Upper`, `Jaw_Lower`, `Wheel_L`, `Wheel_R`, `Rear_Wheel`)
- **Total Animations:** 8 Clips (`Compactor_*`)
- **Combat Identity:** Low-HP, pack-hunting trash-drone (spawns in groups of 4–6). Individually weak, dangerous only when it swarms the player's blind spots or traps them inside another enemy's hazard. Teaches **pack telegraph reading**, **crowd cleave**, and **knockback physics**.

### 2.1 Animation-Driven Combat State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Move_Roll : Player detected / pack aggro
    Move_Roll --> Attack_Telegraph : Within leap range
    Attack_Telegraph --> Attack_LeapBite : 0.40s wind-up complete
    Attack_LeapBite --> Attack_Recovery : Lands after lunge
    Attack_Recovery --> Move_Roll : 0.30s settle complete

    Idle --> Hit_React : Light/Mid hit
    Move_Roll --> Hit_React : Light/Mid hit
    Attack_Recovery --> Hit_React : Light/Mid hit
    Hit_React --> Move_Roll : 0.20s recoil ends

    Idle --> Stagger_Knockback : Strong heavy hit
    Move_Roll --> Stagger_Knockback : Strong heavy hit
    Attack_Telegraph --> Stagger_Knockback : Interrupted by heavy hit
    Stagger_Knockback --> Move_Roll : 0.45s slide ends

    Idle --> Death : HP <= 0
    Move_Roll --> Death : HP <= 0
    Hit_React --> Death : HP <= 0
    Stagger_Knockback --> Death : HP <= 0
    Attack_Recovery --> Death : HP <= 0
```

### 2.2 Attack Pattern Breakdown: *Synchronized Pack Leap-Bite*

The Compactor has one primary offensive loop, designed to be ultra-readable even when 5 of them attack within half a second of each other:

1. **Approach (`Move_Roll` — 0.60s loop):**
   - *Visual Motion:* `Wheel_L_Pivot` and `Wheel_R_Pivot` spin rapidly while the boxy `Chassis` rocks side-to-side like a clunky wind-up toy and the jaws bounce loosely.
   - *Gameplay Connection:* Because it rolls on wheels with gear-clicking audio and floor dust puffs, players can immediately distinguish approaching fodder from slower heavy units. Pack AI staggers approach angles so Compactors fan around the player rather than stacking on a single pixel.
2. **Anticipation (`Attack_Telegraph` — 0.40s):**
   - *Visual Motion:* The `Chassis` squashes and leans back onto `Rear_Wheel`, loading like a coiled spring, while `JawUpper_Pivot` snaps wide open to `-48°`—converting its boxy profile into a sharp, unmistakable **open-mouthed triangle** from the isometric camera.
   - *Gameplay Connection:* At frame 1, the amber optic (`#FF9E2C`) flares and a small orange ground-lunge chevron projects toward the player. Tracking locks at ~0.25s, followed by a crisp **2-frame `#FFFFFF` tooth flash** right before launch. This 0.40s window is tight enough to demand reaction, yet fair enough to dash through cleanly.
3. **Active (`Attack_LeapBite` — 0.35s):**
   - *Visual Motion:* Curve-driven forward lunge off the ground; mid-air at peak arc, `JawUpper_Pivot` clamps violently shut (`+2°`) with a metallic *CRUNCH* and a short blurred dust-streak trail, then bounces on landing.
   - *Gameplay Connection:* The melee bite hitbox is only active during the mid-air clamp window (~0.08s–0.22s of the clip). Because the impulse carries the Compactor forward in a straight line, any lateral or through-dash leaves the Compactor biting empty air behind the player.
4. **Recovery (`Attack_Recovery` — 0.30s):**
   - *Visual Motion:* The chassis settles on its wheels after the landing bounce and reopens `JawUpper_Pivot` to its neutral snarl (`-28°`).
   - *Gameplay Connection:* Zero mobility and zero armor for 0.30s—a clean counter-slash window before the Compactor resumes `Move_Roll`.

### 2.3 Reactions, Poise & Death Storytelling
- **Light/Mid Interruption (`Hit_React` — 0.20s):** Snappy backward tilt on the wheel axle with jaws popping open and a loose spark. Interrupts `Idle`, `Move_Roll`, and `Attack_Recovery`, allowing **Fast** and **Mid** combos to juggle-lock a Compactor before it can start `Attack_Telegraph`.
- **Heavy Knockback (`Stagger_Knockback` — 0.45s):** Triggered by **Strong** form's heavy strikes (or high-knockback hits). The Compactor locks its wheels, slides backward spraying floor-scrape sparks, tips onto `Rear_Wheel`, and slams back down. Crucially, this **cancels `Attack_Telegraph`** and physically clears space around the player.
- **Mechanical Death (`Death` — 0.65s):** Violent short-circuit spasm; `JawUpper_Pivot` flops limp and unhinged to one side, wheels pop outward, and the chassis collapses flat in a burst of 3–4 spinning bolts, dark oil-smoke (`#1E1D1B`), and dry leaf flakes (pure scrap robot with dead vines jammed in its teeth—no glowing liberation spores).

### 2.4 Player Form Counterplay
- **Fast Form:** Wait for a pack's overlapping `Attack_Telegraph` white tooth flashes, dash *through* the entire pack as `Attack_LeapBite` launches, then turn and shred them during `Attack_Recovery`.
- **Mid Form:** Use sweeping mid-range combos during `Move_Roll` to trigger `Hit_React` chains before the pack can enter `Attack_Telegraph`.
- **Strong Form:** One wide heavy arc catches 3–5 Compactors simultaneously, either triggering `Stagger_Knockback` to scatter them into walls/hazards or sending them straight into `Death`.

### 2.5 Animation-to-Combat Reference Table

| Animation | Duration | Combat Role | Movement | Hitbox / Poise | Interruptible? | Transitions To |
| :--- | :-: | :--- | :--- | :--- | :-: | :--- |
| `Idle` | 1.20s (Loop) | Patrol / Ready | In-place | None | Yes (Any) | `Move_Roll`, `Hit_React`, `Stagger_Knockback`, `Death` |
| `Move_Roll` | 0.60s (Loop) | Pack Pursuit | Code-driven | None | Yes (Any) | `Attack_Telegraph`, `Hit_React`, `Stagger_Knockback`, `Death` |
| `Attack_Telegraph` | 0.40s | Leap Anticipation | Locked (squat) | None (Lock @ 0.25s) | Heavy only (`Stagger_Knockback`) | `Attack_LeapBite`, `Stagger_Knockback` |
| `Attack_LeapBite` | 0.35s | Active Lunge Bite | Impulse curve | Active mid-air clamp | No (unless lethal) | `Attack_Recovery`, `Death` |
| `Attack_Recovery` | 0.30s | Post-Leap Settle | Decel to 0 | None (Punish) | Yes (Any) | `Move_Roll`, `Hit_React`, `Stagger_Knockback`, `Death` |
| `Hit_React` | 0.20s | Light Flinch | Small knockback | None | Yes (Refresh/Death) | `Move_Roll`, `Death` |
| `Stagger_Knockback` | 0.45s | Heavy Displacement | Impulse slide | None (Vulnerable) | Death only | `Move_Roll`, `Death` |
| `Death` | 0.65s | Scrap Destruction | Ragdoll/settle | None | Terminal | — |

---

### 2.6 Gameplay & VFX Overhaul *(as implemented; replaces the numbers above where they differ)*

- **Pack turns:** at most two Compactors attack at once, starting at least 0.3 s apart. The others circle at 4.4 m with their jaws on the player.
- **Missed bite:** if the leap hits nothing, the jaws stay planted in the floor for 0.95 s and it takes ×1.3 damage. A bite that lands keeps the normal 0.30 s recovery.
- **Bowling:** a heavy hit turns it into a projectile. Sliding into another enemy deals 10 damage (other Compactors go flying too); hitting a wall costs it 10 health and 0.8 s of stun. Knocking it into a crusher pit still destroys it.
- **Scrap Feast:** a destroyed Compactor leaves scrap for 9 s. A packmate within 7 m rolls over and eats it in 1.35 s; any hit spoils the meal.
- **Crammed:** after eating it is 30% bigger with 56 health, keeps its distance and uses **Scrap Spit** instead of biting: three lobbed cubes, landing discs shown 1.3 s ahead, 11 damage at most once per volley. Then it shrinks back.
- **Crammed burst:** killed while crammed, it deals 24 damage to enemies within 2.6 m, never to the player, and leaves no scrap.
- **VFX:** all drawn by `compactor_vfx.gd`; tuning lives in `compactor_pack.tres` and `compactor_leap_bite.tres`.

---

## 3. `02` — The Weed-Wacker *(Melee Rusher)*

- **Model & Rig:** [02_TheWeedWacker.blend](Models/02_TheWeedWacker.blend) — `WeedWacker_Armature` (`Root`, `Pelvis`, `Leg_L`, `Shin_L`, `Leg_R`, `Shin_R`, `Torso`, `Head`, `Coolant_Jug`, `Arm_L`, `Arm_R`, `Saw_Blade`)
- **Total Animations:** 10 Clips (`WeedWacker_*`)
- **Combat Identity:** Relentless straight-line juggernaut. Teaches **arena geometry awareness** and **bait-and-punish positioning**: fighting it head-on is suicidal, while luring its unstoppable charge into a wall or pillar opens a massive 2.5-second punish window.

### 3.1 Animation-Driven Combat State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Move_Walk : Aggro / spacing
    Move_Walk --> Charge_Windup : Line-of-sight & charge cooldown ready
    Charge_Windup --> Charge_Run : 0.75s rev complete (direction locked)

    Charge_Run --> Charge_Brake : Max distance reached (open space)
    Charge_Run --> WallCrash_Impact : Collides with wall or pillar

    Charge_Brake --> Move_Walk : 0.45s skid ends

    WallCrash_Impact --> WallCrash_StunLoop : 0.30s impact ends
    WallCrash_StunLoop --> WallCrash_Recover : 2.50s total stun elapsed
    WallCrash_Recover --> Move_Walk : 0.40s recovery ends

    Idle --> Death : HP <= 0
    Move_Walk --> Death : HP <= 0
    Charge_Run --> Death : HP <= 0
    WallCrash_StunLoop --> Death : HP <= 0
```

*(Note: `Hit_React` plays as an **additive upper-torso flinch** over `Idle` and `Move_Walk`, and is completely ignored during unstoppable `Charge_Run`.)*

### 3.2 Attack Pattern Breakdown: *The Unstoppable Saw-Charge & Wall-Crash Loop*

The Weed-Wacker's entire combat identity revolves around a **branching outcome** at the end of its charge—either a short safe stop (`Charge_Brake`) if the player dodges into open space, or a catastrophic self-stun (`WallCrash_Impact` → `WallCrash_StunLoop` → `WallCrash_Recover`) if the player baits it into a wall:

1. **Positioning (`Move_Walk` — 0.90s loop):**
   - *Visual Motion:* Heavy, stomping asymmetric gait leaning slightly left to counterbalance the massive right saw-arm (`Arm_R` + `Saw_Blade`), while `Coolant_Jug` jiggles on its head with each metallic footstep.
   - *Gameplay Connection:* Moves slower than the player so you can intentionally position yourself with a wall or pillar at your back before it triggers its charge.
2. **Anticipation (`Charge_Windup` — 0.75s):**
   - *Visual Motion:* Plants boots wide, hunches `Torso_Pivot` low, pulls `ArmR_Pivot` far back, and accelerates `SawBlade_Pivot` from a sputtering idle spin into a blinding white-orange motion-blur disc.
   - *Gameplay Connection:* Fires a fountain of `#FFB347` sparks, a loud saw-revving audio cue, and a **crisp red-orange straight floor rail decal** showing the exact charge corridor. The Weed-Wacker tracks the player for the first ~0.50s, then **hard-locks its heading** for the final 0.25s—giving the player a decisive window to step aside without the rail snapping onto them.
3. **Active (`Charge_Run` — 0.35s loop):**
   - *Visual Motion:* Full-speed forward-leaning sprint with `ArmR_Pivot` thrust straight ahead like a battering ram and `SawBlade_Pivot` spinning at max RPM, streaming orange sparks and shredded floor debris.
   - *Gameplay Connection:* **Unstoppable hyper-armor** (`Hit_React` is suppressed; light/mid attacks cannot stop it). Continuous high-damage hitbox in front of the sawblade. Code-driven linear velocity continues until either max charge distance is reached or its forward collider hits solid arena geometry.
4. **Outcome A — Missed Bait (`Charge_Brake` — 0.45s):**
   - *Visual Motion:* Heels dig in, torso leans backward skidding to a halt with floor skid sparks as the sawblade decelerates.
   - *Gameplay Connection:* Short 0.45s recovery—enough for 1–2 quick pokes, then it immediately resumes `Move_Walk`. This rewards *smart* dodging (toward walls) over *lazy* dodging (into open floor).
5. **Outcome B — Successful Wall Bait (`WallCrash_Impact` 0.30s → `WallCrash_StunLoop` 1.00s loop [2.50s total] → `WallCrash_Recover` 0.40s):**
   - *Visual Motion:*
     - `WallCrash_Impact` (0.30s): Slams face-first into the wall; torso snaps violently backward and `Coolant_Jug` jolts hard as its glass cracks open, splashing cyan coolant (`#4AC8D9`) with a screen micro-shake and spark burst.
     - `WallCrash_StunLoop` (1.00s loop, held for 2.50s total): Wobbles dizzily in place, head drooping, saw-arm hanging limp and smoking while `#40C4FF` blue-yellow short-circuit arcs dance across its frame.
     - `WallCrash_Recover` (0.40s): Violently shakes its head to clear circuits and hoists `Arm_R` back up with an engine restart sputter.
   - *Gameplay Connection:* This 3-clip sequence is the core payoff of the enemy. During `WallCrash_StunLoop`, the Weed-Wacker takes full unobstructed combo damage (and optionally bonus vulnerability damage from cracked coolant), while `WallCrash_Recover` gives a clear 0.40s warning to disengage before it threatens again.

### 3.3 Reactions & Death Storytelling
- **Additive Flinch (`Hit_React` — 0.22s):** Plays only on the upper torso during `Idle`/`Move_Walk` so it never breaks the Weed-Wacker's heavy marching cadence—reinforcing its stubborn, relentless feel.
- **Death (`Death` — 0.90s):** Sawblade snaps to a halt (or pops loose) with a bright spark, knees buckle, and the bot topples forward onto its rusted apron as its head coolant jug shatters and drains into a blue coolant puddle mixed with oil smoke.

### 3.4 Player Form Counterplay
- **Fast Form:** Stand near a pillar during `Charge_Windup`, dash perpendicularly during the final 0.25s lock window, then unleash rapid backstabs during `WallCrash_StunLoop`.
- **Mid Form:** Ideal matchup—use pokes during `Move_Walk`, bait `Charge_Run` into a wall, and unload a full counter-combo during the 2.50s `WallCrash_StunLoop`, stepping back as `WallCrash_Recover` plays.
- **Strong Form:** Avoid trading into `Charge_Run` (you will lose the trade against its sawblade hyper-armor). Bait the wall crash first, then charge your slowest, highest-damage heavy finishers safely inside `WallCrash_StunLoop`.

### 3.5 Animation-to-Combat Reference Table

| Animation | Duration | Combat Role | Movement | Hitbox / Poise | Interruptible? | Transitions To |
| :--- | :-: | :--- | :--- | :--- | :-: | :--- |
| `Idle` | 1.50s (Loop) | Ready / Scan | In-place | None | Additive `Hit_React` | `Move_Walk`, `Charge_Windup`, `Death` |
| `Move_Walk` | 0.90s (Loop) | Heavy Stalking | Code-driven | None | Additive `Hit_React` | `Charge_Windup`, `Death` |
| `Charge_Windup` | 0.75s | Charge Telegraph | Locked | None (Lock @ 0.50s) | No (Poise) | `Charge_Run`, `Death` |
| `Charge_Run` | 0.35s (Loop) | Active Ram Charge | Code-driven (Fast) | Active Front Saw + Hyper-Armor | No (Ignores `Hit_React`) | `Charge_Brake`, `WallCrash_Impact`, `Death` |
| `Charge_Brake` | 0.45s | Open-Floor Recovery | Decel skid | None (Short punish) | Additive `Hit_React` | `Move_Walk`, `Death` |
| `WallCrash_Impact` | 0.30s | Wall Collision Entry | Impulse recoil | None (Stun entry) | No (Transitions to stun) | `WallCrash_StunLoop`, `Death` |
| `WallCrash_StunLoop` | 1.00s (2.5s) | Major Punish Window | Locked | None (Exposed) | Death only | `WallCrash_Recover`, `Death` |
| `WallCrash_Recover` | 0.40s | Reset Warning | Locked | None | Death only | `Move_Walk`, `Death` |
| `Hit_React` | 0.22s | Additive Flinch | Overlay | None | — | Blends over `Idle`/`Move_Walk` |
| `Death` | 0.90s | Scrap Collapse | In-place | None | Terminal | — |

### 3.6 Gameplay & VFX Rework *(as implemented; replaces the text above where they differ)*

- **True lane:** the floor lane ends where the charge will really stop. Crates and barrels do not shorten it, because the charge breaks them.
- **Mowing:** the charge throws other enemies aside (10 damage) and shreds Compactor scrap into shrapnel (8 damage, enemies only).
- **Steering:** the player's hits bend a running charge towards where they push: light 9°, mid 16°, heavy 38°. After 18° in total the charge turns gold and belongs to the player: it cannot hurt them, does 26 to enemies, runs 5 m further, costs it 15 on a wall, and a crusher pit destroys it.
- **Saw wedged:** a wall or pillar still stuns it for 2.5 s. A trash cube or dumpster wedges the blade for 1.6 s (1.35x damage), then it rips free with a Saw Spin.
- **Saw Spin (`Spin_Windup` → `Spin_Attack`):** also its answer within 2.4 m, at most once between charges. 0.65 s warning disc, 14 damage in 2.7 m, throws its friends too. A heavy hit during the warning stuns it for 1.3 s.
- **Turns:** two Weed-Wackers never start charging within 1.1 s of each other.
- **VFX:** all in `weed_wacker_vfx.gd`; tuning in `weed_wacker_charge.tres`. Reuses the existing ten clips.

---

## 4. `03` — The Mulch-Spitter *(Ranged / Area Denial)*

- **Model & Rig:** [03_TheMulchSpitter.blend](Models/03_TheMulchSpitter.blend) — `MulchSpitter_Armature` (`Root`, `Body`, `Dome`, `Moss_Core`, `Arm_L`, `Arm_R`, `Sludge_Glob`)
- **Total Animations:** 10 Clips (`MulchSpitter_*`)
- **Combat Identity:** Backline zoner that shrinks the playable arena with slowing acid-moss puddles (`#7EA83B`). Features *Forest Return*'s signature **50% HP Glass-Break State Change**, physically degrading its mobility from smooth aerial kiting (`Move_Glide` / `Move_Retreat`) into a desperate grounded hobble (`Move_GroundedHobble`).

### 4.1 Animation-Driven Combat State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle_Hover
    Idle_Hover --> Move_Glide : Reposition to optimal range
    Idle_Hover --> Move_Retreat : Player closes distance (HP > 50%)
    Move_Glide --> Attack_Windup : In range & cooldown ready
    Move_Retreat --> Attack_Windup : Reached safe distance

    Attack_Windup --> Attack_Lob : 0.65s wind-up complete
    Attack_Lob --> Attack_Reload : 0.35s throw complete
    Attack_Reload --> Move_Glide : HP > 50%
    Attack_Reload --> Move_GroundedHobble : HP <= 50% (Dome broken)

    Idle_Hover --> DomeBreak_Stagger : Crosses 50% HP (1st time)
    Move_Glide --> DomeBreak_Stagger : Crosses 50% HP (1st time)
    Move_Retreat --> DomeBreak_Stagger : Crosses 50% HP (1st time)
    Attack_Windup --> DomeBreak_Stagger : Crosses 50% HP (cancels shot!)

    DomeBreak_Stagger --> Move_GroundedHobble : 0.55s crash stagger ends
    Move_GroundedHobble --> Attack_Windup : In range & cooldown ready

    Idle_Hover --> Hit_React : Non-break hit
    Move_Glide --> Hit_React : Non-break hit
    Move_GroundedHobble --> Hit_React : Non-break hit
    Hit_React --> Move_Glide : HP > 50%
    Hit_React --> Move_GroundedHobble : HP <= 50%

    Move_GroundedHobble --> Death : HP <= 0
    Hit_React --> Death : HP <= 0
    Attack_Reload --> Death : HP <= 0
```

### 4.2 Attack Pattern Breakdown: *Catapult Acid-Sludge Lob & Arena Zoning*

1. **Aerial Kiting (`Idle_Hover` 1.60s / `Move_Glide` 0.80s / `Move_Retreat` 0.70s):**
   - *Visual Motion:* Smooth sine-wave hover (`±0.06m`) on `Body_Pivot` with a faint cyan thruster hum underneath. `Move_Glide` pitches forward `12–15°` with coil arms trailing; `Move_Retreat` pitches backward `10°` while keeping its cyan LED face locked onto the player.
   - *Gameplay Connection:* Visually communicates *intent*—when you see the barrel pitch backward (`Move_Retreat`), you know it is trying to pull you across existing acid puddles rather than immediately firing.
2. **Anticipation (`Attack_Windup` — 0.65s):**
   - *Visual Motion:* `Body_Pivot` lifts slightly higher; `ArmR_Pivot` swings the scoop far back like a catapult; the cyan LED face (`#45D9FF`) flickers aggressive red (`#FF3B30`); `Sludge_Glob` swells inside the scoop while the glass dome glows bright chartreuse (`#B8E827`).
   - *Gameplay Connection:* Spawns a **dashed circular landing reticle** at the player's predicted position. Because the lob is predictive, changing movement direction *after* the reticle locks (around 0.45s into `Attack_Windup`) guarantees the puddle lands harmlessly off-line.
3. **Active (`Attack_Lob` — 0.35s):**
   - *Visual Motion:* Snappy forward whip of `ArmR_Pivot` hurling the arcing sludge glob, with a slight backward recoil on `Body_Pivot` and a wet splat launch SFX.
   - *Gameplay Connection:* Spawns the arcing projectile at peak arm extension (~0.15s). On floor impact, it splatters into a glossy, bubbling acid-moss puddle (`#7EA83B` with dark `#2A3314` ink border) that applies **Slow** (viscous green strands clinging to the player's feet)—making other enemies' telegraphs far deadlier if you get caught inside.
4. **Recovery (`Attack_Reload` — 0.45s):**
   - *Visual Motion:* `ArmL_Pivot` reaches up to the dome rim to scoop/reform a fresh `Sludge_Glob` into `Arm_R` with a bubbling audio cue.
   - *Gameplay Connection:* Stationary 0.45s vulnerability window where the Mulch-Spitter cannot retreat—ideal for closing the gap before it kites away again.

### 4.3 The 50% HP Glass-Break State Change
- **State Trigger (`DomeBreak_Stagger` — 0.55s):** The moment the Mulch-Spitter drops to ≤50% HP (or takes a Heavy dome-shattering strike from **Strong** form), `MulchSpitter_GlassDome` shatters into bright white-tinted glass triangles and spills its moss core. `Body_Pivot` violently recoils and drops from hover height down to ground level (`Z ≈ 0.35m`) with thruster sparks. **This immediately interrupts `Attack_Windup`**, cancelling any queued sludge shot.
- **Degraded Locomotion (`Move_GroundedHobble` — 0.85s loop):** Replaces `Move_Glide` and `Move_Retreat` for the rest of its life. Its thruster sputters sparks as it hops/wobbles awkwardly along the floor using its coil arms for balance, moving significantly slower and dropping tiny harmless moss flecks. It can no longer kite effectively, turning a slippery backliner into an easy finish.

### 4.4 Reactions & Botanical Liberation Death
- **Buoy Recoil (`Hit_React` — 0.22s):** Knocked backward like a floating buoy with an LED flicker, oscillating quickly back upright.
- **Botanical Liberation (`Death` — 0.80s):** Thruster cuts out; the barrel spins `180°` and crashes onto the floor with a metallic bounce as the LED screen dies—and **glowing green moss-spores drift upward** out of the broken dome, visually celebrating the freed plant hybrid.

### 4.5 Player Form Counterplay
- **Fast Form:** Ignore frontline Compactors momentarily, dash past `Attack_Lob`'s predicted reticle, and burst the Mulch-Spitter down to 50% HP to force `DomeBreak_Stagger`—eliminating its kiting before puddles cover the room.
- **Mid Form:** Bait `Attack_Windup` by moving one direction until the dashed reticle locks, dodge the opposite way, and punish `Attack_Reload` with ranged/mid-reach attacks.
- **Strong Form:** A single heavy dash-attack or cleave often crosses the 50% HP threshold immediately, snapping it straight into `DomeBreak_Stagger` so its `Move_GroundedHobble` can never escape your follow-up finisher.

### 4.6 Animation-to-Combat Reference Table

| Animation | Duration | Combat Role | Movement | Hitbox / Poise | Interruptible? | Transitions To |
| :--- | :-: | :--- | :--- | :--- | :-: | :--- |
| `Idle_Hover` | 1.60s (Loop) | Aerial Ready | In-place (Hover) | None | Yes | `Move_Glide`, `Move_Retreat`, `Attack_Windup`, `DomeBreak_Stagger` |
| `Move_Glide` | 0.80s (Loop) | Reposition (HP > 50%) | Code-driven (Hover) | None | Yes | `Attack_Windup`, `Move_Retreat`, `DomeBreak_Stagger` |
| `Move_Retreat` | 0.70s (Loop) | Kiting Away (HP > 50%) | Code-driven (Back) | None | Yes | `Attack_Windup`, `DomeBreak_Stagger`, `Hit_React` |
| `Attack_Windup` | 0.65s | Lob Anticipation | Hover hold | None (Reticle locks) | `DomeBreak_Stagger` / Heavy | `Attack_Lob`, `DomeBreak_Stagger` |
| `Attack_Lob` | 0.35s | Active Projectile Throw | Recoil in-place | Spawns Acid Glob | `DomeBreak_Stagger` / Death | `Attack_Reload`, `DomeBreak_Stagger`, `Death` |
| `Attack_Reload` | 0.45s | Post-Throw Recovery | Stationary | None (Punish) | Yes | `Move_Glide`, `Move_GroundedHobble`, `Hit_React`, `Death` |
| `DomeBreak_Stagger` | 0.55s | 50% HP Glass-Break | Drops to `Z ≈ 0.35m` | None (Staggered) | Death only | `Move_GroundedHobble`, `Death` |
| `Move_GroundedHobble` | 0.85s (Loop) | Degraded Move (≤50%) | Code-driven (Slow) | None | Yes | `Attack_Windup`, `Hit_React`, `Death` |
| `Hit_React` | 0.22s | Buoy Knockback | Small impulse | None | Yes | `Move_Glide` / `Move_GroundedHobble`, `Death` |
| `Death` | 0.80s | Hybrid Liberation | Crash bounce | None | Terminal | — |

### 4.7 Gameplay & VFX Overhaul *(as implemented; replaces the numbers above where they differ)*

- **Return to sender:** any player hit on the glob in flight (now 0.9 s), or a reflecting Special, sends it back to its thrower. It deals 22 damage, breaks the dome and leaves a **gold puddle** that slows enemies and takes 4 health every 0.75 s; the player can stand in it.
- **Sludge and other enemies (`SludgeCarrier`):** an Isopod rolling through a puddle drips a trail of five small ones. A Weed-Wacker that charged through one cannot brake: it skids on, and a wall in the way counts as a wall crash.
- **Broken dome (`Panic_Splash`):** it stops lobbing from afar, limps at the player leaking a trail, and within 4.5 m flings three small globs (9 damage each, all returnable), then gasps for 0.8 s.
- **Shared aim:** a spitter never lobs where another glob or puddle already is; it aims 3.2 m to the side, blocking the player's way out.
- **Floor markers:** the landing disc now stays until the glob lands and fills up exactly on impact.
- **VFX:** `mulch_spitter_vfx.gd` for the body; globs and puddles draw themselves. Tuning lives in `mulch_spitter_lob.tres`.

---

## 5. `04` — The Scrap-Isopod *(Armored Roller / Ricochet)*

- **Model & Rig:** [04_TheScrapIsopod.blend](Models/04_TheScrapIsopod.blend) — `ScrapIsopod_Armature` (`Root`, `Body_Center`, `Seg_02`, `Seg_01`, `Seg_00_Head`, `Seg_04`, `Seg_05`, `Seg_06_Tail`, `Leg_01..05_L/R`)
- **Total Animations:** 10 Clips (`ScrapIsopod_*`)
- **Combat Identity:** Armored pinball hazard that **deflects light frontal damage** while rolled up. Teaches players to respect **armor states**, read **ricochet angles** off arena walls, and exploit either **Strong** form's shell-cracking poise break or the 1.50-second `Uncurl_DizzyLoop` punish window after its second wall bounce.

### 5.1 Animation-Driven Combat State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Move_Skitter : Player detected
    Move_Skitter --> Curl_Enter : Attack range & cooldown ready
    Curl_Enter --> Roll_ChargeWindup : 0.45s lock into sphere
    Roll_ChargeWindup --> Roll_AttackLoop : 0.35s rev complete (launch!)

    Roll_AttackLoop --> Roll_Deflect : Light frontal hit (returns to Roll_AttackLoop)
    Roll_Deflect --> Roll_AttackLoop : 0.20s clang jolt ends

    Roll_AttackLoop --> Roll_WallBounce : Wall hit #1 (ricochets)
    Roll_WallBounce --> Roll_AttackLoop : 0.25s rebound (bounce count < 2)

    Roll_AttackLoop --> Uncurl_DizzyLoop : Wall hit #2 OR Strong heavy crack!
    Uncurl_DizzyLoop --> Move_Skitter : 1.50s dizzy window ends

    Idle --> Hit_React : Uncurled hit
    Move_Skitter --> Hit_React : Uncurled hit
    Hit_React --> Move_Skitter : 0.22s flinch ends

    Uncurl_DizzyLoop --> Death : HP <= 0
    Move_Skitter --> Death : HP <= 0
    Hit_React --> Death : HP <= 0
```

### 5.2 Attack Pattern Breakdown: *Armored Curl, Pinball Ricochet & Forced Flip*

Unlike the Weed-Wacker (which stops on its first wall crash), the Scrap-Isopod turns arena walls into **pinball bumpers**, bouncing twice before dizziness forces its soft underbelly open:

1. **Unarmored Approach (`Idle` 1.30s / `Move_Skitter` 0.55s loop):**
   - *Visual Motion:* In `Idle`, `Seg_01..05` rise and fall in a subtle dorsal arch while antennae twitch and the optic slit pulses faintly. In `Move_Skitter`, all 10 olive-ochre legs (`Leg_01..05_L/R`) fire in a rapid phase-offset wave with a slight side-to-side body wiggle, metallic leg taps, and tiny dust puffs.
   - *Gameplay Connection:* While uncurled, the Scrap-Isopod has **no frontal deflection**—taking normal damage and flinching into `Hit_React`. However, it quickly transitions into its curl once inside mid-range.
2. **Armor Lock & Rev (`Curl_Enter` 0.45s → `Roll_ChargeWindup` 0.35s):**
   - *Visual Motion:*
     - `Curl_Enter` (0.45s): All 10 legs tuck tightly underneath as `Seg_00_Head` through `Seg_06_Tail` fold inward into a compact plum-charcoal sphere (`#4A3B47`) with pale silver-violet beveled edges (`#9E93A6`). A loud mechanical locking *CLACK* sounds as the **warning seams flare bright `#FF6B2B`** between the plates.
     - `Roll_ChargeWindup` (0.35s): The locked sphere spins rapidly in place like a revving tire, vibrating and kicking up radial floor dust with a rising revving whine.
   - *Gameplay Connection:* This two-stage anticipation (`0.45s + 0.35s = 0.80s` total) separates *armor activation* from *launch timing*. Armor deflection activates the instant `Curl_Enter` finishes locking; direction tracks during `Curl_Enter` and locks during `Roll_ChargeWindup`.
3. **Active Pinball Roll (`Roll_AttackLoop` 0.30s loop + `Roll_Deflect` 0.20s + `Roll_WallBounce` 0.25s):**
   - *Visual Motion:*
     - `Roll_AttackLoop` (0.30s loop): Continuous high-speed `360°` forward spin wrapped in a white-violet motion-blur ring, grinding sparks off the floor.
     - `Roll_Deflect` (0.20s): If the player strikes the rolling sphere with light/mid frontal attacks, the sphere plays a tiny stutter-jolt with a crisp metallic **silver-white `#E6F0FF` clang spark**—signaling zero/chip damage and immediately resuming `Roll_AttackLoop`.
     - `Roll_WallBounce` (0.25s): On hitting a wall, the sphere compresses in a squash-and-stretch impact with a loud spark burst and screen micro-shake, then rebounds cleanly along the reflection vector.
   - *Gameplay Connection:* The Scrap-Isopod bounces off walls **twice**. Bounce #1 redirects it back across the arena (forcing the player to read the reflection angle instead of forgetting about it after dodging once). Bounce #2 breaks its momentum and forces it into `Uncurl_DizzyLoop`.
   - *Skill-Check Shortcut:* Landing a **Strong** form heavy strike mid-roll bypasses `Roll_Deflect`, cracking its shell posture and forcing an **immediate transition into `Uncurl_DizzyLoop`** without waiting for two wall bounces!
4. **Punish Window (`Uncurl_DizzyLoop` — 1.00s loop, held for 1.50s total):**
   - *Visual Motion:* Flips/opens onto its side or wobbly legs; armor segments spread apart exposing its soft olive underbelly, antennae drooping while dizzy short-circuit sparks pop around it.
   - *Gameplay Connection:* Full 1.50s of exposed, unarmored vulnerability (prime window for burst damage or critical hits) before it rights itself and resumes `Move_Skitter`.

### 5.3 Reactions & Mechanical Death
- **Defensive Bunch (`Hit_React` — 0.22s):** When struck uncurled, dorsal segments bunch up defensively and antennae snap back with a 1-frame white hit flash.
- **Inverted Scrap Death (`Death` — 0.75s):** Flips completely upside-down onto its arched carapace; all 10 olive-ochre legs curl inward and twitch twice before going still as the orange seam glow dies out in a puff of oil smoke and clattering scrap bolts.

### 5.4 Player Form Counterplay
- **Fast Form:** Do not waste attacks into `Roll_AttackLoop` (it will only trigger `Roll_Deflect`). Bait its `Roll_ChargeWindup` toward a corner so Bounce #1 and Bounce #2 happen quickly in succession, then dash in to melt its exposed underbelly during `Uncurl_DizzyLoop`.
- **Mid Form:** Punish heavily during `Move_Skitter` and `Curl_Enter` before the plates lock; once rolling, sidestep both ricochet lines and unleash a clean combo on `Uncurl_DizzyLoop`.
- **Strong Form:** Hard counter—time a charged heavy swing to meet `Roll_AttackLoop` head-on (or intercept its rebound off `Roll_WallBounce`), shattering its shell posture immediately into `Uncurl_DizzyLoop` for an effortless kill.

### 5.5 Animation-to-Combat Reference Table

| Animation | Duration | Combat Role | Movement | Hitbox / Poise | Interruptible? | Transitions To |
| :--- | :-: | :--- | :--- | :--- | :-: | :--- |
| `Idle` | 1.30s (Loop) | Ready / Scan | In-place | None | Yes | `Move_Skitter`, `Hit_React`, `Death` |
| `Move_Skitter` | 0.55s (Loop) | Unarmored Pursuit | Code-driven | None | Yes | `Curl_Enter`, `Hit_React`, `Death` |
| `Curl_Enter` | 0.45s | Armor Lock Prep | Stops | Armor locks at end | Heavy before lock | `Roll_ChargeWindup`, `Death` |
| `Roll_ChargeWindup` | 0.35s (Loop) | Launch Telegraph | Spin in-place | Deflects light hits | Strong heavy only | `Roll_AttackLoop`, `Uncurl_DizzyLoop` |
| `Roll_AttackLoop` | 0.30s (Loop) | Active Ricochet | Code-driven (Fast) | Active Contact + Frontal Deflect | Strong heavy (`Uncurl_DizzyLoop`) | `Roll_Deflect`, `Roll_WallBounce`, `Uncurl_DizzyLoop` |
| `Roll_WallBounce` | 0.25s | Wall Rebound | Impulse bounce | Active Contact | No | `Roll_AttackLoop` (Bounce 1), `Uncurl_DizzyLoop` (Bounce 2) |
| `Roll_Deflect` | 0.20s | Light-Hit Clang | Minimal stutter | Negates light damage | Strong heavy only | `Roll_AttackLoop` |
| `Uncurl_DizzyLoop` | 1.00s (1.5s) | Exposed Punish | Locked | None (Soft underbelly) | Death only | `Move_Skitter`, `Death` |
| `Hit_React` | 0.22s | Uncurled Flinch | Small knockback | None | Yes | `Move_Skitter`, `Death` |
| `Death` | 0.75s | Upside-Down Scrap | In-place flip | None | Terminal | — |

---

### 5.6 Gameplay & VFX Overhaul *(as implemented; replaces the numbers above where they differ)*

- **Drawn route:** during `Curl_Enter` and `Roll_ChargeWindup` the floor shows the first leg and its ricochet (amber → crimson at launch). Every second roll looks for a **bank shot** whose ricochet passes the player.
- **Three wall hits, not two:** each ricochet is 12% faster and hotter. The first is a pure reflection, the second bends up to 28° towards the player (its lane is drawn during the bounce), the third crashes it into `Uncurl_DizzyLoop`.
- **Bat it back:** a light/mid frontal hit on the rolling ball knocks it away (gold, 17 m/s). Until its next wall it cannot hurt the player; the first enemy it meets takes 26 damage and the Isopod flips open.
- **Heavy hit:** still cracks the shell at once, now also in the middle of a slam wind-up.
- **Shell Slam (`Slam_Windup` → `Slam_Land`):** used within 3.0 m, at most twice in a row. 0.45 s curl + 0.45 s hop under a filling danger disc, 14 damage in 2.6 m, then 0.95 s open to attack. Reuses the existing clips.
- **VFX:** all drawn by `scrap_isopod_vfx.gd`; tuning lives in `scrap_isopod_roll.tres`.

---

## 6. `05` — The Care-Pod *(Overgrown Hopper / Unstable Turret)*

- **Model & Rig:** [05_TheCarePod.blend](Models/05_TheCarePod.blend) — `CarePod_Armature` (`Root`, `Hub`, `Canister`, `Top_Cap`, `Canopy_Leaves`, `Leg_Front`, `Leg_BackL`, `Leg_BackR`)
- **Total Animations:** 9 Clips (`CarePod_*`)
- **Combat Identity:** Evasive bullet-hell turret. Rather than walking, it **hops** cleanly between corners using its 3 needle-tipped tripod legs, then plants itself to fire a 6-projectile **Radial Thorn-Seed Nova**. Teaches **bullet-pattern dash-through timing** and **displacement physics** (knocking it into other enemies before it pops).

### 6.1 Animation-Driven Combat State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Hop_Takeoff : Player approaches too close OR reposition timer
    Idle --> Nova_PlantWindup : At safe turret spot & cooldown ready

    Hop_Takeoff --> Hop_AirLoop : 0.25s launch impulse
    Hop_AirLoop --> Hop_Land : Touches down at target corner
    Hop_Land --> Nova_PlantWindup : 0.25s settle (immediate follow-up threat)
    Hop_Land --> Idle : Cooldown not ready

    Nova_PlantWindup --> Nova_Burst : 0.80s pressure buildup complete
    Nova_Burst --> Nova_Recovery : 0.35s nova fired
    Nova_Recovery --> Hop_Takeoff : Player closed in during burst
    Nova_Recovery --> Idle : Safe distance maintained

    Idle --> Hit_React : Struck while unplanted
    Nova_Recovery --> Hit_React : Struck during recovery
    Hit_React --> Hop_Takeoff : Trigger evade hop
    Hit_React --> Idle : 0.22s bobble ends

    Idle --> Death : HP <= 0
    Nova_PlantWindup --> Death : HP <= 0
    Hit_React --> Death : HP <= 0
```

### 6.2 Attack Pattern Breakdown: *Evasive Tripod Hop & Radial Thorn-Seed Nova*

The Care-Pod alternates between two distinct motion languages—**springy vertical hops** (`Hop_*`) to stay out of melee range, and **anchored pressurized bursts** (`Nova_*`) to flood lanes with slow-moving seeds:

1. **Nervous Turret Idle (`Idle` — 1.20s loop):**
   - *Visual Motion:* Nervous mechanical micro-jitter on `Canister_Pivot`, cyclops camera eye (`#FF4522`) scanning slightly, and 5 broad green `Canopy_Leaves` swaying softly while shedding tiny floating pollen specks.
   - *Gameplay Connection:* Clearly signals an active, coiled turret waiting for either a shot timer or a proximity trigger.
2. **Repositioning Cycle (`Hop_Takeoff` 0.25s → `Hop_AirLoop` 0.35s loop → `Hop_Land` 0.25s):**
   - *Visual Motion:*
     - `Hop_Takeoff` (0.25s): All 3 tripod legs (`Leg_Front`, `Leg_BackL`, `Leg_BackR`) crouch low compressing `Hub_Pivot`, then snap straight down with a hydraulic *BOING/POP* and 3 needle-tip dust puffs.
     - `Hop_AirLoop` (0.35s loop): Legs dangle/tuck beneath the swivel hub while `Canopy_Leaves` trail upward like a shuttlecock as it arcs cleanly over ground hazards and other enemies.
     - `Hop_Land` (0.25s): The 3 needle feet stab cleanly into the floor with a crisp triple metallic tap; the canister squashes down and rebounds upright.
   - *Gameplay Connection:* Because it hops *over* obstacles and puddles, the Care-Pod can always reach awkward room corners. The 0.25s `Hop_Takeoff` crouch tells attentive players it is about to jump away—and `Hop_Land` immediately transitions into a firing stance if its nova cooldown is ready.
3. **Anticipation (`Nova_PlantWindup` — 0.80s):**
   - *Visual Motion:* Tripod spikes dig firmly into the floor; the cream-and-orange canister (`#CFC7AE` / `#C46529`) visibly inflates and vibrates under pressure while `TopCap` rattles upward. Its single red-orange lens (`#FF4522`) expands toward blinding `#FFFFFF`, pressurized green-orange steam hisses from its side vents, and a **crisp circular danger ring** fills around its base.
   - *Gameplay Connection:* A generous, ultra-readable 0.80s telegraph. Because the tripod spikes are planted, the Care-Pod is **immobile** during this entire window—making it either a priority interrupt/kill target or a bowling ball for **Strong** form's heavy knockback.
4. **Active (`Nova_Burst` — 0.35s):**
   - *Visual Motion:* `TopCap` pops high off the neck as the canister snaps upward with a bright `#FF4522` / `#689938` nova flash and a crisp seed-pod *POP*, unleashing **6 radial, slow-moving glowing orange-green thorn-seed projectiles** evenly spaced (`60°` apart) from its vents and top.
   - *Gameplay Connection:* The slow projectile speed is intentional: in isolation, you can simply walk between the 6 spokes; in a crowded Trashbin room, those 6 slow seeds persist long enough to force awkward dash angles while you dodge a Weed-Wacker or Compactor pack.
5. **Recovery (`Nova_Recovery` — 0.35s):**
   - *Visual Motion:* `TopCap` settles crookedly back onto the green stems as the 3 legs relax out of their planted stance.
   - *Gameplay Connection:* Brief 0.35s settle before it checks proximity and decides whether to `Hop_Takeoff` to a new corner.

### 6.3 Reactions & Seed-Pod Liberation Death
- **Bobblehead Recoil (`Hit_React` — 0.22s):** The canister whips backward on `Hub_Pivot` like a bobblehead while `Canopy_Leaves` flutter violently, shedding leaf flakes and a 1-frame white flash.
- **Botanical Liberation (`Death` — 0.70s):** Briefly over-pressurizes, then `TopCap` pops completely off as the 3 tripod legs splay flat and the canister tips onto its side—releasing a **harmless burst of bright green leaves and a warm pollen cloud** (liberating the overgrown sprout trapped inside the utility canister).

### 6.4 Player Form Counterplay
- **Fast Form:** Dash *through* the expanding ring of 6 seeds right after `Nova_Burst` fires, closing the distance during `Nova_Recovery` to burst it down before `Hop_Takeoff` can launch.
- **Mid Form:** Use mid-range attacks to interrupt or kill it during the stationary 0.80s `Nova_PlantWindup` before the 6 seeds ever enter the arena.
- **Strong Form:** Heavy knockback hits during `Nova_PlantWindup` or `Idle` can physically shove the Care-Pod into a wall or pack of Compactors—turning its low-weight canister frame into crowd-control fodder.

### 6.5 Animation-to-Combat Reference Table

| Animation | Duration | Combat Role | Movement | Hitbox / Poise | Interruptible? | Transitions To |
| :--- | :-: | :--- | :--- | :--- | :-: | :--- |
| `Idle` | 1.20s (Loop) | Ready / Scan | In-place | None | Yes | `Hop_Takeoff`, `Nova_PlantWindup`, `Hit_React`, `Death` |
| `Hop_Takeoff` | 0.25s | Evade Launch | Crouch → Launch | None | Heavy / Death | `Hop_AirLoop`, `Death` |
| `Hop_AirLoop` | 0.35s (Loop) | Airborne Reposition | Code-driven arc | Passes over puddles | Ranged / Aerial hits | `Hop_Land`, `Death` |
| `Hop_Land` | 0.25s | Landing Settle | Stops | None | Yes | `Nova_PlantWindup`, `Idle`, `Death` |
| `Nova_PlantWindup` | 0.80s | Nova Telegraph | Planted (Immobile) | Danger ring fill | Strong heavy / Death | `Nova_Burst`, `Death` |
| `Nova_Burst` | 0.35s | Active 6-Seed Nova | Recoil snap | Spawns 6 radial seeds | Death only | `Nova_Recovery`, `Death` |
| `Nova_Recovery` | 0.35s | Post-Burst Settle | Stationary | None (Punish) | Yes | `Hop_Takeoff`, `Idle`, `Hit_React`, `Death` |
| `Hit_React` | 0.22s | Bobblehead Flinch | Small knockback | None | Yes | `Hop_Takeoff`, `Idle`, `Death` |
| `Death` | 0.70s | Seed-Pod Liberation | Tips over | None | Terminal | — |

### 6.6 Gameplay & VFX Overhaul *(as implemented; replaces the numbers above where they differ)*

- **Kick the pod (`Kicked`):** a heavy hit during the hiss, or lighter hits adding up to 22 poise damage, launches it up to 5.5 m. Its nova goes off where it lands, or on the first wall or enemy it meets: 26 damage in 2.4 m plus six gold seeds, enemies only. A blow that would kill it still launches it first. Crusher pits can swallow it in flight.
- **Drawn seed lines:** six floor lanes show the exact seed paths up to the first wall, crate or bush.
- **Second nova:** at half health or less, a second one follows 0.5 s later, turned 30°, with its own lines.
- **Out of steam (`Steam_Out`):** three hops in a row to get away from the player, or its own kicked nova, leave it open for 1.2 s at 1.3x damage. Standing still for 2.5 s clears the count.
- **Rooting seeds (`ThornSprout`):** two seeds of every first nova root about 1.6 m behind the player. The spots are marked from the hiss on; after landing, 0.55 s later thorns burst out (9 damage in 1.2 m, player and enemies) and leave a thorn bush.
- **Thorn bush:** blocks shots and movement. One hit, a dash or a charge breaks it; it withers after 12 s (at most six, then the oldest goes). A seed landing on Compactor scrap still grows one at once.
- **Taking turns:** two pods never hiss at the same time.
- **VFX:** drawn by `care_pod_vfx.gd`; tuning lives in `care_pod_nova.tres` (bush constants in `thorn_bush.gd`).

---

## 7. `B1` — The Harvester *(Floor 1 Boss — Furnace-Mech Guardian)*

- **Model & Rig:** [B1_TheHarvester.blend](Models/B1_TheHarvester.blend) — Key Rig Pivots: `Harvester_Root`, `Harvester_Chassis_Pivot`, `Harvester_Tread_L/R`, `Harvester_FurnaceDoor_Pivot`, `Harvester_ValveWheel`, `Harvester_Dome_Pivot`, `Harvester_ArmL_Pivot`, `Harvester_ArmR_Pivot`, `Harvester_CraneClaw_Pivot`
- **Total Animations:** 12 Clips (`Harvester_*`)
- **Combat Identity:** The capstone exam of Floor 1. A towering crimson furnace-mech on heavy tank treads guarding the **trapped Floor 1 Plant** inside its cyan top cooling dome. Its 12 animations orchestrate a dramatic **2-phase boss fight**:
  - **Phase 1 (100%–50% HP):** Tests directional spacing (wide right-arm `P1_CraneSweep`, anti-flank left-arm `P1_CrusherSlam`, and pillar-baiting `P1_MissileBarrage`).
  - **Phase 2 (≤50% HP):** Opens its blazing furnace chest (`P2_Transition_OpenFurnace`) to add an arena-wide **Vacuum Pull + Heated Floor** loop (`P2_VacuumPull_Loop` → `P2_FurnaceSlam_Close`) that forces players to dash *against* suction while navigating erupting floor grates.

### 7.1 Animation-Driven Boss State Machine

```mermaid
stateDiagram-v2
    [*] --> Intro_Awaken
    Intro_Awaken --> Idle : 2.00s ignition roar complete
    Idle --> Move_TreadRoll : Closing distance / repositioning

    state "Phase 1 Attacks (100% - 50% HP)" as P1 {
        P1_CraneSweep_Windup --> P1_CraneSweep_Slash : 0.85s arc telegraph complete
        P1_CraneSweep_Slash --> Idle : 0.55s sweep + recoil complete
        P1_MissileBarrage --> Idle : 1.10s (4 missiles fired)
        P1_CrusherSlam --> Idle : 0.95s anti-flank slam complete
    }

    Move_TreadRoll --> P1_CraneSweep_Windup : Player in front/right mid-range
    Move_TreadRoll --> P1_CrusherSlam : Player hugging left flank
    Move_TreadRoll --> P1_MissileBarrage : Player at long range / kiting

    Idle --> P2_Transition_OpenFurnace : HP <= 50% (1st time, invulnerable transition)
    Move_TreadRoll --> P2_Transition_OpenFurnace : HP <= 50%

    state "Phase 2 Additions (<= 50% HP)" as P2 {
        P2_Transition_OpenFurnace --> P2_VacuumPull_Loop : 1.40s roar + floor vents active
        P2_VacuumPull_Loop --> P2_FurnaceSlam_Close : Channel ends (or player pulled close)
        P2_FurnaceSlam_Close --> Idle : 0.65s radial fire ring vented
    }

    Move_TreadRoll --> P2_VacuumPull_Loop : Phase 2 vacuum cooldown ready
    Idle --> Stagger_Overheat : Stance/poise gauge broken
    P2_FurnaceSlam_Close --> Stagger_Overheat : Stance/poise gauge broken
    Stagger_Overheat --> Idle : 1.20s overheat punish ends

    Idle --> Death_PlantLiberation : HP <= 0
    Stagger_Overheat --> Death_PlantLiberation : HP <= 0
    Move_TreadRoll --> Death_PlantLiberation : HP <= 0
```

### 7.2 Entrance, Presence & Locomotion
- **Boss Intro (`Intro_Awaken` — 2.00s):** The dormant crimson furnace ignites molten orange (`#FF5E00`), twin chimneys belch dark smoke, `Harvester_ValveWheel` spins rapidly, and `Harvester_CraneClaw_Pivot` slams down with a roar and camera shake. Establishes the boss's scale, its heavy right claw, and the glowing trapped emerald plant bobbing peacefully inside the cyan `Harvester_Dome_Pivot` overhead.
- **Presence & Advance (`Idle` 1.80s loop / `Move_TreadRoll` 1.00s loop):** Heavy rhythmic piston heave on `Harvester_Chassis_Pivot` while `Harvester_ValveWheel` twitches. During `Move_TreadRoll`, `Harvester_Tread_L/R` sprockets rotate continuously as the torso rocks on its suspension, leaving a grinding dust trail. Because its turn rate is deliberate, players can read *which shoulder* is rotating toward them to anticipate its next attack.

### 7.3 Phase 1 Attack Patterns (100%–50% HP)

The Harvester's Phase 1 kit is built around **asymmetric limb readability**—its right arm is a wide mid-range sweeper, its left arm is a close-range anti-flank crusher, and its left shoulder pod punishes passive long-range kiting:

1. **Right-Arm Molten Crane Sweep (`P1_CraneSweep_Windup` 0.85s → `P1_CraneSweep_Slash` 0.55s):**
   - *Visual Motion:*
     - `P1_CraneSweep_Windup` (0.85s): `Harvester_Chassis_Pivot` twists wide to the right while `Harvester_ArmR_Pivot` drags the giant crane claw low along the floor, scraping steel sparks as a **140° glowing molten floor arc decal** illuminates the sweep zone.
     - `P1_CraneSweep_Slash` (0.55s): Massive 140° sweeping uppercut-drag across the arena leaving a blazing molten ember trail and heavy whoosh, followed by visible heavy recoil at the end of the clip.
   - *Gameplay Connection:* Because the 140° arc covers the front and right side, dodging *backward* gets clipped by the huge reach. Players must either **dash *through* the claw** right as `P1_CraneSweep_Slash` begins, or circle tightly toward the boss's left flank—which sets up the Harvester's counter-move below.
2. **Left-Flank Anti-Hug (`P1_CrusherSlam` — 0.95s):**
   - *Visual Motion:* Raises the heavy left gauntlet (`Harvester_ArmL_Pivot`) high overhead and slams it straight into the floor, triggering a crisp radial shockwave dust ring.
   - *Gameplay Connection:* Triggered specifically when players try to camp safely behind/beside its left side to avoid the right crane sweep. The high arm raise gives a clear ~0.50s anticipation before impact, followed by a brief pull-up recovery.
3. **Long-Range Pressure (`P1_MissileBarrage` — 1.10s):**
   - *Visual Motion:* Plants `Harvester_Tread_L/R`, leans `Harvester_Chassis_Pivot` slightly backward, and fires **4 staggered homing scrap-missiles** from its left shoulder pod—each launch causing a distinct shoulder recoil jolt, jagged black smoke ribbon, and blinking red nose.
   - *Gameplay Connection:* Teaches arena cover usage (the same pillar awareness learned from the Weed-Wacker). Because the Harvester stands planted for the full 1.10s barrage, **Fast** players can dash in for damage while weaving missiles into pillars, whereas ranged players must kite around cover until all 4 missiles detonate.

### 7.4 Phase 2 Shift & Furnace Vacuum Loop (≤50% HP)

At 50% HP, the Harvester transforms the entire arena floor into an active hazard:

1. **Phase Shift (`P2_Transition_OpenFurnace` — 1.40s):**
   - *Visual Motion:* `Harvester_ValveWheel` spins wildly, `Harvester_FurnaceDoor_Pivot` swings wide open, and the torso rears back roaring heat in a blinding `#FFF08A` blast as floor vents glow searing `#FF4D00`.
   - *Gameplay Connection:* Grants brief transition armor/knockback push so the player is pushed back to mid-range and clearly sees the open furnace grate and heated floor vents activate.
2. **Active Intake Channel (`P2_VacuumPull_Loop` — 1.20s loop):**
   - *Visual Motion:* Chest grate stays wide open while both `ArmL` and `ArmR` brace wide and the chassis vibrates violently under massive intake suction. **Inward white-orange wind lines and loose scrap debris** stream across the entire arena toward its chest.
   - *Gameplay Connection:* Applies a continuous inward pull vector on the player (and pulls loose scrap toward the furnace) while heated floor tiles (`#FF4D00`) ignite along the pull lanes. Players must **dash *against* or perpendicular to the suction** rather than getting dragged into the chest grate.
3. **Thermal Climax (`P2_FurnaceSlam_Close` — 0.65s):**
   - *Visual Motion:* Violently slams `Harvester_FurnaceDoor_Pivot` shut, venting a close-range **radial ring of molten fire** with a pressurized steam hiss.
   - *Gameplay Connection:* Punishes players who got pulled too close during `P2_VacuumPull_Loop` or tried to greedily face-tank its chest. Stepping just outside the radial fire ring lets you immediately rush back in after the 0.65s slam ends.

### 7.5 Poise Break & Boss Liberation Ending
- **Overheat Punish (`Stagger_Overheat` — 1.20s):** Triggered when the player breaks the Harvester's stance/poise bar (accelerated by **Strong** heavy hits or punishing right after `P2_FurnaceSlam_Close`). Twin chimneys vent white steam, both arms sag limp, blue-orange sparks pop, and the cyan top glass dome shimmers—opening a guaranteed 1.20s burst window with zero threat.
- **Botanical Liberation (`Death_PlantLiberation` — 2.60s):** The roaring furnace dims from molten orange to dead ash-grey; the massive crimson chassis slumps forward onto its treads; and the top glass dome hinge pops open in a burst of **cool cyan mist (`#5CE1E6`) and golden-green leaves**, releasing the **trapped Floor 1 Plant** upward and dropping the Floor 2 elevator key!

### 7.6 Player Form Counterplay
- **Fast Form:** Dash *through* `P1_CraneSweep_Slash` to punish its right hip, bait `P1_CrusherSlam` and immediately dash back in, and use rapid chain-dashes perpendicular to `P2_VacuumPull_Loop` to stay off heated floor vents.
- **Mid Form:** Stay at sweet-spot mid-range—bait `P1_MissileBarrage` into arena pillars, punish the end-lag of `P1_CraneSweep_Slash`, and weave ranged/mid pokes into the open chest during `P2_VacuumPull_Loop` while walking/dashing out before `P2_FurnaceSlam_Close`.
- **Strong Form:** Focus on building poise damage during `P1_CraneSweep_Slash` recovery and `P1_CrusherSlam` recovery to trigger `Stagger_Overheat` (1.20s), then unload full charged heavy combos safely while its arms sag.

### 7.7 Animation-to-Combat Reference Table

| Animation | Duration | Combat Role | Movement | Hitbox / Poise | Interruptible? | Transitions To |
| :--- | :-: | :--- | :--- | :--- | :-: | :--- |
| `Intro_Awaken` | 2.00s | Boss Intro | Locked | Invulnerable | No | `Idle` |
| `Idle` | 1.80s (Loop) | Threat / Decision | In-place | Normal | Poise Break / P2 / Death | `Move_TreadRoll`, Attacks, `P2_Transition_OpenFurnace` |
| `Move_TreadRoll` | 1.00s (Loop) | Heavy Advance | Code-driven (Slow) | Normal | Poise Break / P2 / Death | Attacks, `P2_Transition_OpenFurnace` |
| `P1_CraneSweep_Windup` | 0.85s | 140° Arc Telegraph | Locked twist | None (Molten decal) | P2 / Death | `P1_CraneSweep_Slash` |
| `P1_CraneSweep_Slash` | 0.55s | Active Wide Sweep | Recoil settle | Active 140° Claw Arc | Death only | `Idle`, `P2_Transition_OpenFurnace` |
| `P1_MissileBarrage` | 1.10s | 4x Homing Missiles | Planted treads | Spawns 4 Missiles | Poise Break / Death | `Idle`, `Stagger_Overheat` |
| `P1_CrusherSlam` | 0.95s | Anti-Flank Slam | Locked | Active Radial Slam | Death only | `Idle`, `P2_Transition_OpenFurnace` |
| `P2_Transition_OpenFurnace` | 1.40s | 50% HP Phase Shift | Locked | Transition Armor + Push | No | `P2_VacuumPull_Loop` |
| `P2_VacuumPull_Loop` | 1.20s (Loop) | Active Vacuum Pull | Braced in-place | Arena Suction + Heated Floor | Death only | `P2_FurnaceSlam_Close` |
| `P2_FurnaceSlam_Close` | 0.65s | Thermal Burst Finisher | Locked | Active Close Fire Ring | Poise Break / Death | `Idle`, `Stagger_Overheat` |
| `Stagger_Overheat` | 1.20s | Stance-Break Punish | Sagged in-place | None (Exposed) | Death only | `Idle`, `Death_PlantLiberation` |
| `Death_PlantLiberation` | 2.60s | Defeat & Liberation | Slumps forward | None (Spawns Key/Plant) | Terminal | — |

---

## 8. Floor 1 Encounter Synergies (Multi-Enemy Animation Layering)

Because *Forest Return* caps every room at **at most 3 distinct VFX color channels**, Floor 1 encounters combine these 5 regular enemies so their **animation timings and visual languages complement rather than clash**:

### 8.1 The "Bait & Zone" Room *(Weed-Wacker + Mulch-Spitter + Compactors)*
- **VFX Channels (2–3):** Amber Sparks (`#FFB347`) + Acid Chartreuse (`#8BD42A`) + White Bite Flash (`#FFFFFF`).
- **Animation Interplay:**
  1. The **Mulch-Spitter** starts `Attack_Windup` (0.65s), dropping a chartreuse puddle that threatens to **Slow** the player.
  2. Simultaneously, the **Weed-Wacker** digs in for `Charge_Windup` (0.75s) with its red-orange floor rail. If the player stepped in the Mulch-Spitter's puddle, dodging the 0.75s charge rail becomes tense—forcing the player to dash *out* of the puddle toward a wall to trigger `WallCrash_Impact`.
  3. While the Weed-Wacker is locked in its 2.50s `WallCrash_StunLoop`, **Compactors** try to body-block the punish window with their 0.40s `Attack_Telegraph` white tooth flashes—rewarding **Strong** cleaves or **Fast** through-dashes.

### 8.2 The "Pinball & Turret" Room *(Scrap-Isopod + Care-Pod)*
- **VFX Channels (2):** Orange-Violet Seam/Spark (`#FF6B2B`) + Red-Green Seed Nova (`#FF4522` / `#689938`).
- **Animation Interplay:**
  1. The **Care-Pod** plants for `Nova_PlantWindup` (0.80s) and fires 6 slow radial thorn-seeds (`Nova_Burst`), creating moving lane obstacles.
  2. The **Scrap-Isopod** locks into `Curl_Enter` (0.45s) + `Roll_ChargeWindup` (0.35s) and launches into `Roll_AttackLoop`, ricocheting off walls (`Roll_WallBounce`) diagonally *across* the Care-Pod's seed spokes.
  3. **Optimal Counter:** Burst the Care-Pod during `Nova_PlantWindup` (or knock it away with **Strong**), then cleanly read the Scrap-Isopod's two bounces to punish `Uncurl_DizzyLoop` (1.50s) without stray seeds clipping you.

---

## 9. Engine & Implementation Checklist (Wiring the 59 Clips)

When importing the 6 `.blend` assets (`01`–`05` + `B1`) into the game engine (Unity / Unreal / Godot):

1. **Standardize Animation Notify Events:** Every attack clip should fire 4 standardized animation events/notifies:
   - `OnTelegraphStart` → Spawns floor decal, VFX charge, and audio cue.
   - `OnAimLock` → Freezes enemy rotation/target point (~60–70% through telegraph clip).
   - `OnHitboxActive` / `OnHitboxEnd` → Toggles melee collider or spawns projectile (`Attack_Lob`, `Nova_Burst`, `P1_MissileBarrage`).
   - `OnPunishWindowOpen` → Optional hook for bonus stagger/crit multipliers during `WallCrash_StunLoop`, `Uncurl_DizzyLoop`, and `Stagger_Overheat`.
2. **Additive vs. Full-Body Hit Layers:**
   - **Full-Body `Hit_React`:** Compactor, Mulch-Spitter, Scrap-Isopod (uncurled), Care-Pod.
   - **Additive Upper-Body `Hit_React`:** Weed-Wacker (only over `Idle` and `Move_Walk`; masked out during `Charge_Run`).
   - **Shader-Only Flash (No Flinch):** Harvester (except on full poise break → `Stagger_Overheat`) and Scrap-Isopod while curled (plays `Roll_Deflect` instead).
3. **Persistent Mesh/Material Swaps on State-Change Clips:**
   - `MulchSpitter_DomeBreak_Stagger` → Swap intact glass dome mesh to shattered rim + lower hover height to `Z ≈ 0.35m` + switch locomotion blend tree from `Move_Glide`/`Move_Retreat` to `Move_GroundedHobble`.
   - `WeedWacker_WallCrash_Impact` → Enable cracked coolant jug material + leaking cyan drip emitter for the duration of `WallCrash_StunLoop`.
   - `Harvester_P2_Transition_OpenFurnace` → Enable heated floor grate hazard controller + swap furnace chest emissive to max molten glow (`#FFF08A`).
   - `Harvester_Death_PlantLiberation` → Dim furnace emissive to ash-grey, open dome hinge, spawn liberated Floor 1 Plant actor + elevator key drop.
