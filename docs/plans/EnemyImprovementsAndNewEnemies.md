# Enemy Improvements & New Enemies

> **Status:** proposal, 23 Dec 2026. Nothing here is built unless it says so.
> **Bar:** the reworked **01 Compactor** and **04 Scrap-Isopod**, read from their code as saved that day at 13:19.
> **Builds on:** [NewEnemyProposalsAndCombos.md](NewEnemyProposalsAndCombos.md), [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md), [ImplementedCharactersList.md](ImplementedCharactersList.md).
> All numbers marked *start at* are first guesses to tune in play.

## 1. Short version

- **Improve first:** 02 Weed-Wacker, 05 Care-Pod, 03 Mulch-Spitter. With 01 and 04 done, that finishes the Floor 1 core cast.
- **Build first:** N6 Crate-Dropper ✅ and N8 Thumper-Pylon ✅. Both belong on Floor 1 and use the new room props.
- **Best new idea:** N13 Scrap-Magpie, a thief that steals the Compactors' scrap.
- **Fix before anything else:** two bugs and one gap found while reading the code (section 3).

## 2. What makes 01 and 04 better

| # | Rule | Compactor (01) | Scrap-Isopod (04) |
|:-:|:--|:--|:--|
| 1 | **The player can turn its attack around** | A heavy hit bowls it through its pack | A light frontal hit bats the ball into other enemies |
| 2 | **It affects other enemies** | Eats a dead packmate's scrap; a crammed one bursts among friends | A batted ball does 26 damage to the first enemy it meets |
| 3 | **A second move grows from the same body** | Crammed: spits three scrap cubes | Shell Slam at close range |
| 4 | **The floor tells the truth** | Lane and landing discs lock before the attack | Draws the first leg *and* its ricochet |
| 5 | **Missing costs it something** | Jaws stick in the floor for 0.95 s, 1.3x damage | Third wall hit flips it open for 1.5 s, 1.3x damage |
| 6 | **It takes turns** | At most 2 attackers, 0.3 s apart; the rest circle | At most 2 slams in a row, then it must roll |
| 7 | **It has its own effects script** | `compactor_vfx.gd` | `scrap_isopod_vfx.gd` |

**Colour rule from both:** amber to crimson means danger to the player. Gold means damage the player caused.

**Checklist for every enemy below:** it should pass at least rules 1, 2, 4, 5 and 7. Rule 3 is for enemies met often. Rule 6 is for anything that spawns in twos or more.

## 3. Fix first

> **Done 23 Dec 2026:** both multiplier bugs, through `HealthComponent.set_damage_modifier()`. The shared helper is `EnemyBase.find_allies_within()`; 01 and 04 still use their own loops. The missing effects are fixed for 02.

| Problem | Effect in play | Evidence | Fix |
|:--|:--|:--|:--|
| **Damage multipliers get stuck (enemies)** | A Sap-Siphon that tethers an ally while it is stunned or exposed cancels the shield when the stun ends, then leaves that ally taking 1.45x (Bark-Golem) or 1.3x (Isopod) damage until something resets it | Reproduced in a small headless script | `HealthComponent` keeps a list of named multipliers and multiplies them, instead of everyone saving and restoring one number |
| **Damage multipliers get stuck (player)** | In two overlapping Pitcher-Mortar pools, the player loses the melt when the first pool ends, then keeps **1.35x damage taken after leaving both** | Reproduced the same way | Same fix |
| **Effects nobody draws** | 02, 03, 05, 06, 07, 08, 09 and 10 send VFX events, but no script connects to them. Only 01 and 04 have a listener. Some draw a few effects directly | Search of all scripts and scenes | Give each its own `_vfx.gd` as part of its rework |

**Also worth sharing:** 01 and 04 each wrote their own "hit the first enemy in my way" loop. Move it into one helper (for example `EnemyBase.sweep_allies()`) before a third enemy copies it. Do this after the 01/04 rework is finished.

## 4. Improvements to existing enemies

Effort: **S** = behaviour change on existing clips. **M** = new states and a VFX script. **L** = also needs new animation or model work.

### 4.1 Floor 1

| Enemy | Today | Improvement | Effort |
|:--|:--|:--|:-:|
| **02 Weed-Wacker** ✅ *built* | Straight charge; a wall crash stuns it 2.5 s. Its saw only hurts the player. Hyper-armour during the charge means the player can only dodge | **1. Mows its own side:** the charge knocks Compactors flying and shreds scrap piles into shrapnel. **2. Turn the charge:** a heavy hit from the side bends its lane up to 35 degrees, so the player steers it into a wall, a crate or the crusher pit. **3. Saw stuck:** crashing into a crate or trash cube wedges the blade; it rips free with one wide spin (drawn disc) if not killed in time. **4.** Draw the charge lane up to the wall it will really hit | M |
| **03 Mulch-Spitter** | Lobs slowing sludge at the predicted spot, backs away; dome breaks at 50% | **1. Return to sender:** a hit on the glob in flight sends it back; the puddle then slows enemies (gold rim). **2. Sludge matters to others:** Isopods rolling through a puddle carry a slick trail; Weed-Wackers skid past their lane. **3. Broken dome = new job:** instead of only hobbling, it leaks a trail and throws short panic splashes. **4.** Never two globs on the same spot: spitters share targets and cut off the exit instead | M |
| **05 Care-Pod** | Hops away, then fires 6 seeds in fixed directions | **1. Kick the pod:** a heavy hit during the hiss launches it, and the nova goes off where it lands, hurting enemies. **2. Draw the six seed lines** on the floor so gaps are readable. **3. Second nova** rotated 30 degrees *(start at 0.5 s later)* below half health. **4. Seeds that hit a scrap pile sprout** into a small thorn bush that blocks shots and breaks in one hit. **5.** After three hops in a row it is out of steam and sits open for 1.2 s, so chasing it pays off | M |
| **N1 Sprinkler-Spire** | Spins 3 streams, then overheats for 1.4 s at 1.35x. Turns one way at one speed | **1. Hit an arm to reverse the spin.** A heavy hit stops one arm for the rest of the cycle and opens a safe third. **2. Droplets wet enemies as well**, slowing them. **3. Burst:** killed while overheated it throws one last ring that hurts only enemies | M |
| **N3 Magnet-Wench** | Hooks the player; a miss jams it 1.3 s at 1.35x | **1. The hook takes the first thing in its way:** crate, oil barrel or Compactor. A pulled barrel explodes at the winch. **2. Cut the chain:** a heavy hit on the taut chain snaps it back and stuns the winch. **3. Magnet pulse** when crowded: drags loose scrap towards itself as a drawn ring. **4.** Avoid pulling the player across the crusher pit without a clear line drawn through it | M |

### 4.2 Floor 2

| Enemy | Today | Improvement | Effort |
|:--|:--|:--|:-:|
| **06 Pruner** | Double-snap, X-dash, quick snip, backstep | **1. Clash:** a heavy hit timed on the second snap locks the shears for 1.5 s. **2. Cuts what it crosses:** Sap-Siphon tethers, Thorn-Rifleman aim, vines. Baiting it through a tether is the reward. **3.** In pairs, their dashes cross in an X instead of firing together | M |
| **07 Sap-Siphon** | Tethers one ally with a shield, flees, drops healing mist | **1. Tether is a rope:** the player can cut it by dashing through; it whips back and stuns the Siphon. **2. Overfeed:** if its ally is at full health it swells, and killing it then gives a larger mist. **3.** Different gifts by ally: Compactors arrive crammed, Isopods get one more ricochet. **4.** Needs the multiplier fix | M |
| **08 Bark-Golem** | Frontal block, shield bash, slam with 7 splinters | **1. Splinters stick in the floor** as short cover, and a dash or charge breaks them. **2. Shield as a plank:** when broken off, the slab falls and any charger crashes into it. **3. Friendly wall:** backline enemies stand behind it, as they do behind the Aegis-Canister | M |
| **09 Vial-Hauler** | Lobs 3 flasks; a heavy hit from behind blows its rack and hurts enemies | Already passes rules 1 and 2. **1. Catch and return:** hitting a flask bats it back. **2. Mix by colour:** its cloud over a Mortar pool ignites once, drawn before it goes off. **3.** Effects script | S |
| **10 Pitcher-Mortar** | Bomb, triple barrage, armour-melt pool; a heavy hit snaps its lid | **1. Plug it:** a heavy hit at full swell makes the bomb go off inside for large damage and a pool around it. **2. Eats things:** a Tadpole or Compactor knocked into its mouth becomes the next shot. **3. Pools melt enemy armour too**, so fighting near one can be a choice | M |
| **11 Brood-Hopper** | Leaps, sheds chasing tadpole mines, tongue snap | **1. Tadpoles can be punted** and explode on enemies. **2. Belly-up:** hitting it at landing flips it and its tadpoles lose their target. **3.** Swap one leap in three for swallowing tadpoles back and spitting them as a line, which cuts down its dash-like moves | M |
| **12 Glasswing Skimmer** | Laser aim, 3 needles, strafe-dash, dive sting | **1. Needle reflects off glass and shields**, with the bounce drawn, as the Isopod route is. **2. Clip a wing:** a hit during the aim pause grounds it for 2 s. **3. Replace the strafe-dash** with a slow figure-eight that keeps firing, since the roster already has many dashes | M |
| **N10 Thorn-Rifleman** | Sniper with a long telegraph, friendly fire | Passes most rules already. Only add: shots light oil barrels and shatter glass props | S |
| **N11 Aegis-Canister** | Moving shield wall and pulse | Passes most rules already. Only add: a batted Isopod or bowled Compactor cracks the shield | S |

### 4.3 Floor 3

| Enemy | Today | Improvement | Effort |
|:--|:--|:--|:-:|
| **N2 Pollen-Gyro** | Orbiting pods, ring burst; break 2 pods for safe gaps. Only in the test catalogue: **no room uses it** | **1. Bat a pod:** a heavy hit throws the pod instead of breaking it. **2.** Two Gyros share one ring rhythm. **3.** Add an effects script and put it in a room once Floor 3 rooms exist | M |

## 5. Enemies already designed but not built

Model notes come from opening the files and previews. "Blockout" means simple boxes that need a real model first.

| Enemy | Floor | Model | Rework to meet the new bar |
|:--|:-:|:--|:--|
| **N6 Crate-Dropper** ✅ | 1 | Good, 6 clips | Drops the **real** breakable crate from the room kit. It crushes enemies too. Sometimes carries an oil barrel. Hit it while loaded and it drops the load on the spot |
| **N8 Thumper-Pylon** ✅ | 1 | New model, 10 clips | Rings **toss Compactors into the air** and re-aim rolling Isopods. A heavy hit as the weight lands jams it in the floor. Its beat never changes, so the player can plan around it |
| **N4 Root-Snare** | 2 | Good, 6 clips | Clamps grab **whatever steps on them**, enemies included. A held enemy takes bonus damage. The player can lure a Pruner in |
| **N5 Hedge-Fencer** | 2 | Good, 6 clips | Knock a stake over and the laser hedge swings with it, cutting enemies. The hedge is drawn faintly before it switches on |
| **N7 Spore-Buzzer** | 2 | Blockout, 6 clips | Mines can be batted. Chain reactions hurt enemies. When out of mines it panics and flies in a straight line |
| **N9 Conduit-Stomper** | 3 | Blockout, 6 clips | Three lightning lanes that **jump to wet floors and metal enemies**. Enemies in a lane are stunned |
| **N12 Snap-Bell** | 3 | Blockout, 6 clips | Hitting it shut rings a gong. Shots bounce off it, so the player can use it as a mirror |
| **13 Lotus-Tender** ✅ | 3 | New model, 10 clips | The healing ring works **for whoever holds it**: clear the enemies out and it heals the player |
| **14 Bio-Vat Sentinel** ✅ | 3 | New model, 13 clips | The beam cuts enemies. Break the vat to flood the floor, which shocks and slows enemies (carrying lightning waits for N9) |
| **15 Prism-Scarab** ✅ | 3 | New model, 10 clips | Splits any beam that hits it and draws the result. The player turns it by hitting it |
| **16 Canopy-Crawler** | 3 | None | Shelter for small enemies: they hide under it and it carries them. Breaking the dome tips them all out |
| **17 Shear-Stag** | 2-3 | None | Swap the pincer rush for a **grab and throw**. It can throw enemies at the player; dodge and they hit its friends |
| **18 Maw-Weaver** | 3 | None | Swap the lunge for **whips anchored to the floor**. Cut an anchor and that head turns feral and bites anyone |

17 and 18 were designed around lunges, which the earlier proposal already lists as overused.

## 6. New enemies

Each passes the checklist and avoids a dash or lunge. Codes continue the N series (N13 to N22). In section 7, F1 to F3 mean floors.

### Floor 1: The Trashbin

**N13. The Scrap-Magpie** ✅ *(thief)*. A tin bird with a magnet beak.
- **As built:** steals the nearest free scrap pile and feeds a Compactor (crams it, at most 2 at once), then turns the next load into a bomb for the player: the disc locks at 0.6 s, lands at 1.4 s, 14 damage within 1.5 m. With no scrap about for 3 s it lands and digs some up for 1.7 s. **Any hit while it is loaded**, light ones too, bursts the scrap in gold: 26 damage to every other enemy within 2.7 m. **Its beak sticks for 1.5 s (1.35x damage)** when it flies loaded into cover, or after a bomb misses; the missed scrap stays as a pile. Numbers: `resources/enemies/scrap_magpie/scrap_magpie_data.tres`.
- **Does:** ignores the player and steals scrap piles, then feeds them to Compactors to cram them, or drops them as a drawn bomb.
- **Player turns it:** hit it while loaded and it drops the scrap, which bursts among enemies.
- **Opening:** its beak sticks to dumpsters and trash cubes for 1.2 s.
- **Why:** makes the Compactor's scrap a contest between player and enemy.

**N14. The Oil-Leech** *(floor painter)*. A fat slug made from a leaking hose.
- **Does:** crawls and leaves an oil trail. Oil is slippery, and sparks from saws, isopods or barrels light it after a drawn fuse.
- **Player turns it:** lead a Weed-Wacker across the trail to burn a line through its friends.
- **Opening:** full of oil, it swells and stops; a hit then empties it with a pop.
- **Why:** gives several enemies a reason to interact.

**N15. The Junk-Hermit** ✅ *(living cover)*. A crab that wears a room prop: crate, barrel or dumpster lid.
- **As built:** closed, the shell takes the damage (crate 30, barrel 20, lid 44) and one heavy hit knocks it off. It then flies 6.5 m along the hit: a crate breaks on the first enemy for 24, a barrel explodes, a lid cuts through everyone for 16. The slam ring (2.2 m, 16 damage) never moves and leaves it open for 1.1 s. Bare, it takes a real crate or barrel out of the room, or digs up a lid; smash the prop first to deny it.
- **Does:** looks like a prop with two small lights. Shuffles close, then slams its shell in a drawn ring.
- **Player turns it:** knock the shell off and it is a weak crab that runs to find another. A barrel shell explodes.
- **Opening:** 1.5 s stuck half-way into a new shell.
- **Why:** makes the new breakable props a question. Its lights must be visible from the camera so it is never a cheap hit.

**N16. The Belt-Hauler** *(room mover)*. A low tank tread that lays a conveyor strip.
- **Does:** unrolls a belt with arrows on it. Everything on it moves: player, enemies, piles, shots that land.
- **Player turns it:** a heavy hit on the machine reverses the belt, sending enemies into the crusher pit.
- **Opening:** 1.4 s while it rolls the belt back in.
- **Why:** changes positions without a pull or a dash.

### Floor 2: Hydroponics

**N17. The Valve-Monk** ✅ *(pressure keeper)*. A thin robot with a wheel for a head.
- **As built:** alternates a ring of six vents plus one under the player with three rows of three; each disc fills until its own blast (14 damage, 8 to its own side). A heavy hit or 20 damage while it cranks replays them backwards in gold for 26, sparing players, and the wheel then spins free for 2.4 s instead of 1.5 s. Room pressure vents within 9 m join in on whichever side is winning.
- **Does:** opens floor vents in a drawn order, making a moving safe path.
- **Player turns it:** hit the wheel to run the order backwards; vents under enemies launch them.
- **Opening:** the wheel spins free for 1.5 s after a full cycle.

**N18. The Graft-Surgeon** *(repairer)*. A tray of tools on spider legs.
- **Does:** picks up a part from a dead enemy and grafts it onto a living one: Compactor jaws, Isopod plate or Hauler flasks. The graft is visible and adds one simple trait.
- **Player turns it:** a heavy hit knocks the part off, and it damages whoever it lands on.
- **Opening:** 1.6 s of surgery, when both patient and surgeon take bonus damage.
- **Keep small:** three grafts at most. Each needs its own look.

**N19. The Mirror-Lily** ✅ *(angle maker)*. A floating glass pad.
- **As built:** floats at walking pace to a corner between the Thorn-Rifleman and the player; the sniper then aims at the glass and the bent line is drawn in crimson. Any hit spins the glass to face away from the player for 2.8 s (with 25° of aim help): whatever bounces then is gold, spares the player and does 1.5x to enemies. Skimmer needles bounce too. With no sniper to work with it fires its own glare: a line that locks 0.45 s before 13 damage, or 28 to enemies if turned. Three reflections crack it for 3.2 s (1.5x damage); a missed glare opens it for 1.4 s (1.35x). 44 HP. Other shots can use it later through `MirrorPath`.
- **Does:** reflects needles, rail shots and beams, with the bounce drawn.
- **Player turns it:** hits rotate it, so a sniper can be shot with its own rail.
- **Opening:** cracks after three reflections.
- **Why:** built for N10 and 12, and later 14 and 15.

### Floor 3: The Conservatory

**N20. The Pollinator Swarm** *(one enemy, many bodies)*. A cloud of small drones around a queen.
- **Does:** takes shapes that are also its telegraph: ring, wall, arrow. Each shape is a simple pattern.
- **Player turns it:** wide swings thin it out; at one third left the queen is exposed.
- **Opening:** regrouping takes 1.5 s.
- **Performance:** draw the swarm as one MultiMesh with one health pool.

**N21. The Seed-Vault** *(timer)*. A slow walking safe holding a captive plant.
- **Does:** barely fights. Blooms after *start at 25 s*, healing and buffing every enemy.
- **Player turns it:** break its three locks and the plant is freed and helps the player for the rest of the wave.
- **Why:** puts the game's story, freeing plants, inside a normal fight.

**N22. The Echo-Gardener** *(memory)*. A robot that prunes glass flowers.
- **Does:** plants a flower where the player last used a heavy attack. The flower repeats that attack's area once, after a drawn delay.
- **Player turns it:** echoes hurt enemies as well, so the player can set them on purpose.
- **Opening:** 1.5 s while planting.

## 7. Rooms these make possible

At most three effect colours at once, as in the art bible.

| Room | Enemies | What the player learns |
|:--|:--|:--|
| **Demolition Derby** (F1) | 02 + 3x 01 | Steer the charge through the pack |
| **Scrap War** ✅ (F1) | N13 Magpie + 4x 01 | Reach the scrap before they do |
| **Pinball Beat** ✅ (F1) | N8 + 2x 04 | Shock rings re-aim the balls on a steady beat |
| **Shell Game** ✅ (F1) | 2x N15 + 01, then N15 + N6 + 01 | Tell crabs from clutter; fresh shells fall from the Crate-Dropper |
| **Steam Prayer** ✅ (F2) | N17 + 06, then N17 + 06 + 08 | Walk out behind the blasts, then turn them round |
| **Special Delivery** ✅ (F1) | N6 + N3 + 2x 01 | Use falling crates to block the hook, or let it pull a barrel |
| **Belt to the Crusher** (F1, Crusher Hall) | N16 + 3x 01 + 03 | Reverse the belt |
| **Cut the Cord** (F2) | 06 + 07 + 08 | Bait the Pruner through the tether |
| **Trick Shot** ✅ (F2) | N10 + N19, then N10 + N19 + N11 | Turn the mirror to shoot behind the shield |
| **Flooded Circuit** (F3) | 14 + N9 | Break the vat at the right moment |

## 8. Suggested order

| Step | Work | Why here |
|:-:|:--|:--|
| 1 | ✅ The multiplier fix, then the shared "hit allies" helper once 01/04 are finished | Everything later uses them |
| 2 | **02 Weed-Wacker** ✅ | Appears in four of the six Floor 1 encounters and has the clearest gain |
| 3 | **05 Care-Pod** ✅, then **03 Mulch-Spitter** ✅ | Completes the Floor 1 core cast |
| 4 | **N6 Crate-Dropper** ✅, then **N8 Thumper-Pylon** ✅ | Floor 1 variety; N8 got a new model |
| 5 | **N3** and **N1** | Finishes Floor 1 |
| 6 | **N13 Scrap-Magpie** ✅ and **N15 Junk-Hermit** ✅ | First fully new enemies, on tested systems |
| 7 | **07 Sap-Siphon**, **06 Pruner**, **10 Pitcher-Mortar** | They gain most from affecting each other |
| 8 | Rest of Floor 2, plus **N4** and **N5** | Their models are ready |
| 9 | **13, 14, 15** and **N2** | Floor 3 starts here; needs rooms as well |
| 10 | Everything else in sections 5 and 6 | Choose after playing the earlier steps |

**Leave out if time is short:** N18 Graft-Surgeon (needs a look for every graft) and N22 Echo-Gardener (must understand each playable character's attacks).

## 9. Done means

1. Passes the section 2 checklist, with every number in a `.tres` file.
2. One `_vfx.gd` script using the shared effects, with nothing that reads the screen or depth, so it runs on Android.
3. A test for the turnaround, the effect on allies and the opening, plus the existing suites still passing.
4. Works with both characters. **The Tank** lands a heavy hit on every third combo swing, plus its Heavy and Special. **The Briar Rose** has only the Rose Lance, the end of Petal Tempest, and a full five-bud bloom. So a turnaround that needs a heavy hit must leave time for her to charge, or also accept a light answer such as a perfect dodge.
5. Used in at least one room, and played by hand.
