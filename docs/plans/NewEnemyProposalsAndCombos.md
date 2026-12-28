# Forest Return — New Enemy Combat Systems & Combo Proposals

> **Goal:** Expand the roster beyond dash/lunge-into-player patterns by introducing **8 genuinely distinct non-dash combat systems** (**12 new enemy proposals**) plus **10 tactical enemy combo recipes** pairing ranged, melee, control, and support units.  
> **Related Docs:** [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md) · [EnemyCombatAndAnimationGuide.md](EnemyCombatAndAnimationGuide.md) · [ideia.md](ideia.md)

---

## 1. Diagnosis: Why the Current Roster Feels Dash-Heavy

Auditing the existing 18 non-boss enemies in [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md) shows that **8 of 18 (~44%)** rely primarily on rushing, leaping, or dashing at the player:

| Existing Dash / Lunge Cluster | Primary Movement Pattern |
| :--- | :--- |
| `01` The Compactor | Leap-bite lunge / eats scrap, then lobs a three-piece spread |
| `02` The Weed-Wacker | Straight-line charge dash into player |
| `04` The Scrap-Isopod | Curled pinball roll (can be batted back into enemies) / close-range Shell Slam |
| `06` The Pruner | Diagonal X-dash slash |
| `11` The Brood-Hopper | Leap onto player & shake off pods |
| `12` The Glasswing Skimmer | Strafe-dash reposition + needle volley |
| `17` The Shear-Stag | Pincer rush lunge |
| `18` The Maw-Weaver | Lunge claw-rend |

### What We Are Missing (8 Fresh Combat Systems)
1. **Orbital / Bullet-Pattern Spacing** — geometric rotating projectiles rather than homing shots or dashes.
2. **Pull / Tether / Displacement** — yanking the player *toward* a hazard or *into* a melee partner.
3. **Terrain & Wall Builders** — temporarily reshaping arena geometry to cut escape routes.
4. **Delayed Trap / Minefield Sequencing** — planting timed floor hazards that turn movement into a puzzle.
5. **Line / Ring Wave Pulses** — expanding shockwave rings or traveling floor fissures requiring dash-through timing.
6. **Stationary Sniper / Sightline Control** — long-range piercing rails with slow laser lock-ons and recoil windows.
7. **Defensive Aura / Cover Relay** — directional energy shields or orbiting guard drones protecting ranged backliners.
8. **State-Swap / Mimicry & Counter-Stance** — enemies that *punish reckless attacking* and reward reading their posture before swinging.

---

## 2. Proposed New Enemies (**12 Archetypes**, Zero Dash-Into-Player Loops)

### System 1: Orbital & Geometric Projectile Control

#### N1. **The Sprinkler-Spire** *(Floor 1 — Rotating Turret)*
- **Concept:** A rusted, squat lawn-sprinkler turret welded onto a busted oil drum, topped with 3 spinning brass spray nozzles and a pressurized moss reservoir.
- **Combat System:** *Rotating Bullet-Fan (No Movement)*
  - Plants dead-center or in corners; spins slowly firing **3 staggered spiraling streams** of low-speed toxic-lime droplets (`#AEE81E`).
  - **Telegraph (0.7s):** Nozzles rattle loudly, pressure gauge spikes red, and 3 dashed floor lines show the starting fire angles.
  - **Counter / Punish:** Overheats after 2 full rotations (`1.4s` vent steam pause with exposed brass core). Players weave *between* the streams instead of dodging straight lines.
- **Visual Hook:** Weathered ochre-rust `#8F5A2E`, brass nozzles `#A6894A`, lime spray `#AEE81E`.
- **3-Form Matchup:** **Fast** weaves effortlessly through gaps; **Mid** pokes between rotations; **Strong** rushes in during overheat or knocks nearby Compactors into its spin zone!

#### N2. **The Pollen-Gyro** *(Floor 3 — Orbiting Ring Shooter)*
- **Concept:** A sleek ceramic-white & sunflower-gold floating gyroscope housing a trapped dandelion core that spins 4 tiny glass seed-pods in a halo around itself.
- **Combat System:** *Expanding/Contracting Orbit Ring*
  - Maintains strict mid-distance (never charges). Slowly shifts its 4 orbiting seed-pods **inward (shielding)** then **flings them outward** in an expanding radial ring with clear safe gaps.
  - **Telegraph (0.6s):** Orbit radius tightens rapidly and pods flash bright solar gold (`#FFD447`).
  - **Glass-Break:** Shattering 2 pods breaks its ring symmetry and opens a permanent safe quadrant until destroyed.
- **Visual Hook:** Ceramic white `#ECE9DF`, gold `#FFD447`, cyan-aqua glow `#6EEBFF`.

---

### System 2: Displacement, Grapple & Pull Mechanics

#### N3. **The Magnet-Wench** *(Floor 1 — Stationary Puller)*
- **Concept:** A chunky industrial scrap-crane winch bolted to a tripod base with a glowing orange-copper electromagnet claw on a heavy chain.
- **Combat System:** *Harpoon Hook & Drag (Pulls Player, Never Dashes!)*
  - Fires a slow, readable **magnetic chain hook** toward the player. If it connects, it **reels the player inward** into close-range ambushers (or across floor hazards!).
  - **Telegraph (0.65s):** Coil spins up emitting buzzing orange sparks (`#FF9E2C`) and projects a thin straight chain-target line.
  - **Counter / Punish:** Dodging laterally makes the claw bury into the floor for `1.3s`, letting players cleave the exposed winch gear—or **baiting a Weed-Wacker/Compactor** right in front of the hook!
- **Visual Hook:** Soot iron `#2E2A28`, hazard ochre `#B88635`, magnet orange `#FF7A22`.

#### N4. **The Root-Snare** *(Floor 2 — Floor-Bound Tether Ambush)*
- **Concept:** A metallic hydro-pot cracked open by thick glowing vine-cables that burrow flush under floor grates.
- **Combat System:** *Temporary Root / Slow Tether*
  - Never moves. Periodically sprouts **3 dark green vine-clamps** directly beneath the player's predicted path. Getting snared briefly **locks movement** (can still attack & dash *out* with 1 dash charge!) while nearby ranged enemies line up a shot.
  - **Telegraph (0.75s):** Cracked emerald-green floor rings bubble up right where the snare will erupt.
  - **Counter / Punish:** One heavy **Strong** cleave or dash snaps the vine tether instantly, turning it into a brief stun pulse on nearby enemies.
- **Visual Hook:** Lab slate `#314454`, hydro-mint `#4DFFBE`, dark vine `#2F5935`.

---

### System 3: Terrain & Wall Builders

#### N5. **The Hedge-Fencer** *(Floor 2 — Barrier Weaver)*
- **Concept:** A slender brass-and-slate gardening bot carrying twin spool-reels of glowing barbed wire-vines.
- **Combat System:** *Dynamic Line-Wall Spawner*
  - Instead of attacking the player directly, it **slowly backs away** and stretches a **glowing 4m laser-hedge barrier** across the room, cutting off escape paths and trapping the player with melee brawlers!
  - **Telegraph (0.8s):** Drops two glowing anchor stakes (`#FF2A5F`) with a faint connecting line before the barbed barrier snaps live.
  - **Counter / Punish:** Striking *either* anchor stake shatters the entire wall instantly (1–2 hits), releasing a small burst of sparks that stuns enemies standing next to it!
- **Visual Hook:** Lab steel `#3E5C76`, brass spools `#A6894A`, crimson-wire glow `#FF2A5F`.

#### N6. **The Crate-Dropper** *(Floor 1 — Aerial Clutter Bomber)* — ✅ in the game
- **As built:** disc follows the player for 0.7 s, then locks; the load lands about 0.8 s later. Every third load is an oil barrel (wider disc, no cover). A heavy hit, or 26 damage in lighter hits, shakes the load off: it then hurts enemies only. Empty, it hangs low for 1.6 s (2.5 s after a miss) and takes 35% more damage. At most four dropped crates stand at once, and two drones never drop within 1.6 s of each other. Numbers: `resources/enemies/crate_dropper/crate_dropper_drop.tres`. Encounter: *Special Delivery*.
- **Concept:** A chugging, boxy rusted quad-rotor cargo drone carrying a dangling compacted scrap cube on a frayed winch cable.
- **Combat System:** *Drop-Cover & Crush Zone*
  - Hovers lazily overhead, locks onto the player's spot, and **drops a heavy scrap crate** that deals crush damage *and remains on the floor as temporary physical cover* until smashed!
  - **Telegraph (1.0s):** Huge crisp square shadow + dashed ochre landing outline fills gradually on the floor.
  - **Tactical Twist:** Players can use its dropped crates as **cover against ranged snipers**, OR lure it into dropping crates right on top of a **Weed-Wacker** or **Mulch-Spitter**!
- **Visual Hook:** Dull olive `#5D7346`, hazard ochre `#C88A2E`, warning shadow `#1A1714`.

---

### System 4: Delayed Trap & Chain-Reaction Minefields

#### N7. **The Spore-Buzzer** *(Floor 2 — Walking Mine-Layer)*
- **Concept:** A plump, brass-shelled hovering bumblebee-bot trailing a cluster of ticking amber pollen-mines from its belly.
- **Combat System:** *Proximity Mine Carpet (Flees Player)*
  - Actively **runs away** from the player while dropping **timed hexagonal proximity mines** behind it that arm after `1.2s` and detonate in a glowing cross-blast if stepped near.
  - **Telegraph (0.6s):** Armed mines beep faster and expand a crisp coral-orange radius ring (`#FF6B2B`).
  - **Chain-Reaction Fun:** Knocking an enemy into an armed mine—or hitting a mine from range—triggers a **domino explosion** damaging *both* enemies and fragile glass vats!
- **Visual Hook:** Aged brass `#B8924A`, matte charcoal `#222426`, mine glow `#FF6B2B`.

---

### System 5: Expanding Ring & Traveling Ground Waves

#### N8. **The Thumper-Pylon** *(Floor 1 — Seismic Stomper)* — ✅ in the game
- **As built:** plants itself near the player and repeats one unchanging beat: 0.85 s hoist, slam, 1.1 s retract. The weight does 20 damage within 2.1 m; two rings then roll out to 7.5 m for 12, and one slam hurts a player only once. The first ring tosses Compactors and turns rolling Isopods on the player. A heavy hit, or 26 damage during one hoist, jams the weight for 2.4 s (50% more damage taken) and sends out a gold ring that only hurts enemies. Two pylons never hoist within 1 s of each other. Numbers: `resources/enemies/thumper_pylon/thumper_pylon_beat.tres`. Encounter: *Pinball Beat*. Model: `ClaudeModels/N8_TheThumperPylon_Claude.blend`.
- **Concept:** A tall, top-heavy hydraulic pile-driver automaton on three braced piston-legs with a heavy warning beacon on top.
- **Combat System:** *Concentric Shockwave Rings (Rhythm Jump/Dash)*
  - Walks slowly to a central tile, anchors down, and slams its central piston—sending out **2 concentric ground shockwave rings** (`#FFAE33`) like a stone dropped in water.
  - **Telegraph (0.85s):** Piston hoists high while 2 amber rings pulse downward toward the floor impact point.
  - **Counter / Punish:** Dash **through** the expanding ring (invulnerability frames) to close in during its `1.1s` piston-retract animation.
- **Visual Hook:** Industrial concrete-grey `#5C544E`, hazard yellow `#B88635`, shockwave `#FFAE33`.

#### N9. **The Conduit-Stomper** *(Floor 3 — Linear Ground-Fissure Mage)*
- **Concept:** A tall ceramic-white & cobalt-blue bipedal tesla-bot wired with twin lightning-coil backpacks.
- **Combat System:** *3-Lane Traveling Lightning Waves*
  - Stays firmly at mid-range and stomps to send **3 diverging straight-line energy fissures** (`#00E5FF`) racing smoothly across the floor (giving generous safe lanes between them).
  - **Telegraph (0.7s):** Raises both cobalt coils; 3 crisp cyan lane markers flash along the ground before the waves launch.
  - **Counter / Punish:** Side-step into a safe gap *between* the lanes and punish its brief cool-down discharge.
- **Visual Hook:** Ceramic white `#ECE9DF`, cobalt `#2456A8`, electric cyan `#00E5FF`.

---

### System 6: Stationary Sniper & Sightline Control

#### N10. **The Thorn-Rifleman** *(Floor 2/3 — Precision Laser Sniper)*
- **Concept:** A tall, spindly dark-steel botanical sharpshooter perched on collapsible tripod legs, cradling a long translucent glass rail-rifle loaded with a glowing thorn-needle.
- **Combat System:** *High-Speed Piercing Railshot (Zero Chase)*
  - Takes a corner position far from the player. Projects a **thin crimson tracking laser** that slows to a crawl, **snaps bright white-crimson**, and fires a blazing piercing rail-thorn after a sharp chime!
  - **Telegraph (1.2s total):** `0.9s` slow tracking red laser → `0.3s` locked blinding white beam (dodge window).
  - **Friendly-Fire Bonus:** Dodging right as the laser locks can let it **pierce straight through a Bark-Golem's shield or shatter a Sap-Siphon**!
- **Visual Hook:** Off-white `#DDD8CC`, dark steel `#2B353B`, rail crimson `#FF2442`.

---

### System 7: Directional Shielding & Guard Relay

#### N11. **The Aegis-Canister** *(Floor 2 — Mobile Shield Projector)*
- **Concept:** A squat, wide-tracked brass-and-slate generator cart projecting a broad curved **translucent aqua riot-shield wall (`3.5m` wide)** directly in front of itself.
- **Combat System:** *Protective Phalanx Wall (Defends Backliners)*
  - Moves *between* the player and high-value ranged allies (like **Mulch-Spitter**, **Thorn-Rifleman**, or **Sap-Siphon**), facing the player to absorb frontal projectiles & light strikes.
  - **Telegraph:** Shield hums brighter cyan (`#40C4FF`) on block and sparks back at frontal hits.
  - **Counter / Punish:** **Never dashes.** Players must **flank behind** its slow turn-rate (**Fast**), arc lobbed/AoE pressure around it (**Mid**), or **shatter the generator** with a heavy guard-break (**Strong**).
- **Visual Hook:** Slate steel `#314454`, brass `#7A6334`, translucent barrier `#40C4FF`.

---

### System 8: Reactive Counter-Stance & Posture Puzzle

#### N12. **The Snap-Bell** *(Floor 3 — Counter-Posture Mimic)*
- **Concept:** A tall, ornamental golden-brass bell-flower robot draped in glossy crimson-magenta petals that hangs serenely closed like a bronze lamp—until disturbed.
- **Combat System:** *Timed Guard/Counter Bell (Punishes Mindless Spam)*
  - Cycles calmly between **Open (Vulnerable)** and **Closed Guard (Counter Stance)**. Hitting it while its brass petals are clamped shut triggers a loud resonant **gong chime** followed by an immediate wide **360° sonic shock-ring** (`#FF2A5F`).
  - **Telegraph (0.5s):** Petals fold tightly inward with a bright metallic gold sheen before closing.
  - **Counter / Punish:** Rewards disciplined rhythm—attack during Open windows, wait/dash during Closed guard, or crack its posture cleanly with one **Strong** charged slam.
- **Visual Hook:** Sunflower brass `#E5B526`, crimson interior `#E6225C`, gong ring `#FF2A5F`.

---

## 3. High-Synergy Enemy Combos & Encounter Recipes

The best action-roguelite encounters force **two opposing reactions at once**—creating thrilling decisions without visual chaos (keeping our **max 3 VFX color channels** rule from [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md)).

### Combo 1: *"The Classic Pin & Poke"* *(Floor 1 — Ranged + Close-Range Anchor)*
- **Lineup:** **1× `N1` Sprinkler-Spire** *(rotating lime bullet-fan)* + **2× `02` Weed-Wacker** *(or `01` Compactor pack)*.
- **Why It Works:** The Sprinkler-Spire denies standing still in the center while the Weed-Wackers chase you around its rotating streams. Luring a Weed-Wacker into a pillar *inside* a safe gap between streams feels incredible!
- **Color Channels (2):** `#AEE81E` (lime spray) + `#FF9E2C` (amber sparks).

### Combo 2: *"Hook & Meatgrinder"* *(Floor 1 — Puller + Close-Range Bruiser)*
- **Lineup:** **1× `N3` Magnet-Wench** *(pull hook)* + **1× `N8` Thumper-Pylon** *(shockwave rings)* + **3× `01` Compactor**.
- **Why It Works:** Getting hooked pulls you right into the Thumper-Pylon's expanding shockwave ring and waiting Compactors—turning positioning into an instant escape-and-counter puzzle!
- **Color Channels (2):** `#FF7A22` (orange chain) + `#FFAE33` (amber rings).

### Combo 3: *"Cover Drop & Sniper"* *(Floor 1–2 — Geometry Maker + Laser)*
- **Lineup:** **1× `N6` Crate-Dropper** *(drops temporary cover cubes)* + **1× `N10` Thorn-Rifleman** *(piercing crimson railshot)*.
- **Why It Works:** Pure tactical delight—the Crate-Dropper tries to crush you, **but its dropped crates become instant cover against the Thorn-Rifleman's laser!** You can even dodge-bait the laser to shatter the cover *or* pierce the Drone.
- **Color Channels (2):** `#FF2442` (laser) + `#C88A2E` (crate drop shadow).

### Combo 4: *"The Phalanx Battery"* *(Floor 2 — Shield Wall + Ranged Artillery)*
- **Lineup:** **1× `N11` Aegis-Canister** *(mobile aqua shield)* + **1× `09` Vial-Hauler** *(corrosive bottle lobs)* + **1× `10` Pitcher-Mortar** *(high-arc acid)*.
- **Why It Works:** The Aegis-Canister stands guard directly in front of the fragile artillery backliners. Marching straight ahead eats blocked hits while acid rains down—so you must **dash past the shield** to flank both the Aegis rear and the Vial-Hauler's exploding back-rack!
- **Color Channels (2):** `#40C4FF` (shield) + `#AEE81E` (acid arcs).

### Combo 5: *"Snare & Crossfire"* *(Floor 2 — Root Control + Precision Shot)*
- **Lineup:** **1× `N4` Root-Snare** *(floor tether)* + **1× `10` Pitcher-Mortar** *(delayed target ring)* + **1× `12` Glasswing Skimmer** *(needle volley)*.
- **Why It Works:** Every single unit punishes staying rooted in one spot! You have to save your **dash charge** specifically to break the Root-Snare before the Pitcher-Mortar's acid bomb lands.
- **Color Channels (3):** `#4DFFBE` (snare) + `#D4FF33` (acid) + `#00E5FF` (needle cyan).

### Combo 6: *"The Maze & Minefield"* *(Floor 2 — Wall Builder + Fleeing Bomber)*
- **Lineup:** **1× `N5` Hedge-Fencer** *(barbed laser-walls)* + **1× `N7` Spore-Buzzer** *(proximity mines)* + **1× `08` Bark-Golem** *(heavy shield tank)*.
- **Why It Works:** The Hedge-Fencer cuts the arena in half while the Spore-Buzzer fills the remaining corridor with mines and the Bark-Golem advances slowly like a bulldozer. Break one wall anchor stake to open an escape and knock the Bark-Golem into the mines!
- **Color Channels (3):** `#FF2A5F` (laser wire) + `#FF6B2B` (mines) + `#FF8C1A` (bark slam).

### Combo 7: *"Rhythm Ring Gauntlet"* *(Floor 1–2 — Melee Pressure + Shockwaves)*
- **Lineup:** **1× `N8` Thumper-Pylon** *(concentric amber rings)* + **1× `08` Bark-Golem** *(frontal block + wide slam)* + **1× `07` Sap-Siphon** *(heal tether)*.
- **Why It Works:** Forces clean dash timing through shockwaves while deciding whether to break the Sap-Siphon's tether first or flank the Bark-Golem.
- **Color Channels (3):** `#FFAE33` (rings) + `#FF8C1A` (slam) + `#2CF2B3` (heal tether).

### Combo 8: *"The Laser-Mirror Trap"* *(Floor 3 — Sniper + Reflective Tank)*
- **Lineup:** **1× `N10` Thorn-Rifleman** *(piercing crimson rail)* + **1× `15` Prism-Scarab** *(reflective chrome shell + 4-way prism)* + **1× `14` Bio-Vat Sentinel** *(sweeping beam)*.
- **Why It Works:** Standing in open sightlines is lethal, *but* aligning the Thorn-Rifleman's railshot behind the Prism-Scarab creates thrilling beam-splitting geometry—turning enemy synergy into your own highlight-reel shatter!
- **Color Channels (2):** `#FF2442` (beams) + `#00E5FF` (prism reflections).

### Combo 9: *"The Discipline Test"* *(Floor 3 — Counter-Stance + Linear Waves)*
- **Lineup:** **2× `N12` Snap-Bell** *(counter gong stance)* + **1× `N9` Conduit-Stomper** *(3-lane lightning fissures)*.
- **Why It Works:** Directly punishes panicked button-mashing! Dodge calmly through the 3 cyan floor fissures, watch which Snap-Bell is currently *Open*, strike cleanly, and reset before the gong closes.
- **Color Channels (2):** `#00E5FF` (fissures) + `#FF2A5F` (counter gong).

### Combo 10: *"The Orbital Siege"* *(Floor 3 — Orbit Shooter + Sanctuary + Close Threat)*
- **Lineup:** **1× `N2` Pollen-Gyro** *(expanding gold ring)* + **1× `13` Lotus-Tender** *(golden sanctuary heal ring)* + **1× `18` Maw-Weaver** *(fast close-range whip pressure)*.
- **Why It Works:** The Lotus-Tender dares you to step inside the golden ring while the Pollen-Gyro fires radial waves outward from it and the Maw-Weaver pressures you up close. **Strong** form shines breaking the sanctuary; **Fast** form dives in and shatters the Lotus-Tender's water neck.
- **Color Channels (3):** `#FFD447` (gold orbit) + `#FFF08A` (sanctuary) + `#E6225C` (flytrap whips).

---

## 4. Combo Architecture Diagram (How Enemy Roles Interlock)

```mermaid
flowchart LR
    Control["Control & Space Denial\n(N3 Pull, N4 Snare, N5 Wall, N6 Crate)"] --> Payoff["Backline / Ranged Payoff\n(N10 Sniper, 10 Mortar, 09 Vial-Hauler)"]
    Guard["Shield & Support\n(N11 Aegis, 07 Siphon, 13 Lotus)"] --> Payoff
    Close["Close-Range Pressure\n(08 Bark-Golem, N8 Thumper, N12 Snap-Bell)"] --> Force["Forces Player to Move & Spend Dash"]
    Force --> Control
    Payoff --> Force
```

---

## 5. Recommended First-Wave Implementation Order

To add **maximum combat variety for the least modeling/coding effort**, prototype these **4 enemies first**:

1. **`N1` The Sprinkler-Spire (Floor 1)** — Reuses simple turret/cylinder rig; immediately gives Floor 1 a bullet-pattern unit pairing brilliantly with **Weed-Wacker** & **Compactor**.
2. **`N3` The Magnet-Wench (Floor 1)** — Introduces **player-pull displacement** (zero AI chasing logic!) and makes existing melee packs feel brand new.
3. **`N11` The Aegis-Canister (Floor 2)** — Creates the classic *frontline shield + ranged backline* synergy with **Vial-Hauler** & **Pitcher-Mortar**.
4. **`N10` The Thorn-Rifleman (Floor 2/3)** — Instant *Hades / Hyper Light Drifter* laser-sniper tension that elevates every single existing tank, wall, and minefield enemy.

---

## 6. Quick Summary Matrix

| ID | Proposed Name | Floor | Combat System (Non-Dash) | Primary Threat | Counterplay | 3D Asset & Status |
| :-: | :--- | :-: | :--- | :--- | :--- | :--- |
| **N1** | The Sprinkler-Spire | 1 | Rotating bullet-fan turret | Center-room spiral spray | Weave gaps & punish overheat | [`.blend`](Models/N1_TheSprinklerSpire.blend) · [Preview](Models/Previews/N1_TheSprinklerSpire_Preview.png) *(6 anims)* |
| **N2** | The Pollen-Gyro | 3 | Orbiting expanding seed-ring | Radial wave pressure | Shatter 2 orbiting pods | [`.blend`](Models/N2_ThePollenGyro.blend) · [Preview](Models/Previews/N2_ThePollenGyro_Preview.png) *(6 anims)* |
| **N3** | The Magnet-Wench | 1 | Stationary grapple/pull hook | Drags player into danger | Sidestep & cleave jammed winch | [`.blend`](Models/N3_TheMagnetWench.blend) · [Preview](Models/Previews/N3_TheMagnetWench_Preview.png) *(6 anims)* |
| **N4** | The Root-Snare | 2 | Floor-bound root tether | Holds player for artillery | Spend 1 dash or cleave tether | [`.blend`](Models/N4_TheRootSnare.blend) · [Preview](Models/Previews/N4_TheRootSnare_Preview.png) *(6 anims)* |
| **N5** | The Hedge-Fencer | 2 | Dynamic barbed laser-walls | Cuts off escape lanes | Smash either anchor stake | [`.blend`](Models/N5_TheHedgeFencer.blend) · [Preview](Models/Previews/N5_TheHedgeFencer_Preview.png) *(6 anims)* |
| **N6** | The Crate-Dropper | 1 | Aerial falling-cover bomber | Delayed crush + obstacle | Use dropped crates as sniper cover | [`.blend`](Models/N6_TheCrateDropper.blend) · [Preview](Models/Previews/N6_TheCrateDropper_Preview.png) *(6 anims)* |
| **N7** | The Spore-Buzzer | 2 | Fleeing proximity mine-layer | Area denial carpet | Chain-detonate mines on enemies | [`.blend`](Models/N7_TheSporeBuzzer.blend) · [Preview](Models/Previews/N7_TheSporeBuzzer_Preview.png) *(6 anims)* |
| **N8** | The Thumper-Pylon | 1 | Concentric shockwave rings | Rhythm ring-jump pressure | Dash through ring & punish retract | [`.blend`](Models/N8_TheThumperPylon.blend) · [Preview](Models/Previews/N8_TheThumperPylon_Preview.png) *(6 anims)* |
| **N9** | The Conduit-Stomper | 3 | 3-lane linear ground waves | Long-range lane denial | Sidestep into gaps & counter | [`.blend`](Models/N9_TheConduitStomper.blend) · [Preview](Models/Previews/N9_TheConduitStomper_Preview.png) *(6 anims)* |
| **N10** | The Thorn-Rifleman | 2–3 | Stationary piercing sniper | High-speed rail laser | Break sightline / bait friendly fire | ✅ **In game** · [`.blend`](ClaudeModels/N10_TheThornRifleman_Claude.blend) · [Preview](ClaudeModels/Previews/N10_TheThornRifleman.png) *(8 anims)* |
| **N11** | The Aegis-Canister | 2 | Mobile directional shield wall | Protects ranged backliners | Flank behind or guard-break | ✅ **In game** · [`.blend`](ClaudeModels/N11_TheAegisCanister_Claude.blend) · [Preview](ClaudeModels/Previews/N11_TheAegisCanister.png) *(7 anims)* |
| **N12** | The Snap-Bell | 3 | Counter-stance gong mimic | Punishes spam hitting | Wait for Open posture rhythm | [`.blend`](Models/N12_TheSnapBell.blend) · [Preview](Models/Previews/N12_TheSnapBell_Preview.png) *(6 anims)* |
