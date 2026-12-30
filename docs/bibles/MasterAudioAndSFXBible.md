# Forest Return — Master Audio, Foley & SFX Bible

> **Game:** *Forest Return* (Godot 4.7 3D Isometric Action Roguelite)  
> **Sources of Truth:** [`EnemyArtAndCombatBible.md`](EnemyArtAndCombatBible.md) · [`EnemyAnimationList.md`](EnemyAnimationList.md) · [`EnemyImprovementsAndNewEnemies.md`](EnemyImprovementsAndNewEnemies.md) · [`Floor4_FalseDesert_AssetBible.md`](Floor4_FalseDesert_AssetBible.md) · [`Floor4_BossSoundList.md`](Floor4_BossSoundList.md) · [`ImplementedCharactersList.md`](ImplementedCharactersList.md) · [`PlayerTankBible.md`](PlayerTankBible.md) · [`PlayerBriarRoseBible.md`](PlayerBriarRoseBible.md) · [`PlayerBambooStalkerBible.md`](PlayerBambooStalkerBible.md) · [`BaseLevel_RatVillage_AssetList.md`](BaseLevel_RatVillage_AssetList.md) · [`UIAndHUDElementCatalog.md`](UIAndHUDElementCatalog.md) · [`VFXAndGameJuiceGuide.md`](VFXAndGameJuiceGuide.md)  
> **Current Project Status:** `370` `.wav` files are currently on disk in `forest-return/assets/audio/` (**`370 / 370` — 100%** generated/upgraded via local **Stable Audio 3**), including all **33 Floor 4 enemy cues** (`enemies_f4/`), all **23 Boss B4 *The Oasis Engine* cues** (`bosses/oasis/`), and all **4 Floor 4 ambience/music/Noon cues**, tracked in [`SA3AudioUpgradeChecklist.md`](SA3AudioUpgradeChecklist.md) and [`ImplementedAudiosList.md`](ImplementedAudiosList.md).

---

## 1. Sonic Identity: "Dead Metal vs. Living Sap"

Just like our art bible contrasts **weathered industrial steel** against **living bioluminescent flora**, *Forest Return*'s soundscape follows the same dual contrast:

- **Industrial / Mechanical (Enemies & Megastructure):** Dry, metallic, rattling, pressurized hiss, grinding treads, buzzing servos, harsh electrical arcs, cold hollow resonance.
- **Organic / Living (Player, Last Tree & Freed Plants):** Warm resonant wood, fibrous snapping vines, wet pressurized sap, breathy pollen chimes, gentle bubbling bio-springs, grounding low-end earth thuds.
- **Rat Society Hub (Warmth Contrast):** Cozy lantern crackle, tinkling tools on brass, soft canvas flap, wooden stool creaks, warm plucked acoustic motifs.

### Action Roguelite Clarity Rules (*Hades* / *Dead Cells* Standards)
1. **Telegraph First:** Every dangerous enemy attack gets a **high-priority mid-high transient cue** (1.5–5 kHz: metallic *SNIP-SNIP*, valve scream, revving sawblade, glass pressure ping) so players can dodge even off-screen threats!
2. **Frequency Carve-Out:**
   - `40–120 Hz` (Sub / Low): Tank heavy slams, boss stomps, explosions, *Mother Tree* rumble.
   - `200–1,200 Hz` (Mids): Wood creaks, mechanical footsteps, sludge bubbles, robot servos.
   - `1.5–6 kHz` (High-Mid Clarity): **Enemy telegraphs**, glass cracks, metallic deflect clangs, UI clicks.
   - `6–16 kHz` (Air): Pollen chimes, sap mist shimmer, steam vents, laser sizzle.
3. **Sidechain Ducking & Culling:**
   - During **Boss Phase Transitions**, **Hit-Stop Heavy Slams**, and **Death (`REABSORBED`)**, duck `Music` and `Ambience` by `-4 to -6 dB` for `0.4–1.2s`.
   - Cap concurrent footsteps/debris voices (`Max Polyphony`) so player damage, glass-breaks, and enemy telegraphs **never** get buried in mud.
4. **3-Tier Layering (No Flat Single-File Swings):** Every weighty impact stacks **(1) Transient crack/snap** + **(2) Body whoosh/thud** + **(3) Material tail (wood/stone/metal/sap)**.

---

## 2. Game Audio Generation Tools & Pipeline

No single tool does everything best. Use the right tool per sound category:

| Tool | Best For | License / Notes | Recommended Role in *Forest Return* |
| :--- | :--- | :--- | :--- |
| **ElevenLabs Sound Effects** | Snappy one-shots, mechanical creaks, saw revs, glass shatters, monster clicks, UI clicks | Paid tiers (~$6/mo+) include commercial license | **Primary generator** for character attacks, telegraphs, impacts, and UI SFX |
| **Stable Audio (Stability AI)** | Long ambient beds, room tones, factory hums, atmospheric loops, musical stems | Open-weights option + Creator tier (~$12/mo) for commercial API/web | **Primary generator** for Floor 1–3 & Hub ambient loops + boss tension beds |
| **MMAudio** | Open-source audio-visual sync (video clip -> matched SFX) | Open-source / local GPU | Great for syncing boss intros or long scripted cutscenes from recorded Godot captures |
| **jsfxr / ChipTone** | Instant offline procedural pings, cooldown ticks, laser chirps | Free / zero copyright baggage | Quick prototyping placeholders & crisp sci-fi LED blips (*Mulch-Spitter*, *Bio-Vat*) |
| **Sonniss GDC / Freesound (CC0)** | Raw human-recorded foley (wood, stone, chains, glass, water, fire) | Verify **CC0** (public domain) or Sonniss royalty-free license | **Foundation layer** for realistic glass shatter, heavy rock impacts, and metallic debris |
| **Audacity / Reaper** | Trimming silence, pitch-shifting, layering 3-tier impacts, seamless loop crossfading, loudness normalization | Free (Audacity) / Indie-friendly (Reaper) | **Final polish step** before exporting `.wav` / `.ogg` into Godot |

### Prompt Formula for AI SFX (ElevenLabs / Stable Audio)
```text
[Weight/Scale] + [Material A] + [Action/Motion] + [Material B / Modifier] + [Dry/Clean tail]
```
*Example (Tank Earthshatter):* `"Massive heavy stone hammer slamming onto cracked concrete floor, deep sub bass boom, crumbling rock debris, short dry tail, video game SFX, no music"`

### Export Format Specs for Godot 4
- **One-Shot SFX (`< 3s`):** `.wav`, Mono (for 3D spatial `AudioStreamPlayer3D`), `44.1 kHz` or `48 kHz`, `16-bit`, peak normalized to `-1.0 dB` (no clipping), **zero leading silence** (trim start tightly so hit-stop sync feels instant!).
- **Loops / Ambience / Music (`> 5s`):** `.ogg` Vorbis, Stereo (for non-spatial beds) or Mono (for localized emitters like lanterns/furnaces), seamless crossfade loop points, target `-14 to -18 LUFS` for ambient beds.

---

## 3. Godot 4 Audio Architecture Blueprint

### Recommended Audio Bus Layout (`default_bus_layout.tres`)
```text
Master (Limiter effect at -0.5 dB ceiling)
├── Music       (ducked on boss roar / hit-stop / REABSORBED)
├── Ambience    (Floor 1–3 room tones, Hub rain/lanterns)
├── SFX         (All gameplay combat audio)
│   ├── Foley   (Footsteps, gear clinks, cloth, wheel rolls)
│   └── Impacts (Heavy slams, glass-break, explosions — light Compressor)
├── UI          (Clicks, hover, trade confirm, boon chime — unaffected by hit-stop!)
└── Voice       (Rat chittering, Last Tree whisper, dialogue blips)
```

### Key Implementation Rules
1. **Eliminate Repetition with `AudioStreamRandomizer`:** Store `3–4` variations per footstep/swing/hit inside one `.tres` resource (`Playback Mode = Random`, `Adjacent Avoidance`, `Random Pitch = 1.06`, `Random Volume = 1.5 dB`).
2. **Spatial 3D Audio (`AudioStreamPlayer3D`):**
   - Set **Attenuation Model** = `Inverse Distance` (never `Disabled`!).
   - Set **Max Distance** = `28.0–36.0m` for combat arenas (slightly beyond isometric camera view).
   - Set **Max Polyphony** = `4–8` on rapid emitters (*Compactor* packs, *Glasswing* volleys).
   - Avoid placing `AudioStreamPlayer3D` at the exact camera origin (prevents panning jitter).
3. **UI Volume Sliders:** Always convert linear slider `[0.0–1.0]` with `linear_to_db(val)` (and mute when `val <= 0.001`).
4. **Hit-Stop Audio Feel:** Keep `UI` and impact transient tails running cleanly at normal pitch during hit-stop (`0.03s–0.085s`) so impacts feel *heavier*, not broken!

### File Naming Convention
```text
forest-return/assets/audio/<category>/<entity>/<entity>_<action>[_01..03].wav|.ogg
```
Categories: `player/`, `enemies_f1/`, `enemies_f2/`, `enemies_f3/`, `enemies_f4/`, `bosses/`, `hub/`, `shared/`, `ui/`, `ambience/`, `music/`.

---

## 4. Complete Master Audio & SFX Asset List

Priority Tiers:
- **`P0` (Vertical Slice — Needed Now):** Player Tank, Floor 1 enemies, *The Harvester*, Shared combat feedback, Core UI.
- **`P1` (Alpha — Floor 2 + Hub):** Floor 2 enemies, *Conduit-Centipede*, Hub NPCs, Ambient beds.
- **`P2` (Full Game — Floor 3 + Polish):** Floor 3 enemies, Elites, *Sovereign Glasshouse*, Fast & Mid forms, adaptive music stems.

---

### A. Playable Characters

#### A1. The Tank — Strong Form (`PlayerTankBible.md`) — `P0`
| Filename | Anim / Trigger | Vars | Layering / Generation Prompt |
| :--- | :--- | :---: | :--- |
| `tank_footstep_wood` | `Tank_Move_Run` | 4 | Heavy stomping hollow wood-bark footstep on dusty concrete, subtle mossy grit, dry short game SFX |
| `tank_idle_creak` | `Tank_Idle_Combat` | 2 | Subtle low wooden armor creak and rustling leaves, soft ambient foley |
| `tank_dash_rootstep` | `Tank_Dash_RootStep` | 2 | Punchy forceful shoulder-dash burst, snappy dry leaf crunch + low air whoosh + faint wood groan |
| `tank_dash_recover` | `Tank_Dash_Recover` | 2 | Heavy boot skid stop on concrete with tiny gravel scrape |
| `tank_combo1_cleave` | `Tank_Combo1_Cleave` | 3 | Wide heavy wooden great-hammer horizontal whoosh, low-mid air displacement, weighty swoosh |
| `tank_combo2_reverse` | `Tank_Combo2_Reverse` | 3 | Slightly higher-pitched upward diagonal heavy hammer backhand whoosh, rushing air + vine whip |
| `tank_combo3_windup` | `Tank_Combo3_Earthshatter` | 2 | Heavy two-handed hoist, straining oak wood creak and rising deep tension breath |
| `tank_combo3_slam` | `Tank_Combo3_Earthshatter` | 2 | Massive stone-faced great-hammer slamming concrete, deep sub-bass boom, crumbling rock debris + emerald crackle |
| `tank_dash_uppercut` | `Tank_DashAttack_Uppercut` | 2 | Fast rising upward stone hammer swing whoosh with brief cyan energy glint |
| `tank_heavy_charge_loop` | `Tank_Heavy_ChargeLoop` | 1 (loop) | Coiled trembling wood tension groan + rising glowing crystal spirit-rune hum |
| `tank_heavy_charge_ready` | `charge_ratio == 1.0` | 1 | Crisp resonant cyan-glass chime confirming max heavy charge |
| `tank_heavy_release_slam` | `Tank_Heavy_ReleaseSlam` | 2 | Colossal lunging stone hammer impact, thunderous sub-drop + shattering glass energy burst + heavy rock crunch |
| `tank_special_windup` | `Tank_Special_Windup` | 1 | Rising earthy energy gather, swirling leaves and resonant hollow bass swell |
| `tank_special_rootslam` | `Tank_Special_RootSlam` | 2 | 360-degree seismic earthquake slam, exploding wooden roots erupting from concrete + sub-bass boom |
| `tank_hit_light` | `Tank_Hit_Light` | 3 | Stoic dull bark-wood armor thud with tiny wood chip snap |
| `tank_hit_heavy` | `Tank_Hit_Heavy` | 2 | Heavy braced wooden shield block skid, harsh metallic impact + sliding dust |
| `tank_death_collapse` | `Tank_Death_Collapse` | 1 | Fading crystalline rune power-down, heavy knee thud, crumbling dry leaves dissolving |
| `tank_rebirth_rise` | `Tank_Rebirth_Rise` | 1 | Mystical deep root-stretching rise, glowing spirit ignition swell, resolute heavy maul hoist |
| `tank_interact_freeplant` | `Tank_Interact_FreePlant` | 1 | Warm shimmering golden-emerald botanical chime + gentle glass capsule hiss |
| `tank_interact_trademask` | `Tank_Interact_TradeMask` | 1 | Carved hollow wood mask click + warm resonant lantern shimmer |

#### A2. The Briar Rose — Fast Form (`PlayerBriarRoseBible.md`) — `P1` *(currently reuses `player/fast/*`)*
| Filename | Anim / Trigger | Vars | Layering / Generation Prompt |
| :--- | :--- | :---: | :--- |
| `rose_footstep_light` | `Move_Run` | 4 | Crisp nimble thorn-boot steps on stone with faint dry rose-petal rustle |
| `rose_dash_petalstep` | `Dash_PetalStep` | 2 | Silky razor-fast petal-burst zip with airy whip whoosh |
| `rose_perfect_dodge` | Perfect dodge recharge | 1 | Bright crystalline rose-gold bell ping + sparkling leaf chime |
| `rose_combo1_thrust` | `Combo1_Thrust` | 2 | Razor-sharp quick ivory rapier pierce stab cutting air |
| `rose_combo2_cut` | `Combo2_Cut` | 2 | Crisp rising diagonal thorn-rapier slash swish |
| `rose_combo3_flurry` | `Combo3_Flurry` | 2 | Rapid triple-flick fencing rapier thrusts *TSK-TSK-TSK* |
| `rose_combo4_pirouette` | `Combo4_Pirouette` | 2 | Spinning petal-blade double slash finishing in resonant pollen shockwave |
| `rose_dash_fleche` | `DashAttack_Fleche` | 2 | Blistering lunging fencing flèche thrust with crisp metallic sting |
| `rose_lance_charge_loop` | `Heavy_ChargeLoop` | 1 (loop) | Tightening thorn-vine coil + humming golden-blush floral resonance |
| `rose_lance_release` | `Heavy_Lance` | 2 | Piercing high-speed lance dash bursting through air in swirling petals |
| `rose_tempest_loop` | `Special_PetalTempest` | 1 (loop) | Swirling hurricane of razor rose petals + spinning blade hum |
| `rose_tempest_reflect` | Projectile reflected | 2 | Sharp sparkling ivory-gold parry ping bouncing a projectile |
| `rose_bud_plant` | Rosebud planted | 2 | Subtle snappy organic thorn-prick *TICK* + soft blossom chime |
| `rose_bud_bloom` | Rosebud bloom / 5-bud pop | 2 | Lush bursting floral pop chord (richer harmonic swell + heal shimmer on 5-bud bloom) |
| `rose_hit_light` / `rose_death` | `Hit_React` / `Death` | 2 | Crisp brittle thorn snap / scattering dry crimson petals fading into silence |

#### A3. The Bamboo Stalker — Balanced Form (`PlayerBambooStalkerBible.md`) — `P1` *(currently reuses `player/mid/*`)*
| Filename | Anim / Trigger | Vars | Layering / Generation Prompt |
| :--- | :--- | :---: | :--- |
| `stalker_footstep_cane` | `Move_Run` | 4 | Light hollow bamboo-cane foot taps on concrete/lab tile |
| `stalker_dash_lowstep` | `Dash_LowStep` | 2 | Low sliding reed-grass whoosh + crisp cane pivot click |
| `stalker_combo1_thrust` | `Combo1_Thrust` | 2 | Long focused scrap-blade spear thrust whistling through air |
| `stalker_combo2_sweep` | `Combo2_Sweep` | 2 | Wide sweeping bamboo-staff arc with hollow wooden whoosh |
| `stalker_combo3_whirl` | `Combo3_Whirl` | 2 | Full 360-degree spinning polearm double-whirl air slice |
| `stalker_combo4_skychop` | `Combo4_SkyChop` | 2 | Overhead cleaving spear chop slamming ground with resonant bamboo crack |
| `stalker_dash_lowreap` | `DashAttack_LowReap` | 2 | Fast ankle-level sweeping spear slash cutting dry air |
| `stalker_tip_sweetspot` | Spear tip hit (`>=1.2m`) | 2 | Crisp resonant hollow bamboo chime + amber sap ring ping *(joint lit!)* |
| `stalker_vault_charge_loop` | `Heavy_ChargeLoop` | 1 (loop) | Bending taut bamboo pole creak + rising glowing amber sap hum |
| `stalker_vault_leap` | `Heavy_Vault` (launch) | 2 | Springy pole-vault launch snap rising swiftly into the air |
| `stalker_vault_land_stab` | `Heavy_Vault` (impact) | 2 | Sharp descending spear impale thud (+ erupting bamboo crackle on 3-joint burst) |
| `stalker_grove_twirl` | `Special_GroveBurst` | 1 | Rapid spinning bamboo spear wind-whirl deflecting incoming shots |
| `stalker_grove_erupt` | Bamboo ring burst | 1 | Dozens of sharp bamboo stalks bursting out of the floor in hollow clatter |
| `stalker_grove_whip` | Ring whips enemy | 3 | Snappy flexible bamboo stalk whip-crack knocking enemy back |
| `stalker_hit_light` / `stalker_death` | `Hit_React` / `Death` | 2 | Hollow cane knock / clattering bamboo segments collapsing |

#### A4. The Sprout — Intro Form (`IntroGuide.md` / `player_sprout.gd`) — `P2`
| Filename | Anim / Trigger | Vars | Layering / Generation Prompt |
| :--- | :--- | :---: | :--- |
| `sprout_footstep_tiny` | `Move_Run` | 4 | Tiny pattering soft root-feet steps on concrete |
| `sprout_punch_1..3` | Weak 3-hit punches | 3 | Small light leafy swat-whooshes with tiny organic thump |
| `sprout_tumble_dash` | Tumble dash | 2 | Scrappy quick rolling leaf tumble + soft cloth-like brush |
| `sprout_hit_flinch` | `Hit_Light` | 2 | Fragile tiny stem squeak-thud recoil |
| `sprout_fall_quiet` | `Death_Collapse` | 1 | Gentle crumbling sprout collapse + soft fading breath of wind |

---

### B. Floor 1 Enemies — The Trashbin (`P0`)

#### B1. The Compactor *(Swarm / Fodder)*
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `compactor_idle_chatter` | `Idle` | 2 | Tiny rusted metal robot jaws chattering nervously, loose bolt rattle |
| `compactor_move_roll` | `Move_Roll` | 1 (loop) | Squeaky rusty small metal wheel rolling on concrete, light chassis rattle |
| `compactor_telegraph_snap` | `Attack_Windup` | 2 | Sharp mechanical spring cocking + jaws snapping wide open telegraph |
| `compactor_bite_impact` | `Attack_Leap` | 2 | Quick snapping scrap-metal bear-trap clamp, crunchy metallic bite |
| `compactor_hit` | `Hit_React` | 3 | Hollow tin can metallic dent clang with rattling gears |
| `compactor_death` | `Death` | 2 | Small short-circuit spark pop + 3–4 loose bolts scattering on floor |

#### B2. The Weed-Wacker *(Melee Rusher)*
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `weedwacker_idle_exhaust` | `Idle` | 1 (loop) | Sputtering small old 2-stroke lawnmower engine idle, liquid slosh |
| `weedwacker_charge_windup` | `Charge_Windup` | 2 | Loud high-revving circular sawblade spinning up + rising spark spray *(priority telegraph!)* |
| `weedwacker_charge_loop` | `Charge_Run` | 1 (loop) | Screaming fast spinning rusty sawblade rushing forward |
| `weedwacker_charge_brake` | `Charge_Brake` | 2 | Harsh metal heel skid on concrete with decelerating saw whine |
| `weedwacker_wallcrash` | `WallCrash_Impact` | 2 | Violent heavy robot slamming concrete wall + shattering coolant jug splash + crunch |
| `weedwacker_stun_loop` | `WallCrash_StunLoop` | 1 (loop) | Dizzy sputtering electrical short-circuit buzz + dripping liquid |
| `weedwacker_hit` | `Hit_React` | 3 | Clunky olive steel armor thwack + brief metal ring |
| `weedwacker_death` | `Death` | 2 | Spinning sawblade flying loose, clanging down, dying engine sputter |

#### B3. The Mulch-Spitter *(Ranged / Area Denial)*
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `mulchspitter_hover_loop` | `Idle_Hover` | 1 (loop) | Gentle low oscillating small hover-drone hum + slow bubbling liquid |
| `mulchspitter_lob_windup` | `Attack_Windup` | 2 | Rising viscous gurgle + pressurized dome glow whine |
| `mulchspitter_lob_fire` | `Attack_Lob` | 2 | Wet thick sludge glob catapult launch, squishy *PLOP-WHOOSH* |
| `mulchspitter_puddle_splat` | Projectile land | 3 | Heavy wet oily mud splatter into simmering bubbling acid puddle |
| `mulchspitter_puddle_loop` | Hazard active | 1 (loop) | Soft simmering toxic swamp bubbles fizzing |
| `mulchspitter_dome_break` | `DomeBreak_Stagger` | 2 | Crisp thick glass terrarium dome shattering + splashing wet moss |
| `mulchspitter_hobble_move` | `Move_GroundedHobble` | 2 | Sputtering broken thruster cough + awkward metal clomp |
| `mulchspitter_death` | `Death` | 2 | Hover power-down whine drop + hollow ochre barrel crash |

#### B4. The Scrap-Isopod *(Armored Roller / Ricochet)*
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `isopod_move_skitter` | `Move_Walk` | 1 (loop) | Rapid tiny metallic insectoid leg clicks skittering across concrete |
| `isopod_curl_enter` | `Curl_Enter` | 2 | Heavy interlocking metal armor plates snapping shut into a sphere |
| `isopod_roll_loop` | `Roll_AttackLoop` | 1 (loop) | Fast heavy steel sphere grinding and spinning on concrete floor |
| `isopod_wall_bounce` | `Roll_WallBounce` | 3 | Loud metallic bowling-ball ricochet clang off concrete wall + spark |
| `isopod_deflect_clang` | `Roll_Deflect` | 3 | Sharp ringing silver anvil deflection *CLANG* (light attack bounced!) |
| `isopod_uncurl_dizzy` | `Uncurl_DizzyLoop` | 1 (loop) | Clattering plates popping open + warbling dizzy servo hum |
| `isopod_death` | `Death` | 2 | Armor plates spilling open with dead metallic clatter |

#### B5. The Care-Pod *(Overgrown Hopper / Unstable Turret)*
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `carepod_idle_jitter` | `Idle` | 2 | Nervous tiny clockwork servo ticks + faint leaf rustle |
| `carepod_hop_takeoff` | `Hop_Takeoff` | 3 | Springy 3-legged metallic tripod boing launch |
| `carepod_hop_land` | `Hop_Land` | 3 | Crisp needle-tipped metal tripod legs clinking onto concrete |
| `carepod_nova_windup` | `Nova_PlantWindup` | 2 | Rising pressurized steam kettle hiss + high lens whine *(priority telegraph!)* |
| `carepod_nova_burst` | `Nova_Burst` | 2 | Hollow metal canister lid *POP* launching 6 seed pods with airy puff |
| `carepod_death` | `Death` | 2 | Over-pressurized seed pod pop + scattering dry leaves and hollow clatter |

#### B6. Floor 1 Boss: **The Harvester** *(Furnace-Mech Guardian)*
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `harvester_intro_awaken` | `Intro_Awaken` | 1 | Massive industrial furnace ignition boom, twin smokestack chug, deep horn roar |
| `harvester_idle_furnace` | `Idle` | 1 (loop) | Deep roaring cast-iron coal furnace rumble + rhythmic heavy piston chug |
| `harvester_tread_roll` | `Move_TreadRoll` | 1 (loop) | Colossal grinding rusted tank treads clanking slowly across steel grate |
| `harvester_crane_windup` | `P1_CraneSweep_Windup` | 2 | Heavy iron crane hydraulics groaning + scraping steel chain sparks |
| `harvester_crane_slash` | `P1_CraneSweep_Slash` | 2 | Massive roaring iron crane claw sweep tearing molten air |
| `harvester_missile_launch` | `P1_MissileBarrage` | 4 | Punchy scrap-missile tube *THOOMP-WHOOSH* (fire 4x staggered) |
| `harvester_crusher_slam` | `P1_CrusherSlam` | 2 | Earth-shaking giant cast-iron fist slamming arena floor |
| `harvester_p2_open_furnace` | `P2_Transition_OpenFurnace` | 1 | Wild spinning pressure valve squeal + colossal iron grate screech open + blast roar |
| `harvester_p2_vacuum_loop` | `P2_VacuumPull_Loop` | 1 (loop) | Roaring jet-intake furnace suction wind pulling loose scrap inward |
| `harvester_p2_slam_close` | `P2_FurnaceSlam_Close` | 1 | Deafening iron vault door slam shut + fiery steam explosion |
| `harvester_stagger_overheat` | `Stagger_Overheat` | 2 | Escaping white high-pressure steam hiss + sputtering electrical arcs |
| `harvester_death_liberation` | `Death_PlantLiberation` | 1 | Cooling furnace hiss down to silence, glass capsule popping open with cool cyan chime & golden leaves |

#### B7. N1. The Sprinkler-Spire *(Bullet-Fan Turret — Floor 1)* — `P1`
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `sprinkler_spin_windup` | `Spin_Windup` | 2 | Rusted lawn-sprinkler turbine gears winding up with rising pressurized water hiss |
| `sprinkler_spin_fire_loop` | `Spin_FireLoop` | 1 (loop) | Rapid rhythmic metallic *CHK-CHK-CHK* rotary sprinkler spray jets spinning |
| `sprinkler_arm_reverse` | Hit arm / stop arm | 2 | Harsh metallic pipe-wrench clang reversing jammed rotary gears |
| `sprinkler_overheat_vent` | `Overheat_Vent` | 1 | Loud boiling white steam pressure release + sputtering motor cool-down |
| `sprinkler_hit` | `Hit_React` | 2 | Hollow wet galvanized steel pipe dent clang |
| `sprinkler_death` | `Death` | 1 | Bursting pressurized water valve pop + collapsing brass sprinkler arms |

#### B8. N3. The Magnet-Wench *(Stationary Hook Puller — Floor 1)* — `P1`
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `magnetwench_hook_windup` | `Hook_Windup` | 2 | Heavy industrial winch ratchet clicking tight + rising electromagnetic hum *(priority telegraph!)* |
| `magnetwench_hook_launch` | `Hook_LaunchAndPull` | 2 | Loud metallic harpoon chain zipping out + clanking heavy winch reel pull |
| `magnetwench_hook_stuck` | `Hook_MissStuck` | 1 | Heavy iron claw wedging into concrete with jammed straining winch grind |
| `magnetwench_chain_snap` | Heavy cuts taut chain | 1 | Crisp snapping taut steel chain whip + electric magnet recoil pop |
| `magnetwench_hit` | `Hit_React` | 2 | Heavy cast-iron winch housing metallic thud |
| `magnetwench_death` | `Death` | 1 | Electromagnet power-down buzz drop + spilling loose iron chain clatter |

#### B9. N6. The Crate-Dropper *(Aerial Cover Bomber — Floor 1)* — `P1`
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `cratedropper_hover_loop` | `Idle` / `Hover_Move` | 1 (loop) | Straining boxy cargo-drone dual-rotor buzz carrying heavy suspended load |
| `cratedropper_drop_telegraph` | `Drop_Telegraph` | 2 | Warning cargo-bay beep-beep + unlatching hydraulic clamp hiss *(priority telegraph!)* |
| `cratedropper_drop_release` | `Drop_Release` | 2 | Heavy iron claw snap open + whistling falling wooden crate/barrel slam |
| `cratedropper_reload` | `Reload` | 1 | Winch cable zipping up + rattling new cargo crate locking into claws |
| `cratedropper_hit` | `Hit_React` | 2 | Tin drone hull dent + swaying cargo chain rattle |
| `cratedropper_death` | `Death` | 1 | Sputtering broken rotor whine spiraling down into scrap crash |

#### B10. N8. The Thumper-Pylon *(Seismic Stomper — Floor 1)* — `P1`
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `thumper_stomp_move` | `Move_Stomp` | 2 | Heavy slow pile-driver mechanical leg thud on concrete |
| `thumper_hoist_windup` | `Slam_HoistWindup` | 2 | Groaning industrial hydraulic piston hoisting massive iron weight upward |
| `thumper_slam_impact_ring` | `Slam_ImpactRing` | 2 | Earth-shaking rhythmic pile-driver slam + booming radial shockwave thump |
| `thumper_retract` | `Slam_Retract` | 1 | Venting pneumatic hiss + clanking steel weight resetting |
| `thumper_jammed` | `Jammed` | 1 | Harsh wedged iron crunch + stuck piston straining buzz |
| `thumper_hit` | `Hit_React` | 2 | Dense solid iron pylon clang |
| `thumper_death` | `Death` | 1 | Blown hydraulic seal hiss + toppling pile-driver column crash |

#### B11. N13. The Scrap-Magpie *(Scrap Thief & Feeder — Floor 1)* — `P1`
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `magpie_fly_loop` | `Fly_Move` / `Carry_Move` | 1 (loop) | Rapid flapping tin-sheet metal bird wings + tiny servo chirps |
| `magpie_swoop_grab` | `Swoop_Grab` | 2 | Sharp diving air whoosh + magnetic beak *CLACK* snatching scrap |
| `magpie_bomb_windup` | `Bomb_Windup` | 2 | High metallic bird caw-chirp + rattling scrap payload charging *(priority telegraph!)* |
| `magpie_bomb_toss` | `Bomb_Toss` | 2 | Whistling thrown scrap bundle drop + sharp shrapnel pop |
| `magpie_feed_drop` | `Feed_Drop` | 1 | Metallic beak unlatching + clattering scrap pile spilling down |
| `magpie_beak_stuck` | `Beak_Stuck` | 1 | Comedic magnet beak *CLANG* stuck to metal + frantic fluttering wing scrapes |
| `magpie_hit` | `Hit_React` | 2 | Tin bird rattle + startled mechanical squawk (+ gold scrap burst if loaded!) |
| `magpie_death` | `Death` | 1 | Sputtering descending tin-wing flutter + hollow metallic crash |

#### B12. N15. The Junk-Hermit *(Living Cover Crab — Floor 1)* — `P1`
| Filename | Anim / Trigger | Vars | Prompt / Recipe |
| :--- | :--- | :---: | :--- |
| `hermit_walk_shuffle` | `Walk` | 1 (loop) | Scraping wooden crate / rusted metal shell dragging on concrete with crab-leg clicks |
| `hermit_peek` | `Peek` | 1 | Subtle creaking lid lifting + two tiny optic-bulb power-up blinks |
| `hermit_slam_windup` | `Slam_Windup` | 2 | Heavy rising shell-heave groan + rattling scrap debris |
| `hermit_slam_impact` | `Slam` | 2 | Heavy slamming crate/dumpster-lid ground thump |
| `hermit_shell_off` | `Shell_Off` | 2 | Loud hollow pop knocking shell flying + startled metallic crab squeal |
| `hermit_naked_run_loop` | `Naked_Run` | 1 (loop) | Frantic tiny skittering bare robot-crab claws scrambling across concrete |
| `hermit_dig_wear` | `Dig` / `Wear_Struggle` | 2 | Scraping scrap pile dig + awkward clanking struggle squeezing into new shell |
| `hermit_death` | `Death` | 1 | Collapsing crab legs + hollow rolling tin lid clatter |

---

### C. Floor 2 Enemies — Hydroponics & Extraction Labs (`P1`)

#### C1. The Pruner *(Assassin / Dasher)*
- `pruner_idle_hydraulic` (loop) — Soft clinical hydraulic hum + dripping sap.
- `pruner_move_stalk` (3) — Crisp spindly brass-leg taps on lab tile.
- `pruner_doublesnap_cue` (`DashSlash_DoubleSnap`, **priority telegraph!**) — Iconic razor-sharp double metallic garden-shear ***SNIP-SNIP***.
- `pruner_dash_xslash` (`DashSlash_DashLoop` + `XCross`) — Blistering air-slice double scissor slash.
- `pruner_bladelock` (`DashSlash_BladeLock`) — Grinding steel scissor friction sparks.
- `pruner_quicksnip` (`QuickSnip_Melee`) — Fast single defensive shear snap.
- `pruner_hit` (3) / `pruner_death` (2) — Blown hydraulic hiss + clattering ivory brass frame.

#### C2. The Sap-Siphon *(Support / Buffer)*
- `siphon_hover_loop` (loop) — Clean sterile hovering glass bell-jar drone hum.
- `siphon_tether_windup` — Rising crystalline emerald charging chime.
- `siphon_tether_loop` (loop) — Pulsing harmonic bio-mint energy beam hum.
- `siphon_tether_break` — Sharp glass electric snap-short-circuit.
- `siphon_glass_crack` (`GlassCrack_Stagger`) — Sharp glass fracture crack + dripping sap.
- `siphon_death_mist` (`Death_HealingMist`) — Dramatic glass shatter + warm sparkling healing mist shimmer.

#### C3. The Bark-Golem *(Heavy / Tank — Robot-Plant Hybrid)*
- `barkgolem_stomp` (4) — Massive hulking bipedal exo-suit thud + creaking tree trunk.
- `barkgolem_block_hit` (`Block_Hit`, 3) — Thick dull wooden slab-shield block thunk + bark chips.
- `barkgolem_shield_break` (`ShieldBreak_Stagger`) — Violent splintering timber shatter + metallic bolt pop.
- `barkgolem_slam_windup` (`Slam_Windup`) — Deep groaning ancient wood tension rising.
- `barkgolem_slam_impact` (`Slam_Impact`) — Colossal overhead slam + flying sharp wood splinters.
- `barkgolem_shield_bash` (`ShieldBash_Swipe`) — Heavy wooden sweep whoosh.
- `barkgolem_death_liberation` (`Death_Liberation`) — Popping steel bolts + peaceful blooming leaves & chimes.

#### C4. The Vial-Hauler *(Ranged Lobber / Hazard Spawner)*
- `vialhauler_strut` (loop) — Rhythmic bird-legged metallic clicks + clinking glass bottles in wire rack.
- `vialhauler_salvo_throw` (3) — Fast bottle juggle whoosh.
- `vialhauler_flask_shatter` (3) — Crisp chemical glass flask shatter + sizzling corrosive vapor hiss.
- `vialhauler_rack_explode` (`RackExplode_Stagger`) — Chain reaction of 4–5 glass bottles exploding at once + wide acid hiss.
- `vialhauler_panic_run` (loop) — Frantic empty wire-cage rattle + flickering headlight buzz.
- `vialhauler_death` (2) — Collapsing rusted ankles + remaining glass shatter.

#### C5. The Pitcher-Mortar *(Bio-Artillery)*
- `pitcher_idle_bubble` (loop) — Viscous translucent acid bubbling + faint lime steam puff.
- `pitcher_aim_creak` (`Aim_Turn`) — Tight creaking brass tripod clamp turning.
- `pitcher_charge_windup` (`Mortar_ChargeWindup`) — Ballooning rubbery inflation + wet *POP* lid snap.
- `pitcher_fire_thoomp` (`Mortar_Fire`, 2) — Deep wet organic mortar *THOOMP*.
- `pitcher_refill` (`Mortar_RefillRecover`) — Slurping organic liquid refill.
- `pitcher_lid_snap` (`Stagger_LidSnap`) — Muffled lid slam + trapped pressurized hiss.
- `pitcher_death` (2) — Wet rupture pop + gentle nectar droplets.

#### C6. The Brood-Hopper *(Spawner / Bio-Mech Leaper)*
- `broodhopper_idle_croak` (2) — Low synthetic rubbery throat-sac croak.
- `broodhopper_leap` (2) — Wet hydraulic spring jump.
- `broodhopper_land_shake` — Heavy wet splash thud + frantic rattling pod shake-off.
- `broodhopper_tadpole_skitter` (loop) — Rapid tiny wet-oily skittering ticks.
- `broodhopper_tadpole_pop` (3) — Punchy small chemical-orange pop explosion.
- `broodhopper_death` — Vermilion balloon pop + fizzling pods.

#### C7. The Glasswing Skimmer *(Fast Aerial Strafer)*
- `glasswing_wings_loop` (loop) — Rapid shimmering translucent stained-glass insect wing buzz.
- `glasswing_laser_lock` — Crisp high-pitched electric-cyan targeting ping *(priority telegraph!)*.
- `glasswing_needle_volley` (3) — Fast thin plasma needle *PEW-PEW-PEW*.
- `glasswing_strafe_dash` (2) — Iridescent airy electric zip.
- `glasswing_death` — Glittering stained-glass wing shatter spiraling down.

#### C8. Floor 2 Boss: **The Conduit-Centipede** *(Multi-Segment Spine)*
- `centipede_slither_loop` (loop) — Rippling metallic wave of 30+ clicking verdigris legs + pressurized sap pulse.
- `centipede_mandible_snap` (`Mandible_SnapLunge`) — Massive snapping industrial pipe-jaws clang.
- `centipede_tail_sweep` (`TailPincer_Sweep`) — Heavy whipping teal-spark pincer arc.
- `centipede_acid_barrage` (`AcidVent_Barrage`) — Pressurized brass vent spray hiss (multiple jets).
- `centipede_segment_break` (`SegmentBreak_Recoil`) — Cracked pressurized glass conduit shattering + explosive mint sap spray.
- `centipede_pipe_dive` / `centipede_pipe_erupt` (`PipeErupt_Ambush`) — Clattering steel pipe-grate slam + massive vertical shockwave burst!
- `centipede_death_liberation` (`Death_Liberation`) — Domino cascade of 8 decoupling armor plates powering down + Floor 2 Plant liberation chime.

#### C9. N10. The Thorn-Rifleman *(Piercing Laser Sniper — Floor 2)* — `P1` *(7 WAVs on disk)*
- `rifleman_scuttle` (`Move_Reposition`) — Brisk tripod metal-leg scuttle on lab tile.
- `rifleman_aim_track` (`Aim_LaserTrack`, loop) — Tense rising precision optical targeting hum.
- `rifleman_lock_chime` (`Rail_LockFlash`, **priority telegraph!**) — Razor-sharp high-pitched crimson sniper lock *PING*.
- `rifleman_rail_fire` (`Rail_FireRecoil`) — Crackling supersonic thorn-railgun blast + metallic bolt recoil.
- `rifleman_aim_break` (`AimBreak_Stagger`) — Shattered lens crack + jarring rail discharge misfire.
- `rifleman_hit` (`Hit_React`) / `rifleman_death` (`Death`) — Crisp lab-steel impact / collapsing sniper tripod clatter.

#### C10. N11. The Aegis-Canister *(Mobile Shield Projector — Floor 2)* — `P1` *(7 WAVs on disk)*
- `aegis_hum_loop` (`Idle`, loop) — Deep steady hexagonal energy-barrier hum.
- `aegis_roll_loop` (`Move_GuardRoll`, loop) — Heavy wheeled brass canister rolling across wet lab floor.
- `aegis_block_zap` (`ShieldBlock_Flare`) — Crisp electric shield absorption *ZAP-CLANG* flaring bright.
- `aegis_pulse` (`Shield_Pulse`) — Expanding electromagnetic repulsion wave *BWOOOM*.
- `aegis_shield_break` (`ShieldBreak_Stagger`) — Dramatic overloading barrier shatter + crackling blue sparks.
- `aegis_hit` (`Hit_React`) / `aegis_death` (`Death`) — Heavy pressurized canister clang / power-down vent collapse.

#### C11. N17. The Valve-Monk *(Pressure Keeper — Floor 2)* — `P1`
- `valvemonk_walk` (`Walk`) — Calm rhythmic brass-boot steps + faint internal steam hiss.
- `valvemonk_valve_grab` (`Valve_Grab`) — Crisp iron hand-clasp locking onto heavy wheel-head.
- `valvemonk_valve_crank_loop` (`Valve_Crank`, loop) — Squeaking rhythmic rusty valve wheel turning + building pipe pressure groan.
- `valvemonk_vent_blast` (Floor vent eruption, 2) — Punchy scalding steam-vent burst erupting from lab grate.
- `valvemonk_valve_reverse` (`Valve_Reverse`) — Sharp metallic gear-reversal *CLUNK* + golden back-pressure whistle.
- `valvemonk_wheel_spin_free` (`Wheel_Spin`) — Rapid free-spinning brass wheel whirring loosely while exposed.
- `valvemonk_death` (`Death`) — Long escaping steam whistle fading down + clanking brass wheel drop.

#### C12. N19. The Mirror-Lily *(Angle Maker — Floor 2)* — `P1`
- `mirrorlily_drift_loop` (`Idle` / `Drift_Move`, loop) — Ethereal hovering stained-glass pad hum + faint crystal shimmer.
- `mirrorlily_reflect_chime` (`Mirror_Hold` reflection, 2) — Pure musical prismatic mirror *PING-ZING* bending a laser/needle!
- `mirrorlily_turned_spin` (`Turned`) — Quick whistling glass-disc rotation locking onto an enemy angle.
- `mirrorlily_flash_windup` (`Flash_Windup`) — Rising focused sunlight-lens whine *(priority telegraph!)*.
- `mirrorlily_flash_fire` (`Flash_Fire`) — Crisp blinding solar glare beam snap.
- `mirrorlily_crack_daze` (`Crack_Daze`) — Sharp spiderwebbing mirror glass crack + dizzy crystalline warble.
- `mirrorlily_mend_chime` (`Mend`) — Warm shimmering glass-fusion chime sealing fractures.
- `mirrorlily_death` (`Death`) — Glittering mirror pad shattering into musical glass shards.

---

### D. Floor 3 Enemies — The Sovereign Conservatory (`P2`)

#### D1. The Lotus-Tender *(Elite Healer / Solar Buffer)*
- `lotustender_idle_pollen` (loop) — Serene crystalline solar chime shimmer.
- `lotustender_sanctuary_open` — Blooming lotus petal unfurl + warm golden-mint chord swell.
- `lotustender_sanctuary_loop` (loop) — Pulsing radiant healing sanctuary drone.
- `lotustender_glass_wilt` (`GlassBreak_Wilt`) — Cracking blue water cylinder draining with sad drooping chime.
- `lotustender_death` — Graceful folding porcelain legs + lotus breeze fade.

#### D2. The Bio-Vat Sentinel *(Beam Turret / Breakable Tank)*
- `biovat_turret_track` (loop) — Smooth precision servo tracking whine.
- `biovat_laser_charge` — Rising piercing crimson targeting beam lock *(priority telegraph!)*.
- `biovat_laser_fire_loop` (loop) — Roaring sustained plasma laser beam sizzling concrete.
- `biovat_laser_cooldown` — Sharp venting white steam hiss.
- `biovat_tank_shatter` (`TankBreak_ShortCircuit`) — Huge aquarium glass explosion + rushing water splash + violent electric short-circuit zap!
- `biovat_death` — Fizzling broken electronics in shallow water.

#### D3. The Prism-Scarab *(Reflective Tank / Beam-Splitter)*
- `scarab_chrome_shimmer` — Subtle high-tech harmonic prism hum.
- `scarab_reflect_deflect` (3) — Musical crystalline rainbow deflect chime *(projectiles bounced!)*.
- `scarab_prism_open` — Heavy jewel-shell mechanical click wide open.
- `scarab_prism_beam_loop` (loop) — Spinning 4-way chromatic beam resonance.
- `scarab_close_snap` — Satisfying precision jewel snap shut.
- `scarab_flip_stagger` — Cracked chrome shell clatter exposing soft core.

#### D4. The Canopy-Crawler *(Mobile Bunker / Terrain Walker)*
- `crawler_stomp` (4) — Heavy cobalt quadruped hydraulic stomp.
- `crawler_antenna_ping` — Warm pulsing Morse-like radar ping calling reinforcements.
- `crawler_sporewall_blast` — Deep grill-jaw knockback air blast + spore cloud puff.
- `crawler_thorn_needle` (3) — Snappy dart-shooting roof succulent needles.
- `crawler_terrarium_break` — Giant rectangular glass dome shattering open!

#### D5. The Shear-Stag *(Elite Duelist — Floor 2/3)*
- `shearstag_mandible_clack` (2) — Menacing heavy heated steel mandible clacks.
- `shearstag_charge_grind` — Searing white-gold grinding sparks + rising furnace-oil whine.
- `shearstag_pincer_slam` — Brutal heavy scissor clamp + molten ground-crack crunch.
- `shearstag_floor_stuck` — Heavy blades wedged in stone venting orange steam hiss.

#### D6. The Maw-Weaver *(Feral Bio-Hybrid Elite)*
- `mawweaver_tendril_snap` (3) — Wet snapping carnivorous flytrap whip *CHOMP*!
- `mawweaver_telegraph_crouch` — Low feral hissed exhale + simultaneous trap-mouth clicks.
- `mawweaver_claw_rend` (2) — Fast tearing organic ink-slash whip.
- `mawweaver_death_collar_snap` — Heavy metal restraint collar breaking open + serene emerald breeze exhale.

#### D7. Floor 3 Boss: **The Sovereign Glasshouse** *(Apex Bio-Core Guardian)*
- `glasshouse_intro` — Cathedral-scale resonant glass bell tone + awakening hydraulics.
- `glasshouse_p1_beam_sweep` — Massive dual-channel cyan-crimson sweeping plasma laser.
- `glasshouse_p1_shield_rotate` (loop) — Shimmering prismatic glass barrier rotation.
- `glasshouse_p2_dome_crack` — Monumental spiderwebbing glass fracture groan echoing across the hall + rain of emerald sap!
- `glasshouse_p2_tendril_erupt` (3) — Shattering steel grate + giant wet flytrap tendrils bursting upward.
- `glasshouse_p3_dome_shatter` — **Signature Moment:** Slow-motion deafening cathedral glass explosion + frantic tearing vines & failing alarms!
- `glasshouse_death_liberation` — Collapsing steel into hushed blooming garden chord + luminous golden Heart-Tree Seed chime.

#### D8. N2. The Pollen-Gyro *(Orbiting Seed-Ring — Floor 3)* — `P2`
- `pollengyro_hover_loop` (`Idle_Hover`, loop) — Smooth spinning gyroscope hum + gentle orbiting pollen pod chime.
- `pollengyro_orbit_contract` (`Orbit_Contract`) — Rising taut harmonic whirr pulling orbiting pods tightly inward *(priority telegraph!)*.
- `pollengyro_orbit_burst_ring` (`Orbit_BurstRing`) — Explosive botanical ring pop launching radial pollen wave.
- `pollengyro_pod_break` (`PodBreak_Recoil`, 2) — Crisp hollow seed-pod shatter + wobbling gyro recoil.
- `pollengyro_hit` (`Hit_React`) / `pollengyro_death` (`Death`) — Brittle brass-and-glass chime hit / spinning gyro toppling down.

---

### D-F4. Floor 4: The False Desert Enemies & Boss (`Floor4_FalseDesert_AssetBible.md`) — `P2`

> **Sonic Palette:** Dry bleached steel, shifting ground-glass sand, hollow cactus wood, taut cable/leather creaks, pressurized trapped water, and blinding solar-lamp hum. Contrasts sharply with Floor 1's wet rust and Floor 3's cathedral glass.

#### F4-1. 19. The Cholla-Burr *(Swarm / Sticky Burrs — `enemies_f4/cholla_burr/`, 8 cues — ✅ On Disk & Wired)*
- `cholla_scuttle_loop` (`Scuttle`, loop) — Quick dry spiny skittering footsteps across packed desert sand.
- `cholla_throw_windup` (`Throw_Windup`) — Tight bristling cactus spine rattle coiling back *(telegraph)*.
- `cholla_throw` (`Throw`) — Snappy dry botanical flick launching a thorny burr through the air.
- `cholla_burr_stick` (`clinging_burrs.gd`) — Sharp prickly velcro-like thorn snag latching onto wood/bark.
- `cholla_burr_shake` (`clinging_burrs.gd`) — Brisk rattling shake-off flicking clinging burrs outward onto enemies.
- `cholla_regrow` (`Regrow`) — Wet fibrous popping and stretching as fresh cactus pads sprout back.
- `cholla_hit` (`Hit_React`) / `cholla_death` (`Death`) — Dry hollow cactus thwack / collapsing spiny husk scattering on sand.

#### F4-2. 20. The Tumble-Drone *(Roller / Hit-It-Back — `enemies_f4/tumble_drone/`, 8 cues — ✅ On Disk & Wired)*
- `tumble_drift_loop` (`Drift`, loop) — Light dry breeze rustling a wire-and-twig tumbleweed frame across sand.
- `tumble_roll_windup` (`Roll_Windup`) — Revving internal flywheel whine + rattling wire cage bracing along the lane *(priority telegraph!)*.
- `tumble_roll_loop` (`Roll_AttackLoop`, loop) — Rapid rumbling rolling cage kicking up gritty sand spray.
- `tumble_stop` (`Roll_Stop`) — Skidding sandy brake scrape and springy wire bounce to a halt.
- `tumble_hit_back` (`tumble_drone_enemy.gd`) — Satisfying resonant metallic *THWACK-RICOCHET* sending the drone bowling back into enemies!
- `tumble_dizzy_loop` (`Dizzy`, loop) — Wobbling off-balance wire rattle and sputtering servo chirp during the 1.8s punish window.
- `tumble_hit` (`Hit_React`) / `tumble_death` (`Death`) — Hollow wire-frame dent / snapping twigs and unwinding spring collapse.

#### F4-3. 21. The Saguaro-Bruiser *(Heavy / Breakable Arms — `enemies_f4/saguaro_bruiser/`, 9 cues — ✅ On Disk & Wired)*
- `bruiser_stomp_loop` (`Walk`, loop) — Heavy weighted desert-giant footsteps crunching deep into sand.
- `bruiser_hook_windup` (`Hook_Windup`) — Creaking fibrous cactus trunk twisting back with hydraulic tension.
- `bruiser_hook_swing` (`Hook`) — Massive low sweeping brawler hook whooshing through dry air.
- `bruiser_slam_windup` (`Slam_Windup` / `Clap_Windup`) — Heavy groan of both giant arms hoisting overhead *(priority telegraph!)*.
- `bruiser_slam_impact` (`Slam`) — Thunderous ground-shaking cactus-club slam erupting sand and stone.
- `bruiser_clap` (`Clap`) — Concussive two-armed thunderclap shockwave crushing everything in front.
- `bruiser_arm_break` (`Arm_Break`) — Dramatic snapping wet-wood fracture + steel brace shearing off as an arm breaks permanently!
- `bruiser_hit` (`Hit_React`) / `bruiser_death` (`Death`) — Thick fibrous thud / towering cactus-mech toppling heavily onto sand.

#### F4-4. 22. The Night-Cereus *(Shade Hunter — `enemies_f4/night_cereus/`, 8 cues — ✅ On Disk & Wired)*
- `cereus_glide_loop` (`Walk`, loop) — Soft hushed gliding rustle seeking out blue Noon shade strips.
- `cereus_open` (`Open`) — Unfurling nocturnal crystalline petals with an eerie resonant desert bloom chime.
- `cereus_aim` (`Aim`) — Focused high-mid shimmering floral lock charging a 5-petal fan *(telegraph)*.
- `cereus_fire` (`Fire`) — Crisp whip-like burst firing five razor-sharp nocturnal petals outward.
- `cereus_close` (`Close`) — Heavy armored bud plates folding tightly shut with a dull stony click.
- `cereus_wilt` (`Wilt`) — Sizzling sunburnt hiss and drooping hollow sigh when caught open by Noon!
- `cereus_hit` (`Hit_React`) / `cereus_death` (`Death`) — Porcelain-and-bark knock / dry crumbling petals drifting away.

#### F4-5. Floor 4 Boss: **B4 — The Oasis Engine** *(Pumpjack Welwitschia — `bosses/oasis/`, 23 cues — ✅ On Disk & Wired; see [`Floor4_BossSoundList.md`](Floor4_BossSoundList.md))*

| Phase | Filename | Sec | Trim / Loop | Trigger / State | Generation Prompt |
| :--- | :--- | :-: | :-: | :--- | :--- |
| **All** | `oasis_intro.wav` | 4 | 3.2s | `Intro_Awaken` | Huge old oil pump engine coughing and starting up, metal groaning, then two heavy leafy slams on sand, game boss intro |
| **All** | `oasis_pump_loop.wav` | 5 | loop 4.8s | `Idle` | Slow heavy pumpjack working, creaking steel beam, deep piston thump, water sloshing in tanks, seamless loop |
| **All** | `oasis_leaf_windup.wav` | 1 | 1.0s | `Leaf_Sweep` / `Leaf_Slam` windup | Thick leather strap and steel cable stretching tight, rising creak, tension, no impact |
| **All** | `oasis_leaf_sweep.wav` | 1 | 0.8s | `Leaf_Sweep` active | Massive heavy whoosh of a giant leaf sweeping low over sand, wide and fast, sand spray |
| **All** | `oasis_leaf_slam.wav` | 1 | 0.9s | `Leaf_Slam` impact | Giant wet leaf slapping hard on sand, deep thud with a leathery crack |
| **All** | `oasis_drill_rumble.wav` | 2 | 1.6s | `Drill_Slam` tracking | Large drill grinding underground, muffled rumble getting closer and louder, no ending hit |
| **All** | `oasis_drill_burst.wav` | 1 | 1.0s | `Drill_Slam` burst | Steel drill bursting up through sand and stone, sharp explosive crunch, debris |
| **All** | `oasis_drill_stuck.wav` | 2 | 2.0s | `Drill_Slam` stuck punish | Machine straining to pull out a jammed drill, motor whining and slipping, metal squeaks |
| **All** | `oasis_drill_free.wav` | 1 | 0.6s | `Drill_Slam` pull-free | Drill popping free with a metal clank and falling sand, short |
| **All** | `oasis_stagger.wav` | 2 | 1.8s | `Stagger` | Huge pump losing balance, collapsing metal clang, steam hiss, engine stalling |
| **P2** | `oasis_p2_storm_call.wav` | 3 | 2.4s | `Storm_Call` | Giant fan spinning faster and faster, wind rising into a roaring sandstorm |
| **P2** | `oasis_p2_storm_loop.wav` | 6 | loop 6.0s | `Steam_Jets` | Sandstorm wind with hissing sand, faint gurgling water moving underground, seamless loop |
| **P2** | `oasis_p2_dive.wav` | 1 | 0.9s | *(unused since the boss stays above ground)* | Heavy machine sinking fast into sand, sucking swoosh, sand pouring in |
| **P2** | `oasis_p2_burst_warning.wav` | 1 | 1.0s | `Steam_Jets` warning | Water pressure rising in a pipe, rattling bubbles climbing in pitch, clear warning, no explosion |
| **P2** | `oasis_p2_burst.wav` | 2 | 1.4s | `Steam_Jets` start | Powerful geyser of water and sand exploding out of the ground, deep boom |
| **P2** | `oasis_p2_flushed_out.wav` | 2 | 1.8s | `Overheat` | Big machine thrown out of the sand, metal crash, water gushing out, wind dying down |
| **P3** | `oasis_p3_tanks_crack.wav` | 2 | 1.2s | `Rain_Break` crack | Thick glass water tank cracking under pressure, spreading creaks, building up, no final shatter |
| **P3** | `oasis_p3_tanks_burst.wav` | 2 | 2.0s | `Rain_Break` shatter | Two large glass tanks shattering, huge splash of water, glass falling |
| **P3** | `oasis_p3_rain_loop.wav` | 8 | loop 8.0s | `oasis_weather.gd` | Steady rain falling on mud and puddles, soft, no thunder, seamless loop |
| **P3** | `oasis_p3_leaf_stuck.wav` | 1 | 1.0s | `Leaf_Stuck` punish | Heavy wet squelch, something big sinking into thick mud with suction |
| **P3** | `oasis_p3_spout.wav` | 2 | 1.4s | `Spout` | Pump forcing out two strong jets of water, pressurised spurts, wet hiss |
| **P3** | `oasis_p3_drop_splash.wav` | 1 | 0.5s | `oasis_water_drop.gd` | Single big water drop splashing on mud, short |
| **End** | `oasis_death_liberation.wav` | 5 | 4.5s | `Death_Liberation` | Big pump engine grinding to a halt, last metal groan, then gentle magical bloom of plants and light rain, hopeful |

#### F4-Planned (Future Enemies — Not Modeled Yet)
- **23. Agave-Century** *(25s Solar-Bloom Timer)* — Future cues: `agave_charge_loop`, `agave_bloom_blast`, `agave_death`.
- **24. Lithops-Mine** *(2m Living-Stone Proximity Trap)* — Future cues: `lithops_open_arm`, `lithops_burst`.

---

### E. Hub NPCs & World Landmarks (`BaseLevel_RatVillage_AssetList.md`) — `P1`

| Entity | Filenames | Sound Notes |
| :--- | :--- | :--- |
| **Mother / Last Tree** | `hub_tree_hum_loop`, `hub_tree_whisper` (3), `hub_biospring_loop` | Deep comforting ancient wood resonance, soft turquoise water ripples, ethereal breathy whispers |
| **Blacksmith Rat** | `hub_blacksmith_anvil` (3), `hub_blacksmith_chitter` (3), `hub_blacksmith_upgrade` | Crisp tiny hammer clink on scrap iron, cozy expressive rat squeak-chitter, satisfying forged-iron fanfare |
| **Shaman Rat** | `hub_shaman_chimes` (loop), `hub_shaman_chitter` (3), `hub_shaman_mask_equip` | Hanging wood/bone wind chimes, warm mystical flute-like rattle, hollow wooden mask resonance |
| **Seed Trade Stall** | `hub_stall_coins` (2), `hub_stall_sack` | Clinking scrap gears & rustling dry seed pouches |
| **Rat Village Props** | `hub_lantern_flicker` (loop), `hub_tarp_wind` (loop) | Gentle warm fire-lantern crackle, soft canvas tent flap |
| **Subterranean Run Tunnel** | `hub_tunnel_rumble` (loop), `hub_elevator_clank` | Distant megastructure air shaft wind + heavy shortcut elevator iron gate |
| **Freed Floor Plants** | `plant_liberate_chime` (3) | Uplifting warm harmonic botanical chord ascending per floor |

---

### F. Global Shared Combat, UI & Ambient Audio

#### F1. Shared Combat Feedback (`P0`)
- `shared_glass_crack` (2) / `shared_glass_shatter` (3) — Signature *Forest Return* glass-break loop!
- `shared_armor_deflect` (3) — Metallic ricochet *CLANG*.
- `shared_robot_death` (3) — Electrical short-circuit arc + collapsing tin/scrap rattle.
- `shared_hybrid_liberate` (3) — Sparks fading into rising gentle sparkling leaf/petal chime.
- `shared_pickup_scrap` (3) — Crisp weighty metallic gear clink.
- `shared_pickup_seed` (3) — Bright magical bio-mint pop chime.
- `shared_player_low_hp_pulse` (loop) — Muffled tense organic heartbeat + faint glass stress hum.
- `shared_hitstop_subthud` (2) — Clean `50–80 Hz` sub-bass punch reinforcing heavy impacts.
- `noon_warning` *(Floor 4 Noon Cycle — `3.0s`, currently borrows `biovat_laser_charge.wav`)* — Overhead solar-lamp ballast warming up with a rising golden electrical hum and crane creak.
- `noon_flare` *(Floor 4 Noon Cycle — `2.5s`, currently borrows `glasshouse_p1_beam_sweep.wav`)* — Blinding dry heat-lamp solar surge roasting sand with a hot shimmering hiss.

#### F2. UI & HUD SFX (`UIAndHUDElementCatalog.md` — `P0`)
- `ui_hover` — Soft damp wooden tick / subtle brass click.
- `ui_confirm` — Crisp tactile latch click + gentle emerald resonance.
- `ui_back` — Muted reverse wooden knock.
- `ui_tab_switch` — Quick sliding metal-binder card click.
- `ui_boon_open` — Expanding glowing glass-capsule blossom chord.
- `ui_boon_choose` — Uplifting rising botanical chime + soft thump.
- `ui_trade_forge` — Heavy metallic anvil strike + coin/gear drop.
- `ui_trade_mask` — Resonant hollow wooden drum + spirit chime.
- `ui_trade_denied` — Dull double-thud rusted lock buzz.
- `ui_banner_reabsorbed` — Deep tragic hollow tree-root horn + fading wind.
- `ui_banner_cleared` — Bright resolute brass-and-leaf victory chord.

#### F3. Ambient Beds & Music Direction (`P1–P2`)
- **Rat Society Hub (`amb_hub_rat_village.ogg`):** Warm crackling lanterns, gentle bio-spring trickle, muffled distant machinery. Music: cozy plucked acoustic/kalimba + warm low drones.
- **Floor 1 — Trashbin (`amb_floor1_trashbin.ogg`):** Cavernous echoing metal drip, distant compactor groans, faint draft wind. Music: gritty industrial percussion + dusty bass synth.
- **Floor 2 — Hydroponics (`amb_floor2_hydroponics.ogg`):** Pressurized water pipes, humming fluorescent/glass lights, steady drip echo. Music: tense pulsing modular synth + sharp metallic percussion.
- **Floor 3 — Sovereign Conservatory (`amb_floor3_conservatory.wav`):** Cathedral glass wind reverb, subtle shimmering drones, humming prism arrays. Music: soaring crystalline synth + orchestral strings colliding with dark industrial hits.
- **Floor 4 — The False Desert (`amb_floor4_desert.wav`, pending — currently borrows Conservatory):** Dry wind-machine draft across ground-glass sand, faint overhead sun-lamp ballast buzz, hollow stage-set creaks.
- **Floor 4 Boss Music (`music_boss_oasis.wav`, pending — currently borrows Harvester):** Driving desert-industrial percussion + deep rhythmic pumpjack bassline that swells into hopeful rain-soaked strings on Phase 3 liberation.

---

## 5. Production Priority Summary

| Phase | Scope | Unique SFX Files | Status |
| :--- | :--- | :---: | :--- |
| **`P0` (Vertical Slice)** | Tank (20) + Floor 1 Enemies & *Harvester* (78) + Shared (13) + UI (11) | **122** | ✅ 100% SA3 Generated & Wired |
| **`P1` (Alpha)** | Floor 2 Enemies & *Conduit-Centipede* (74) + Hub NPCs (9) + Ambience (4) + Music (2) | **89** | ✅ 100% SA3 Generated & Wired |
| **`P2` (Floors 3 & 4 + All Forms)** | Floor 3 Enemies & *Glasshouse* (44) + Rose/Stalker/Sprout/Generic Forms (49) + Floor 4 Enemies (33) + *Oasis Engine* (23) + F4 Ambience/Music/Noon (4) | **159** | ✅ **159 / 159 (100%)** SA3 Generated & Wired |

> [!TIP]
> **Fastest 30-Minute Win:** Generate just **Tank Combo 1–3, Root-Step Dash, Timber-Breaker Charge/Slam, Root-Slam, Glass-Break, Scrap/Seed Pickups, and UI Hover/Confirm** in ElevenLabs SFX, drop them in `forest-return/assets/audio/`, and trigger them straight from `CombatJuiceController._on_vfx_event()`! That single afternoon pass will make *Forest Return* feel 5× heavier immediately.
