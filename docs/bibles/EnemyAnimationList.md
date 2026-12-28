# Forest Return — Enemy Animation Production List

> **Source of Truth:** [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md) & [EnemyModelingQueue.md](EnemyModelingQueue.md)  
> **Target Frame Rate:** 24–30 fps authoring (60 fps engine interpolation)  
> **Combat Feel:** Crisp *Hades* / *Curse of the Dead Gods* readability — distinct **Anticipation (Telegraph)**, snappy **Active**, and clear **Recovery / Punish** windows.

---

## 01. The Compactor *(Swarm / Fodder)* — ✅ Rigged & Animated (8/8 Actions in `.blend`)
**Model:** [01_TheCompactor.blend](Models/01_TheCompactor.blend)  
**Armature & Bones:** `Compactor_Armature` (`Root`, `Chassis`, `Jaw_Upper`, `Jaw_Lower`, `Wheel_L`, `Wheel_R`, `Rear_Wheel`) — all 8 animations saved as named Actions (`Compactor_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.2s | Subtle chassis engine jitter, gentle rhythmic chattering of `JawUpper_Pivot` (±4°), slight vine sway. | Soft metallic clack + tiny exhaust puff |
| 2 | `Move_Roll` | Yes | 0.6s | `Wheel_L_Pivot` & `Wheel_R_Pivot` spin forward; chassis rocks side-to-side like a clunky wind-up toy while jaws bounce slightly. | Gear-clicking audio + floor dust puffs |
| 3 | `Attack_Telegraph` | No | 0.40s | **Anticipation:** Chassis squashes/leans back on rear wheel; `JawUpper_Pivot` snaps wide open (-48°); amber optic flares. | 2-frame `#FFFFFF` tooth flash + orange lunge chevron |
| 4 | `Attack_LeapBite` | No | 0.35s | **Active:** Lunges forward off the ground; jaws clamp violently shut (+2°) mid-air at peak impact, then land with a bounce. | Dust streak trail + metallic *CRUNCH* |
| 5 | `Attack_Recovery` | No | 0.30s | **Recovery:** Brief settle after landing as jaws reopen to default snarl pose (-28°). | — |
| 6 | `Hit_React` | No | 0.20s | Snappy backward tilt on the wheel axle, jaws pop open briefly, brief knockback recoil. | 1-frame white flash + loose spark |
| 7 | `Stagger_Knockback` | No | 0.45s | Slides backward on locked wheels (for **Strong** form heavy hits), tilting up onto its rear wheel before slamming back down. | Floor scrape sparks |
| 8 | `Death` | No | 0.65s | Violent short-circuit spasm, `JawUpper_Pivot` flops limp/unhinged to one side, wheels pop outward, chassis collapses flat. | Bolt burst, dark oil-smoke puff, dry leaf flakes |

---

## 02. The Weed-Wacker *(Melee Rusher)* — ✅ Rigged & Animated (13/13 Actions in `.blend`)
**Model:** [02_TheWeedWacker_Claude.blend](ClaudeModels/02_TheWeedWacker_Claude.blend), built by `ClaudeModels/Source/weed_wacker_kit/`  
**Armature & Bones:** `WeedWacker_Armature` (`Root`, `Pelvis`, `Leg_L`, `Shin_L`, `Leg_R`, `Shin_R`, `Torso`, `Head`, `Coolant_Jug`, `Arm_L`, `Arm_R`, `Saw_Blade`) — all 10 animations saved as named Actions (`WeedWacker_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.5s | Heavy hunched breathing (`Torso_Pivot` bob), head looks left/right, `SawBlade_Pivot` idles at slow sputtering spin. | Sputtering engine cough + sloshing coolant |
| 2 | `Move_Walk` | Yes | 0.67s | Heavy, stomping asymmetric gait (leaning slightly left to counterbalance the heavy right saw-arm); `CoolantJug_Pivot` jiggles on each step. | Heavy metallic footsteps |
| 3 | `Charge_Windup` | No | 0.75s | **Anticipation:** Plants boots wide, hunches `Torso_Pivot` low, pulls `ArmR_Pivot` back, and revs `SawBlade_Pivot` from slow to blinding high-speed blur. | Loud revving audio + `#FFB347` spark fountain + red floor rail decal |
| 4 | `Charge_Run` | Yes | 0.35s | **Active:** Full-speed leaning sprint with `ArmR_Pivot` thrust straight forward like a battering ram; `SawBlade_Pivot` spins continuously at max RPM. | Continuous orange spark trail + floor debris |
| 5 | `Charge_Brake` | No | 0.45s | **Recovery (Normal Stop):** Heels dig in, leaning backward to skid to a stop; sawblade decelerates. | Floor skid sparks |
| 6 | `WallCrash_Impact` | No | 0.30s | **Punish Entry:** Slams face-first into wall; torso snaps back, `CoolantJug_Pivot` jolts violently as the crack bursts open. | Screen micro-shake + spark burst + cyan coolant splash |
| 7 | `WallCrash_StunLoop` | Yes | 1.0s | **Punish Window (2.5s total):** Wobbles dizzily in place, head drooping, saw-arm hanging limp and smoking. | Blue-yellow `#40C4FF` short-circuit arcs + leaking cyan drips |
| 8 | `WallCrash_Recover` | No | 0.40s | Shakes head violently to clear circuits, hoists saw-arm back into ready stance. | Engine restart sputter |
| 9 | `Hit_React` | No | 0.22s | Upper torso flinches back (additive overlay during idle/walk; ignored during unstoppable `Charge_Run`). | 1-frame white hit flash |
| 10 | `Death` | No | 0.90s | Sawblade flies/stops spinning with a spark pop, knees buckle, topples forward onto its apron; coolant jug shatters/drains out. | Oil smoke + blue coolant puddle + spark pop |
| 11 | `Saw_Wedged` | No | state | The blade is stuck in the floor or a wall; it tugs at the arm to get it free. | Sparks at the blade |
| 12 | `Spin_Windup` | No | state | Winds the saw arm back for the spin. | Warning disc that fills |
| 13 | `Spin_Attack` | No | state | Full turns with the saw at arm's length, the same way round as its slash arcs. | Two slash arcs + torn leaves |

---

## 03. The Mulch-Spitter *(Ranged / Area Denial)* — ✅ Rigged & Animated (10/10 Actions in `.blend`)
**Model:** [03_TheMulchSpitter.blend](Models/03_TheMulchSpitter.blend)  
**Armature & Bones:** `MulchSpitter_Armature` (`Root`, `Body`, `Dome`, `Moss_Core`, `Arm_L`, `Arm_R`, `Sludge_Glob`) — all 10 animations saved as named Actions (`MulchSpitter_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle_Hover` | Yes | 1.6s | Smooth vertical sine-wave hover on `Body_Pivot` (±0.06m), gentle banking tilt, coil arms sway softly, moss pulses inside dome. | Faint cyan thruster hum + rising dome bubbles |
| 2 | `Move_Glide` | Yes | 0.8s | `Body_Pivot` pitches forward 12–15° toward travel direction; coil arms trail slightly behind. | Thruster pitch shift |
| 3 | `Move_Retreat` | Yes | 0.7s | Pitches backward 10° while keeping its LED face aimed at the player (kiting backline behavior). | — |
| 4 | `Attack_Windup` | No | 0.65s | **Anticipation:** `Body_Pivot` rises slightly; `ArmR_Pivot` swings the scoop way back like a catapult; LED face flickers red; sludge glob swells in scoop. | Dome glows `#B8E827` + dashed floor landing reticle |
| 5 | `Attack_Lob` | No | 0.35s | **Active:** Snappy forward whip of `ArmR_Pivot` flinging the sludge glob in a high arc; body recoils backward slightly from the throw. | Wet splat launch SFX + dripping projectile trail |
| 6 | `Attack_Reload` | No | 0.45s | **Recovery:** `ArmL_Pivot` reaches up near the dome rim as a fresh sludge glob reforms in the right scoop. | Bubbling sound |
| 7 | `DomeBreak_Stagger` | No | 0.55s | **50% HP State Change:** Violent recoil as `MulchSpitter_GlassDome` shatters; `Body_Pivot` drops sharply down to ground level (`Z ≈ 0.35m`), sparks fly from thruster. | Glass shatter triangles + moss spill + brief stagger |
| 8 | `Move_GroundedHobble` | Yes | 0.85s | **Post-Break Movement:** Thruster sputters; hops/wobbles awkwardly along the floor using its coil arms for balance (slower than hover). | Sputtering thruster sparks + tiny harmless moss drops |
| 9 | `Hit_React` | No | 0.22s | Knocked backward in mid-air like a buoy, oscillating quickly back to upright. | 1-frame white flash + LED flicker |
| 10 | `Death` | No | 0.80s | Thruster cuts out; body spins 180° and crashes onto the floor with a metallic bounce as LED screen flickers out and moss spores drift upward. | Electrical pop + liberated green moss-spores floating up |

---

## 04. The Scrap-Isopod *(Armored Roller / Ricochet)* — ✅ Rigged & Animated (10/10 Actions in `.blend`)
**Model:** [04_TheScrapIsopod.blend](Models/04_TheScrapIsopod.blend)  
**Armature & Bones:** `ScrapIsopod_Armature` (`Root`, `Body_Center`, `Seg_02`, `Seg_01`, `Seg_00_Head`, `Seg_04`, `Seg_05`, `Seg_06_Tail`, `Leg_01..05_L/R`) — all 10 animations saved as named Actions (`ScrapIsopod_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.3s | Subtle dorsal arch breathing across `Seg_01..05`, antennae twitching left/right, optic slit pulsing faintly. | Soft metallic insectoid clicks |
| 2 | `Move_Skitter` | Yes | 0.55s | Rapid wave-like skitter across all 10 olive-ochre legs (`Leg_01..05_L/R` phase-offset), slight side-to-side body wiggle. | Rapid metallic leg taps + tiny dust puffs |
| 3 | `Curl_Enter` | No | 0.45s | **Anticipation:** Legs tuck tightly underneath; `Seg_00_Head` through `Seg_06_Tail` fold inward into a tight armored sphere as orange warning seams flare bright. | Mechanical locking *CLACK* + `#FF6B2B` seam flare |
| 4 | `Roll_ChargeWindup` | Yes | 0.35s | **Telegraph:** Curled sphere spins rapidly in place like a revving tire, vibrating slightly before launching. | Radial floor dust kicks + revving whine |
| 5 | `Roll_AttackLoop` | Yes | 0.30s | **Active:** High-speed continuous 360° forward spin of the curled armored sphere (immune to light frontal damage). | White-violet motion-blur ring + floor grinding sparks |
| 6 | `Roll_WallBounce` | No | 0.25s | Squash-and-stretch impact compression against wall before rebounding in the new ricochet direction. | Loud metallic spark burst + screen micro-shake |
| 7 | `Roll_Deflect` | No | 0.20s | Tiny stutter-jolt on the curled sphere when deflecting light frontal attacks. | Silver-white `#E6F0FF` clang spark |
| 8 | `Uncurl_DizzyLoop` | Yes | 1.0s | **Punish Window (1.5s total):** Flips/opens onto its side or wobbly legs, segments spread slightly exposing its soft underbelly, antennae drooping. | Dizzy short-circuit sparks |
| 9 | `Hit_React` | No | 0.22s | Dorsal segments bunch up defensively on hit, antennae snap back. | 1-frame white hit flash |
| 10 | `Death` | No | 0.75s | Flips completely upside-down onto its arched carapace, 10 olive-ochre legs curl inward and twitch twice before going still; orange seams fade out. | Oil smoke puff + clattering scrap bolts |

---

## 05. The Care-Pod *(Overgrown Hopper / Unstable Turret)* — ✅ Rigged & Animated (9/9 Actions in `.blend`)
**Model:** [05_TheCarePod.blend](Models/05_TheCarePod.blend)  
**Armature & Bones:** `CarePod_Armature` (`Root`, `Hub`, `Canister`, `Top_Cap`, `Canopy_Leaves`, `Leg_Front`, `Leg_BackL`, `Leg_BackR`) — all 9 animations saved as named Actions (`CarePod_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.2s | Nervous micro-jitter on `Canister_Pivot`, cyclops eye scanning slightly, 5 broad canopy leaves swaying softly. | Faint mechanical hum + floating pollen specks |
| 2 | `Hop_Takeoff` | No | 0.25s | All 3 tripod legs crouch low compressing `Hub_Pivot`, then snap straight downward to launch off the ground. | Hydraulic *BOING/POP* + 3 needle-tip dust puffs |
| 3 | `Hop_AirLoop` | Yes | 0.35s | Legs dangle/tuck beneath the swivel hub in mid-air while the canopy leaves trail upward like a shuttlecock. | — |
| 4 | `Hop_Land` | No | 0.25s | 3 needle feet stab cleanly into the floor; canister squashes down on impact and rebounds upright. | Crisp triple metallic tap |
| 5 | `Nova_PlantWindup` | No | 0.80s | **Telegraph:** Tripod spikes dig firmly into the floor; canister inflates/vibrates rapidly as `TopCap` rattles upward under pressure. | Pressurized steam hiss from side vents + red-orange danger ring fill |
| 6 | `Nova_Burst` | No | 0.35s | **Active:** `TopCap` pops high off the neck as the canister snaps upward, unleashing 6 radial thorn-seed projectiles from its vents & top! | Bright `#FF4522` / `#689938` nova flash + seed-pod *POP* |
| 7 | `Nova_Recovery` | No | 0.35s | `TopCap` settles crookedly back onto the green stems; legs relax from planted stance. | — |
| 8 | `Hit_React` | No | 0.22s | Canister whips backward on `Hub_Pivot` like a bobblehead while canopy leaves flutter violently. | 1-frame white flash + flying leaf flakes |
| 9 | `Death` | No | 0.70s | Over-pressurizes briefly, then `TopCap` pops off completely as the 3 tripod legs splay flat and the canister tips over onto its side. | Harmless burst of bright green leaves + warm pollen cloud |

---

## B1. The Harvester *(Floor 1 Boss — Furnace-Mech Guardian)* — ✅ Rigged & Animated (21/21 clips)
**Model:** [B1_TheHarvester_Claude.blend](ClaudeModels/B1_TheHarvester_Claude.blend) (built by `ClaudeModels/Source/b1_harvester_build.py`)  
**Armature & Bones:** `Harvester_Armature` (33 bones) — clips are `Harvester_*` NLA tracks. Breakable meshes: `Pod_Armor`, `Crane_Armor`, `Boiler_Armor`.

| # | Animation Name | Loop | Clip Length | Visual Motion & Rig Notes | VFX / Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Intro_Awaken` | No | 2.6s | Slumped wreck coughs twice, rears up, pounds the floor with both arms, roars with the furnace open. | Impact 1.70s, roar 2.05s |
| 2 | `Idle` | Yes | 2.4s | Furnace breathing: chassis heave, doors and claws flex, valve twitches. | Chimney smoke |
| 3 | `Move_TreadRoll` | Yes | 0.8s | Torso rocks, arms swing. Tracks and wheels are driven by code from ground speed. | Tread dust |
| 4 | `P1_CraneSweep_Windup` | No | 0.85s | Coils the crane back. | 150° wedge warning |
| 5 | `P1_CraneSweep_Slash` | No | 0.90s | Drags the claw across the front; recovery, or chains at 0.54s. | Hit 0.08-0.30s |
| 6 | `P1_CraneSweep_Reverse` | No | 1.25s | Backhand (Phase 2+, intact crane). | Strike 0.45s |
| 7 | `P1_CrusherSlam` | No | 1.25s | Overhead fist. | Strike 0.62s; shock ring in Phase 2+ |
| 8 | `P1_MissileBarrage` | No | 1.40s | Four recoils from the pod. | Shots from 0.33s, every 0.20s |
| 9 | `Tread_Charge_Windup` | No | 0.80s | Rears back revving, drops into a brace. | Lane warning |
| 10 | `Tread_Charge` | Yes | 0.40s | Braced ram run. | Sparks + dust |
| 11 | `Wall_Crash` | No | 2.20s | Slams into a wall, reels, dizzy sway. | Stars, +35% damage |
| 12 | `Slag_Mortar` | No | 1.50s | Chimneys fire alternately. | Shots from 0.52s, every 0.17s |
| 13 | `P2_Transition_OpenFurnace` | No | 1.80s | Pressure builds, doors burst open. | Blast 0.92s |
| 14 | `P2_VacuumPull_Loop` | Yes | 1.20s | Arms wide, furnace open. | Intake spiral + scrap |
| 15 | `P2_FurnaceSlam_Close` | No | 1.05s | Doors slam shut. | Strike 0.28s |
| 16 | `P2_FlameSweep_Windup` | No | 0.90s | Inhales, then lunges the open furnace forward. | Fan warning |
| 17 | `P2_FlameSweep` | Yes | 0.60s | Braced, spitting fire while the body turns. | Flame jet |
| 18 | `Vent_Winded` | Yes | 1.00s | Slumped panting, hands on the floor. | Steam |
| 19 | `PartBreak_Recoil` | No | 0.85s | Knocked back from losing armour. | Shards |
| 20 | `Stagger_Overheat` | No | 2.40s | Poise broken: slumped, swaying. | Stars, +45% damage |
| 21 | `Death_PlantLiberation` | No | 3.00s | Convulses, collapses, dome opens, plant rises. | Dome 1.95s, plant 2.35s |

---

## 06. The Pruner *(Floor 2 — Assassin / Dasher)* — ✅ Rigged & Animated (10/10 Actions in `.blend`)
**Model:** [06_ThePruner.blend](Models/06_ThePruner.blend)  
**Armature & Bones:** `Pruner_Armature` (`Root`, `Pelvis`, `Leg_L`, `Leg_R`, `Torso`, `Head`, `Arm_L`, `Shear_L`, `Blade_Upper_L`, `Blade_Lower_L`, `Arm_R`, `Shear_R`, `Blade_Upper_R`, `Blade_Lower_R`) — all 10 animations saved as named Actions (`Pruner_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.40s | Tall, razor-thin mantis stance; subtle hydraulic hum on `Torso_Pivot`, `BladeUpper/Lower_L/R` twitch slightly while `Head_Pivot` scans. | Soft hydraulic hiss + dripping green sap |
| 2 | `Move_Stalk` | Yes | 0.70s | Predatory, sleek forward-leaning stride on `Leg_L/R`; both oversized garden shears held low and wide to flank the player. | Crisp metallic foot taps |
| 3 | `Move_Backstep` | No | 0.32s | Quick springy hop backward/diagonally to reset dash-lane spacing before setting up an X-slash. | Light hydraulic burst + floor scuff |
| 4 | `DashSlash_DoubleSnap` | No | 0.55s | **Anticipation (Double-Snap Cue):** Plants feet, snaps `BladeUpper/Lower_L/R` shut twice cleanly while coiling `Torso_Pivot` low. | 2× `#FFFFFF` glint crosses + *SNIP-SNIP* SFX + diagonal `#FF2A5F` dash-lane floor preview |
| 5 | `DashSlash_DashLoop` | Yes | 0.25s | **Active Dash:** Ultra-fast forward horizontal streak with `ArmL/R_Pivot` swept wide behind shoulders ready to scissor shut. | White-hot steel & `#FF2A5F` crimson dash trail |
| 6 | `DashSlash_XCross` | No | 0.30s | **Active Slash:** Violent inward X-scissor sweep of `ArmL/R_Pivot` + `ShearL/R_Pivot` catching players who dash backward. | Wide sweeping crescent X-slash arc (`#FFFFFF` + `#FF2A5F`) |
| 7 | `DashSlash_BladeLock` | No | 0.60s | **Recovery / Punish:** Shears cross-locked shut in front of chest, trembling with friction before prying open into ready stance. | Blade-lock spark shower |
| 8 | `QuickSnip_Melee` | No | 0.45s | Short-range defensive shear snap with `ArmR_Pivot` to punish players hugging it during neutral. | Sharp single *SNIP* + spark glint |
| 9 | `Hit_React` | No | 0.22s | Whippy upper-torso recoil on `Torso_Pivot`; both shears flare outward defensively. | 1-frame white hit flash + brass spark |
| 10 | `Death` | No | 0.80s | Hydraulic lines blow out in a hiss; both shears clatter wide open as the spindly ivory frame folds sideways onto the floor. | Oil-smoke puff + clattering brass shear clang |

---

## 07. The Sap-Siphon *(Floor 2 — Support / Buffer)* — ✅ Rigged & Animated (9/9 Actions in `.blend`)
**Model:** [07_TheSapSiphon.blend](Models/07_TheSapSiphon.blend)  
**Armature & Bones:** `SapSiphon_Armature` (`Root`, `Body`, `Halo`, `Tank`, `Needle`, `Fin_0`, `Fin_1`, `Fin_2`) — all 9 animations saved as named Actions (`SapSiphon_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle_Hover` | Yes | 1.50s | Smooth vertical hover bob on `Body_Pivot`, `Halo_Pivot` slowly spinning, brass `Fin_0/1/2` feathering gently. | Soft downward `#2CF2B3` floor spotlight cone + faint hum |
| 2 | `Move_Glide` | Yes | 0.75s | Sleek banking glide following frontline allies to stay within tether range. | Pitch-shifted thruster hum |
| 3 | `Move_Flee` | Yes | 0.65s | Rapid evasive dart away from the player when approached; `Fin_0/1/2` flare wide and `Body_Pivot` pitches sharply. | Burst thruster streak |
| 4 | `Tether_Windup` | No | 0.50s | **Anticipation:** `Halo_Pivot` accelerates spin, `Needle_Pivot` aims cleanly toward target ally, emerald sap inside `Tank_Pivot` surges bright. | `#4DFFBE` / `#FFFFFF` core pulse + charging chime |
| 5 | `Tether_ChannelLoop` | Yes | 1.20s | **Active Buff Channel:** Hovers steadily with `Needle_Pivot` aimed at ally; `Fin_0/1/2` vibrate rhythmically while channeling energy. | Pulsing segmented `#2CF2B3` Bio-Mint tether beam + directional chevrons |
| 6 | `Tether_BreakStagger` | No | 0.50s | **Interrupt / Punish:** Violent feedback jolt if tethered ally dies or Siphon takes a Heavy hit; `Halo_Pivot` wobbles off-axis. | `#FFE14D` / `#40C4FF` short-circuit arcs |
| 7 | `GlassCrack_Stagger` | No | 0.45s | **50% HP Glass-Break:** Inverted bell-jar `Tank_Pivot` cracks sharply; chassis dips in mid-air leaking luminous emerald droplets. | White glass refraction lines + emerald sap drip |
| 8 | `Hit_React` | No | 0.22s | Buoyant aerial knockback sway on `Body_Pivot`; brass fins snap inward then recover. | 1-frame white hit flash |
| 9 | `Death_HealingMist` | No | 0.75s | **Botanical Liberation:** Bell-jar `Tank_Pivot` shatters completely as the brass ring drops in sparks, releasing a healing emerald sap mist for the player. | Shattering glass + glowing `#2CF2B3` healing mist cloud |

---

## 08. The Bark-Golem *(Floor 2 — Heavy / Tank — Robot-Plant Hybrid)* — ✅ Rigged & Animated (11/11 Actions in `.blend`)
**Model:** [08_TheBarkGolem_Claude.blend](ClaudeModels/08_TheBarkGolem_Claude.blend), built by `ClaudeModels/Source/bark_golem_kit/`  
**Armature & Bones:** `BarkGolem_Armature` (`Root`, `Pelvis`, `Leg_L`, `Leg_R`, `Torso`, `Head`, `Crown`, `Arm_L`, `Shield`, `Arm_R`) — all 11 animations saved as named Actions (`BarkGolem_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.80s | Heavy breathing heave on `Torso_Pivot`, wooden slab `Shield_Pivot` held forward guarding chest, `ShoulderTuft_L/R` & `ShieldSprout` rustling. | Creaking wood + faint `#FF8C1A` bark-crack glow |
| 2 | `Move_Stomp` | Yes | 1.10s | Hulking, earth-shaking bipedal march on `Leg_L/R` keeping `Shield_Pivot` angled forward as mobile cover. | Heavy thudding footsteps + floor dust rings |
| 3 | `Block_Hit` | No | 0.25s | **Frontal Block:** Braces `ArmL_Pivot` + `Shield_Pivot` squarely into incoming frontal attacks; barely budges. | Dull wood thunk + flying bark chips + amber-white deflection arc |
| 4 | `ShieldBreak_Stagger` | No | 0.85s | **Strong Form Guard-Break:** Heavy strike shatters/wrenches `Shield_Pivot` wide open, stumbling `Torso_Pivot` back and exposing its trunk core! | Shattering wood splinters + `#FFE14D` guard-break flash + micro-shake |
| 5 | `Stagger_ExposedLoop` | Yes | 1.00s | **Punish Window (1.5s total):** Sags open with arms hanging wide and exposed chest bark pulsing brightly. | Short-circuit sparks + glowing amber core cracks |
| 6 | `Slam_Windup` | No | 0.90s | **Anticipation:** Hoists both `ArmL_Pivot` and `ArmR_Pivot` high overhead, leaning back as chest bark cracks flare intense `#FF8C1A`. | Expanding `#FF2A5F` wedge ground decal + rising wood groan |
| 7 | `Slam_Impact` | No | 0.45s | **Active:** Thunderous two-handed overhead slam driving both gauntlets straight into the floor! | Camera shake + dust blast + fan of **7 wood-splinter projectiles** |
| 8 | `Slam_Recovery` | No | 0.65s | **Recovery / Punish:** Slowly hauls heavy fists up out of the floor back into defensive guard stance. | Falling bark/pebbles |
| 9 | `ShieldBash_Swipe` | No | 0.60s | Anti-flank horizontal shove with `Shield_Pivot` to push players off its side/front. | Heavy whoosh + amber impact smear |
| 10 | `Hit_React` | No | 0.24s | Unblocked flank/back flinch on `Torso_Pivot` (ignored when blocking frontally). | 1-frame white hit flash + bark chips |
| 11 | `Death_Liberation` | No | 1.10s | **Botanical Liberation:** Exo-suit bolts pop loose, knees buckle, and the core tree trunk blossoms briefly with glowing `#6DA632` leaves before dissolving into golden sap-spores. | Metallic bolt pings + emerald leaf bloom + rising golden spores |

---

## 09. The Vial-Hauler *(Floor 2 — Ranged Lobber / Hazard Spawner)* — ✅ Rigged & Animated (10/10 Actions in `.blend`)
**Model:** [09_TheVialHauler.blend](Models/09_TheVialHauler.blend)  
**Armature & Bones:** `VialHauler_Armature` (`Root`, `Leg_L`, `Leg_R`, `Chassis`, `Arms`, `Held_Flask`, `Rack`, `Flask_00..05`) — all 10 animations saved as named Actions (`VialHauler_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.40s | Reverse-jointed bird-leg balance bob on `Chassis_Pivot`; `RackFlask_00..05` gently jiggle in `Rack_Pivot` while `HeldFlask` is cradled ready. | Subtle glass clinking + warm `#FFF3B0` headlight idle |
| 2 | `Move_Strut` | Yes | 0.75s | Brisk, rhythmic reverse-jointed walker strut on `Leg_L/R` maintaining mid-long lobbing range. | Rhythmic glass-clinking strut + mechanical foot taps |
| 3 | `Move_Retreat` | Yes | 0.65s | Quick backward/lateral skitter keeping its vulnerable rear `Rack_Pivot` turned away from the player. | Fast bird-leg clicks |
| 4 | `Salvo_Windup` | No | 0.60s | **Anticipation:** Headlight eyes flare bright `#FFF3B0`, `Chassis_Pivot` leans back, `Arms_Pivot` draws `HeldFlask` back to throw. | **3 staggered circular floor splash decals** appear in a line |
| 5 | `Salvo_Throw3` | No | 0.75s | **Active:** Snappy 3-beat juggling lob pulling flasks from `Rack_Pivot` into `Arms_Pivot` and hurling 3 spinning chemical bottles in succession. | 3× glass throw whoosh + `#AEE81E` corrosive mist clouds on shatter |
| 6 | `Salvo_Reload` | No | 0.50s | **Recovery / Punish:** Reaches back toward `Rack_Pivot` to pull a fresh `HeldFlask` into ready position; stationary vulnerability window. | Glass clink |
| 7 | `RackExplode_Stagger` | No | 0.70s | **Critical Back-Hit Mechanic:** Heavy strike to rear `Rack_Pivot` shatters remaining `RackFlask_00..05` in a chain reaction, jolting `Chassis_Pivot` forward! | Glass-shard burst + wide `#AEE81E` lime mist damaging nearby enemies |
| 8 | `Panic_Run` | Yes | 0.55s | **Post-Rack-Break:** Frantic, flailing empty-rack sprint after its bottles are shattered; arms wave wildly as it tries to flee. | Panicked headlight flicker + rattling empty wire cage |
| 9 | `Hit_React` | No | 0.22s | Sharp jolt on reverse-jointed legs; back rack rattles loudly. | 1-frame white hit flash + glass rattle SFX |
| 10 | `Death` | No | 0.85s | Rusted ankles buckle inward; chassis tips backward onto its wire rack shattering any remaining vials in smoke and fizzling mist. | Oil smoke + glass shatter + fizzling `#AEE81E` vapor |

---

## 10. The Pitcher-Mortar *(Floor 2 — Area Denial / Bio-Artillery)* — ✅ Rigged & Animated (9/9 Actions in `.blend`)
**Model:** [10_ThePitcherMortar.blend](Models/10_ThePitcherMortar.blend)  
**Armature & Bones:** `PitcherMortar_Armature` (`Root`, `Vessel`, `Lid`, `Acid_Core`, `Acid_Bomb`) — all 9 animations saved as named Actions (`PitcherMortar_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.80s | `Acid_Pivot` gently pulses up/down inside the translucent chartreuse vessel; `Lid_Pivot` twitches open slightly venting steam; subtle sway on `Vessel_Pivot`. | Bubbling acid hum + faint lime steam puff |
| 2 | `Aim_Turn` | Yes | 0.60s | `Vessel_Pivot` rotates smoothly on the brass trunnions to track the player's distance/angle while the tripod legs stay anchored. | Creaking brass clamp SFX |
| 3 | `Mortar_ChargeWindup` | No | 0.85s | **Telegraph:** `Vessel_Pivot` inflates/bulges wider like a pressurized balloon, `Acid_Pivot` rises and glows intensely `#D4FF33`, and `Lid_Pivot` rattles before snapping straight up! | Wet *POP* + glowing acid-green floor target ring |
| 4 | `Mortar_Fire` | No | 0.40s | **Active:** `Vessel_Pivot` compresses violently downward into the brass mount and snaps forward as `AcidBomb` launches high out of the crimson rim; strong recoil bounce. | Deep wet *THOOMP* + arcing digestive acid trail |
| 5 | `Mortar_RefillRecover` | No | 0.65s | **Recovery / Punish:** `Lid_Pivot` flops half-closed; vessel slowly deflates and refills `Acid_Pivot` from the bottom stem. | Slurping refill audio |
| 6 | `TripleLob_Barrage` | No | 1.25s | **Elite Variant Attack:** Rapid 3-shot angled artillery volley kicking `Vessel_Pivot` back slightly on each shot while `Lid_Pivot` stays locked wide open. | 3× staggered acid target rings |
| 7 | `Hit_React` | No | 0.25s | Rubberized jiggle-wobble on `Vessel_Pivot` and floppy `Lid_Pivot` rattle; brass tripod stays planted. | 1-frame white hit flash + wet slap SFX |
| 8 | `Stagger_LidSnap` | No | 0.55s | Heavy hit slams `Lid_Pivot` shut onto the crimson rim, trapping pressurized acid inside and briefly interrupting a shot. | Muffled burp/hiss + spark pop |
| 9 | `Death` | No | 0.90s | **Botanical Liberation:** `Vessel_Pivot` swells and ruptures cleanly sagging sideways in its brass clamps; `Lid_Pivot` goes limp while harmless glowing nectar droplets float upward. | Wet rupture pop + floating lime-gold nectar |

---

## 11. The Brood-Hopper *(Floor 2 — Spawner / Bio-Mech Leaper)* — ✅ Rigged & Animated (10/10 Actions in `.blend`)
**Model:** [11_TheBroodHopper.blend](Models/11_TheBroodHopper.blend)  
**Armature & Bones:** `BroodHopper_Armature` (`Root`, `Body`, `Throat_Sac`, `FrontLeg_L/R`, `HindLeg_L/R`, `Tadpole_00..06`) — all 10 animations saved as named Actions (`BroodHopper_*`) and pushed onto NLA tracks for FBX/glTF export.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.40s | `ThroatSac_Pivot` inflates and deflates rhythmically; `Body_Pivot` breathes subtly while `Tadpole_00..06` wiggle their tails in staggered phase on its back. | Low croak-hum + wet glistening highlights |
| 2 | `Move_SmallHop` | Yes | 0.55s | Quick low positioning hop on `HindLeg_L/R` to skirt around the player while keeping its brood pack safe. | Soft suction-pad tap + tiny splash |
| 3 | `Leap_CrouchWindup` | No | 0.50s | **Telegraph:** Deep crouch compressing `HindLeg_L/R`, `ThroatSac_Pivot` swells bright orange, tadpole eyes flare `#FFE14D`. | Curved leap shadow decal + hydraulic whine |
| 4 | `Leap_AirLoop` | Yes | 0.35s | **Active Leap:** Stretched forward mid-air with `HindLeg_L/R` kicked far behind and `FrontLeg_L/R` reaching forward for landing. | Air whoosh + trailing wet droplets |
| 5 | `Leap_LandAndShake` | No | 0.65s | **Active Spawn:** Heavy belly-squash landing followed by a rapid violent side-to-side shake on `Body_Pivot`, flinging **2–3 `Tadpole` pods** outward off its back! | Wet splash bursts + launching tadpole-mine trails |
| 6 | `Brood_SpawnBurst` | No | 0.70s | **Stationary Spawn:** Plants all 4 feet wide, puffs `ThroatSac_Pivot` huge, then arches back violently to eject a wave of tadpole-drones. | Loud croak + `#FFE14D` pod-eye flare |
| 7 | `TongueSnap_Melee` | No | 0.40s | Quick defensive forward lunge-bite to deter players crowding its front snout. | Wet snap SFX |
| 8 | `Hit_React` | No | 0.22s | Squishy backward jolt on `Body_Pivot`; remaining tadpoles jostle frantically on its back. | 1-frame white hit flash + wet thud |
| 9 | `Stagger_Flip` | No | 0.60s | Heavy hit knocks it briefly sideways onto its haunches before scrambling back upright on `FrontLeg_L/R`. | Hydraulic groan |
| 10 | `Death` | No | 0.80s | `Body_Pivot` swells bright vermilion then collapses flat onto its belly; all 4 legs splay outward as any unlaunched tadpoles scatter and fizzle out. | Vermilion mist pop + fizzling tadpoles |

---

## 12. The Glasswing Skimmer *(Floor 2 — Fast Aerial Strafer)* — ✅ Rigged & Animated (9/9 Actions in `.blend`)
**Model:** [12_TheGlasswingSkimmer.blend](Models/12_TheGlasswingSkimmer.blend)  
**Armature & Bones:** `Glasswing_Armature` (10 bones: `Root`, `Body`, `Head`, `Wing_Front_L/R`, `Wing_Back_L/R`, `Tail_Base`, `Tail_Tip`, `Legs`) — all 9 `Glasswing_*` Actions + NLA tracks.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle_Hover` | Yes | 0.80s | Rapid out-of-phase figure-eight flapping on `Wing_Front_L/R_Pivot` and `Wing_Back_L/R_Pivot`; gentle vertical bob on `Body_Pivot`, tucked `Legs_Pivot` swaying softly, needle tail counter-balancing. | Electric wing-hum + crisp ground oval shadow |
| 2 | `Move_StrafeGlide` | Yes | 0.60s | `Body_Pivot` banks sideways/forward aggressively while wings beat faster in high-frequency thrust stroke; `Tail_Base_Pivot` trails straight behind. | Faint cobalt slipstream wisps |
| 3 | `Aim_LockWindup` | No | 0.50s | **Telegraph:** Stops dead mid-air; all 4 wings flare flat wide open (`T`-pose lock), `Tail_Base_Pivot` whips forward-down under the body pointing `Tail_Tip_Pivot` directly at the player. | Thin `#00E5FF` laser sight + high-pitched charge whine |
| 4 | `NeedleVolley_Fire` | No | 0.55s | **Active:** Fires a rapid 3-bolt needle volley with sharp crisp recoil kicks backward along `Tail_Base_Pivot` and subtle wing-flare stabilization on each shot. | 3× cyan needle bolts + crisp *PEW-PEW-PEW* |
| 5 | `StrafeDash_Burst` | No | 0.35s | **Reposition:** Explosive whip-snap sideways dash tilting `Body_Pivot` 45°, wings tucking slightly back for speed. | Shimmering iridescent blue-teal afterimage trail |
| 6 | `DiveSting_Melee` | No | 0.55s | **Close-Range Punish:** Pitches nose up briefly then dives tail-first/sideways in a sharp swooping arc if the player crowds underneath it. | Air whip whoosh + cyan spark ring |
| 7 | `Hit_React` | No | 0.22s | Sudden mid-air knockback tilt on `Body_Pivot`, wings stutter off-beat, delicate legs kick upward before stabilizing. | 1-frame white hit flash + glassy chime |
| 8 | `Stagger_Flutter` | No | 0.60s | Heavy hit knocks one wing pair slightly askew; hovers unsteadily in a loose downward wobble before snapping back upright. | Stuttering buzz SFX |
| 9 | `Death` | No | 0.85s | **Stained-Glass Shatter:** Wings freeze and shatter outward (engine burst), `Body_Pivot` spirals downward out of control with tail trailing smoke until hitting `Z = 0`. | Glittering cobalt stained-glass flakes + spark spiral |

---

## B2. The Conduit-Centipede *(Floor 2 Boss — Multi-Segment Hydroponics Spine)* — ✅ Rigged & Animated (16/16 Actions; clips 13–16 in `ClaudeModels/B2_TheConduitCentipede_Claude.blend`)
**Model:** [B2_TheConduitCentipede.blend](Models/B2_TheConduitCentipede.blend)  
**Armature & Bones:** `ConduitCentipede_Armature` (9 bones: `Root`, `Seg_00_Head`..`Seg_07_Tail`) — all 12 `ConduitCentipede_*` Actions + NLA tracks.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle_CoilBreath` | Yes | 2.00s | Low rhythmic undulation rippling from `Seg_00_Head_Pivot` to `Seg_07_Tail_Pivot`; head hovers slightly swaying side-to-side, mandibles clicking gently, trapped plant pulsing inside `Seg_03_PlantCore_Pivot`. | Deep pressurized pipe hum + mint sap pulses |
| 2 | `Move_SlitherWave` | Yes | 0.90s | Classic sinusoidal horizontal S-wave traveling backward down `Seg_00..07`; legs step in staggered rolling ripples while tail pincers trail. | Metallic leg-clatter wave + mist puffs |
| 3 | `Mandible_SnapLunge` | No | 0.65s | **Phase 1 Attack:** `Seg_00_Head_Pivot` and `Seg_01_Neck_Pivot` rear high with mandibles flaring wide (`#FF9E2C`), then snap forward low across the floor. | Fiery amber arc + heavy jaw slam |
| 4 | `TailPincer_Sweep` | No | 0.85s | **Phase 1 Attack:** `Seg_05..07` whip violently around in a wide 180° sweeping slash arc with the twin blue-teal pincers. | Wide teal-spark slash ribbon + ground scrape |
| 5 | `AcidVent_Barrage` | No | 1.10s | **Area Denial:** Coils tight raising its flanks; side brass nozzles on `Seg_01, 02, 04, 05` pulse outward synchronously spraying chartreuse mist bursts. | Rising pressurized hiss + `#AEE81E` mist rings |
| 6 | `CoilShield_Guard` | Yes | 1.60s | **Defensive Phase:** Wraps `Seg_00..02` and `Seg_04..07` tightly around `Seg_03_PlantCore_Pivot` to shield the trapped Floor 2 Plant while vents hiss. | Green sap shield shimmer |
| 7 | `SegmentBreak_Recoil` | No | 0.55s | **Break Reaction:** Violent side-convulsion rippling outward from the shattered armor plate; head shrieks upward briefly interrupting attacks. | Shattering glass/armor burst + spraying mint sap |
| 8 | `PipeDive_Submerge` | No | 0.90s | **Phase 2 Transition:** `Seg_00_Head_Pivot` plunges straight down into the arena floor; `Seg_01..07` follow sequentially like a vanishing train. | Heavy metal grate clang + bubbling `#4DFFBE` marker |
| 9 | `PipeErupt_Ambush` | No | 0.95s | **Phase 2 Ambush:** Vertical burst straight up through the floor grate (`Seg_00` → `Seg_03` → `Seg_07`), slamming back down in a wide shockwave coil. | Arena dust/pipe shockwave ring + roar |
| 10 | `Hit_React` | No | 0.25s | Quick localized shudder passing across `Seg_00..03` without breaking the boss's flow. | 1-frame white hit flash + clang |
| 11 | `Stagger_Overheat` | No | 1.20s | Collapses low on its belly conduits with mandibles slack and glass core exposed/brightly pulsing for a heavy punish window. | Venting steam hiss + spark pops |
| 12 | `Death_Liberation` | No | 1.80s | **Domino Power-Down:** `Seg_00` through `Seg_07` decouple and slump lifeless in a rolling wave while `Seg_03_PlantCore_Pivot` opens/glows brightly freeing the Floor 2 Plant. | Domino blue-orange sparks + blooming emerald vines |
| 13 | `Acid_Spit` | No | 1.45s | **Ranged Attack:** Rears up, gulps and snaps the head forward up to three times (strikes at 0.45s / 0.73s / 1.01s). | Lime glow gathering at the jaws + reflectable globs |
| 14 | `Slither_Rush` | Yes | 0.45s | **Perimeter Charge:** Flat, stretched-out sprint with jaws open and fast leg ripples. | Amber floor path + skid sparks |
| 15 | `Wall_Crash` | No | 1.60s | **Punish Window:** Head crumples into a wall, flops down and sways dazed before shaking it off. | Impact star + circling stars |
| 16 | `Vent_Winded` | Yes | 1.20s | **Punish Window:** Head hangs low, panting, after every attack string. | Steam from every segment |

---

## 13. The Lotus-Tender *(Floor 3 — Elite Healer / Solar Buffer)* — ✅ Rigged & Animated (9/9 Actions in `.blend`)
> **As built (in Godot):** new model `ClaudeModels/13_TheLotusTender_Claude.blend`, 10 clips. It walks to its nearest or most wounded friend and opens a 3.8 m ring (0.7 s warning) for 6.5 s. Each pulse heals other enemies 5. **With no other enemy inside, the player holds the ring:** it turns gold and heals 3 per pulse, 15 at most per tender. It swipes at anyone within 2.4 m. A heavy hit while it channels, or half its health, breaks the water column: ring halved for good, 2.6 s opening at 1.5x damage.

**Model:** [13_TheLotusTender.blend](Models/13_TheLotusTender.blend)  
**Armature & Bones:** `LotusTender_Armature` (6 bones: `Root`, `Body`, `Neck`, `Crown`, `Arm_L`, `Arm_R`) — all 9 `LotusTender_*` Actions + NLA tracks.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.80s | Graceful floating bob on `Body_Pivot`; `Lotus_Crown_Pivot` gently sways and breathes, `Arm_R_Pivot` cradles the glowing lotus bud softly while bubbles rise in `Neck_Cylinder_Pivot`. | Gentle chime hum + drifting golden pollen motes |
| 2 | `Move_SpiderWalk` | Yes | 0.85s | Smooth, deliberate porcelain-footed 4-leg spider gait keeping the tall blue water-cylinder and lotus crown gracefully level. | Soft ceramic-tap footsteps |
| 3 | `Sanctuary_OpenWindup` | No | 0.70s | **Telegraph:** Plants all 4 spider feet wide; `Body_Pivot` lowers slightly while `Lotus_Crown_Pivot` tilts forward and blooms wider, pulsing bright gold inside. | Expanding `#FFF08A` + `#4DFFBE` sanctuary ring |
| 4 | `Sanctuary_ChannelLoop` | Yes | 1.50s | **Active Heal/Buffer:** Gently rotates/pulses `Lotus_Crown_Pivot` while waving `Arm_R_Pivot`'s lotus bud in a slow blessing arc. | Pulsing golden-mint heal waves + chime chord |
| 5 | `SolarPollen_Swipe` | No | 0.50s | **Defensive Melee:** Quick wide forward slash with `Arm_L_Pivot` (and slight flare on `Lotus_Crown_Pivot`) when the player enters its sanctuary ring. | Blinding solar pollen flash + wind whoosh |
| 6 | `GlassBreak_Wilt` | No | 0.65s | **50% HP Break:** Water cylinder cracks and shudders; `Lotus_Crown_Pivot` droops/tilts noticeably lower and `Body_Pivot` stumbles back on its rear legs. | Cracking glass + splashing cyan water burst |
| 7 | `Hit_React` | No | 0.25s | Quick backward rocking jolt on `Body_Pivot`; tall glass neck & lotus crown wobble with delayed secondary motion. | 1-frame white hit flash + ceramic clink |
| 8 | `Stagger_Retract` | No | 0.65s | Tucks both manipulator arms defensively over its cyan optic eye while sagging low between its spider legs. | Muffled hydraulic whine |
| 9 | `Death` | No | 0.95s | **Botanical Liberation:** Legs fold gently outward lowering the hull to the floor; `Lotus_Crown_Pivot` tilts open one last time releasing bright golden pollen and floating petals. | Soft chime release + drifting white petals |

---

## 14. The Bio-Vat Sentinel *(Floor 3 — Beam Turret / Breakable Tank)* — ✅ Rigged & Animated (9/9 Actions in `.blend`)
> **As built (in Godot):** new model `ClaudeModels/14_TheBioVatSentinel_Claude.blend`, 13 clips. It draws a 70° fan on the floor whose arrows run the way the beam will swing; the fan locks 0.45 s before firing. Cover stops the beam, the beam cuts other enemies (10), and a heavy hit cancels the charge. It vents for 1.4 s afterwards: one heavy hit then breaks the vat at once. The vat also breaks at half health. The flood shocks (16) and slows enemies around it and stuns the Sentinel for 3 s at 1.6x damage.

**Model:** [14_TheBioVatSentinel.blend](Models/14_TheBioVatSentinel.blend)  
**Armature & Bones:** `BioVat_Armature` (7 bones: `Root`, `Chassis`, `Eye`, `Tank`, `Leg_FrontL`, `Leg_FrontR`, `Leg_Back`) — all 9 `BioVat_*` Actions + NLA tracks.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.80s | Calm turret poise; `Tank_Pivot` sways very subtly as aquatic kelp drifts and bioluminescent fish swim, `Eye_Pivot` scans gently left-right. | Soft aquarium hum + mint caustic floor ripples |
| 2 | `Aim_TrackTurret` | Yes | 0.70s | `Chassis_Pivot` rotates smoothly atop the planted 3 shield-legs to track the player while `Eye_Pivot` stays locked dead-ahead. | Smooth servo whir |
| 3 | `Laser_ChargeWindup` | No | 0.90s | **Telegraph:** All 3 wide shield-legs clamp inward slightly to brace; `Chassis_Pivot` drops low, `Eye_Pivot` dilates forward locking straight at the player. | Thin `#FF2442` sight laser → solid white-red flash |
| 4 | `Laser_SweepFire` | Yes | 1.10s | **Active Beam:** Sustains a high-energy recoil brace sweeping `Chassis_Pivot` steadily left-to-right while the glass tank hums and vibrates slightly. | Continuous crimson-white plasma beam + floor scorch |
| 5 | `Laser_Cooldown` | No | 0.55s | **Recovery:** `Eye_Pivot` pulls back into the bowl venting faint heat; shield-legs relax upward slightly. | Cooling hiss + power-down hum |
| 6 | `TankBreak_ShortCircuit` | No | 0.90s | **Critical Glass-Break:** Massive shatter jolt rocking `Chassis_Pivot` backward violently; `Eye_Pivot` spasms downward spitting electric blue arcs! | Shattering mint glass + flood splash + `#40C4FF` arcs |
| 7 | `Stunned_Loop` | Yes | 1.00s | **3s Punish State:** Slumped low with `Eye_Pivot` flickering weakly downward and legs trembling unevenly. | Buzzing short-circuit crackle |
| 8 | `Hit_React` | No | 0.24s | Rigid metallic recoil jolt on `Chassis_Pivot`; heavy tank sloshes slightly back-and-forth. | 1-frame white hit flash + dull ceramic thud |
| 9 | `Death` | No | 0.95s | All 3 wide shield-legs splay flat outward dropping `Chassis_Pivot` squarely onto the floor; crimson eye flickers out as glowing tank water drains away. | Power-down whine + mint splash fizzle |

---

## 15. The Prism-Scarab *(Floor 3 — Reflective Tank / Beam-Splitter)* — ✅ Rigged & Animated (9/9 Actions in `.blend`)
> **As built (in Godot):** new model `ClaudeModels/15_ThePrismScarab_Claude.blend`, 10 clips. The closed shell lets 35% of a light hit and 80% of a heavy one through; enough heavy hits flip it open (2.6 s at 1.6x). Near the player it opens and spins a cross of four beams, always starting with the player between two arms. **Two light hits or one heavy on the open prism turn the light gold and reverse it:** it then burns enemies (20) and spares the player. A Sentinel beam that crosses it splits in three; hit the scarab first and those pieces are gold too.

**Model:** [15_ThePrismScarab.blend](Models/15_ThePrismScarab.blend)  
**Armature & Bones:** `PrismScarab_Armature` (6 bones: `Root`, `Body`, `Pronotum`, `Head`, `WingCase_L`, `WingCase_R`) — all 9 `PrismScarab_*` Actions + NLA tracks.

| # | Animation Name | Loop | Suggested Duration | Visual Motion & Rig Notes | VFX / Audio Sync Hook |
| :-: | :--- | :-: | :-: | :--- | :--- |
| 1 | `Idle` | Yes | 1.60s | Low heavy anchor stance; `Body_Pivot` breathes subtly while `Head_Pivot` and antennae twitch slightly, wing-cases sealed tight reflecting ambient light. | Low crystalline shimmer hum |
| 2 | `Move_March` | Yes | 0.70s | Deliberate heavy 6-leg mechanical march keeping its chrome-emerald carapace steady like a sliding jewel tank. | Crisp metallic leg-clicks |
| 3 | `Reflect_BraceDeflect` | No | 0.30s | **Passive / Reactive:** Hunkers down 0.08m into the floor, pitching `Pronotum_Pivot` slightly forward as projectiles bounce harmlessly off its shell. | Prismatic chime + rainbow spark flare |
| 4 | `PrismOpen_Windup` | No | 0.60s | **Telegraph:** Plants all 6 legs wide; `WingCase_L_Pivot` and `WingCase_R_Pivot` hinge smoothly open revealing the blinding cyan-violet prism crystal core inside! | 4 converging `#00E5FF`/`#8A4FFF` laser lines + chime rise |
| 5 | `PrismBurst_SpinFire` | Yes | 1.00s | **Active Attack:** Wing-cases stay locked wide open while `Body_Pivot` slowly rotates emitting a 4-way cross of prismatic cyan-violet beams. | 4-way rotating beam cross + harmonic hum |
| 6 | `PrismClose_Snap` | No | 0.35s | Snaps `WingCase_L/R_Pivot` shut cleanly with a heavy jewel-click restoring its projectile reflection shield. | Metallic prism latch SFX |
| 7 | `Hit_React` | No | 0.22s | Tight rock backward on `Body_Pivot`; serrated legs stay stubbornly anchored. | 1-frame white hit flash + crystalline ping |
| 8 | `Stagger_FlipExposed` | No | 0.85s | **Heavy Guard Break:** Wing-cases are knocked wide open askew; `Body_Pivot` rocks sideways exposing the matte vulnerable dark under-core for heavy damage. | Cracking chrome chime + power stutter |
| 9 | `Death` | No | 0.90s | Wing-cases pop completely loose/wide, legs fold underneath, and the internal prism core shatters in a cascade of fading emerald-violet light shards. | Glittering prism shatter + downward hum |

---

## B3. The Sovereign Glasshouse *(Floor 3 Boss — Apex Bio-Core)* — ✅ Rigged & Animated (24/24 Actions in `ClaudeModels/B3_TheSovereignGlasshouse_Claude.blend`)

| Clip | Length | Purpose |
| :--- | :-: | :--- |
| `Sovereign_Idle` | 3.00 loop s | Breathes; the seed turns in its water |
| `Sovereign_Turn_Step` | 0.80 loop s | Steps on the spot to face the player |
| `Sovereign_Intro_Awaken` | 3.20 s | Folded throne opens its eye and rises |
| `Sovereign_Beam_Charge_L/R` | 1.00 s | Turret winds to one side |
| `Sovereign_Beam_Sweep_L/R` | 1.80 s | Turret drags the beam across |
| `Sovereign_Shield_Raise` | 0.90 s | Wing cases lift out |
| `Sovereign_Shield_Spin_L/R` | 8.00 loop s | Shields circle, 45° a second |
| `Sovereign_Shield_Lower` | 0.50 s | Shields fold back |
| `Sovereign_Crush_Slam` | 1.70 s | Rears up (strike at 0.90 s) and drops |
| `Sovereign_Sap_Rain` | 1.60 s | Three squeezes of the dome |
| `Sovereign_Vine_Call` | 1.40 s | Drives its roots down (strike at 0.75 s) |
| `Sovereign_Rotor_Charge` | 1.00 s | Crouches and charges |
| `Sovereign_Rotor_Spin_L/R` | 6.00 loop s | Turret turns, 60° a second |
| `Sovereign_Vent_Loop` | 1.40 loop s | Out of breath: opening |
| `Sovereign_Stagger_Fall` | 0.60 s | Toppled |
| `Sovereign_Stagger_Loop` | 1.20 loop s | Lies tilted: best opening |
| `Sovereign_Stagger_Rise` | 0.60 s | Gets up |
| `Sovereign_Dome_Crack` | 2.40 s | Phase 2: glass gives at 1.35 s |
| `Sovereign_Dome_Shatter` | 2.80 s | Phase 3: glass bursts at 1.10 s |
| `Sovereign_Death_Liberation` | 4.20 s | Collapse at 1.50 s, then the seed floats free |

Its flytrap (`ClaudeModels/B3T_SovereignTendril_Claude.blend`) has nine: `Tendril_Idle_Sway`, `Erupt`, `Snap_Windup`, `Snap_Strike` (bite at 0.10 s), `Stuck_Loop`, `Pull_Free`, `Hit_React`, `Withdraw`, `Death`.

---

## N10. The Thorn-Rifleman *(Floor 2 — Precision Laser Sniper)* — ✅ Rigged & Animated (8/8 Actions in `ClaudeModels/N10_TheThornRifleman_Claude.blend`)

| Clip | Length | Purpose |
| :--- | :-: | :--- |
| `ThornRifleman_Idle` | 2.00 loop s | Low-ready stance, slow scanning head |
| `ThornRifleman_Move_Reposition` | 0.54 loop s | Three-legged scuttle to a new sightline |
| `ThornRifleman_Aim_LaserTrack` | 1.26 s | Tripod braces (0.36 s), then the tracking laser (0.90 s) |
| `ThornRifleman_Rail_LockFlash` | 0.30 s | Direction frozen, white beam: dodge window |
| `ThornRifleman_Rail_FireRecoil` | 1.15 s | Shot, recoil, vent and thorn regrowth: punish window |
| `ThornRifleman_Aim_BreakStagger` | 1.10 s | Shot knocked out by a solid hit |
| `ThornRifleman_Hit_React` | 0.40 s | Flinch |
| `ThornRifleman_Death` | 0.95 s | Tripod folds, petals released |

---

## N11. The Aegis-Canister *(Floor 2 — Mobile Shield Projector)* — ✅ Rigged & Animated (7/7 Actions in `ClaudeModels/N11_TheAegisCanister_Claude.blend`)

| Clip | Length | Purpose |
| :--- | :-: | :--- |
| `AegisCanister_Idle` | 1.20 loop s | Generator hum, prongs hovering |
| `AegisCanister_Move_GuardRoll` | 0.50 loop s | Treads and wheels roll (played backwards in reverse) |
| `AegisCanister_Shield_BlockFlare` | 0.36 s | Wall swallows a hit |
| `AegisCanister_Shield_Pulse` | 1.25 s | Rears back (0.75 s), then shoves with the wall |
| `AegisCanister_Shield_BreakStagger` | 2.00 s | Wall shattered, slump, reboot |
| `AegisCanister_Hit_React` | 0.32 s | Flinch from a flank hit |
| `AegisCanister_Death` | 1.00 s | Drum overloads and bursts |

---

## Shared Engine / VFX Animation Notes
- **Additive Hit-Flashes:** Handle the 1-frame `#FFFFFF` / `#FF9E2C` hit-flash and subtle hit-stop (35–60ms) in the shader/engine rather than baking them into keyframes.
- **Root Motion vs. Code-Driven Movement:** Keep `Idle`, `Move_*`, and `Charge_Run` in-place (code-driven velocity) for responsive roguelite pathing, while `Attack_LeapBite` and `WallCrash_Impact` can use curve-driven burst impulse.
