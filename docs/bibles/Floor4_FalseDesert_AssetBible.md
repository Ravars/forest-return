# Floor 4: The False Desert — Asset Bible

> **Idea:** a sealed hall where the machines copied a desert: painted sky, lamp sun, sand of ground glass. They got the heat right and forgot the rain. Every plant here is a desert plant rebuilt as a machine.
> **Status:** the Noon rule, the six combat rooms, four enemies and the boss with its arena are built and playable. Everything marked *planned* is a design and a starting number, to be corrected after playing.
> **Place in the run:** after Floor 3. It becomes the last floor, and the return to the Mother Tree moves here.

---

## 1. Look

Dry, clean and too bright. It must not look like Floor 1: no rust, no rubbish, no brown-black grime.

| Role | Colour | Rule |
| :--- | :--- | :--- |
| Sand (floor) | `#D9BC82` on screen | The calm middle tone. Paler sand washed out orange and yellow warnings in the test room |
| Bleached adobe | `#BC8E6C`, light `#D6B48E`, dark `#96694E` | Walls, rock, pots, door frames. Redder adobe came too close to the danger red |
| Bleached steel | `#B6B2A6`, light `#D6D2C4` | Machines, lamp frames, pipes |
| Shade | `#1A3375` at 72% | **Only** for shade that protects during Noon. Nothing else on the floor may be blue |
| Cactus green | `#6FA465`, light `#AED08C`, groove `#3C6B48` | Living and copied plants |
| Flower pink | `#FF5FA2` | Small accents on plants, never on the floor: it is too close to the danger red |
| Noon light | `#FFE2A0` | Lamp colour while the sun flares |
| Danger | `#FF2A5F` | Enemy attacks. The clearest colour on sand |

**Warning colours on sand (checked in the test room):** red reads best at all times. Orange and yellow are readable by their dark rim, but their fill nearly disappears during the flare. New enemies on this floor should warn in red.

**Shadows:** room walls, doors and other scenery cast no shadow, and cover drops its normal shadow while the blue strip is out. A dark patch on the floor during Noon must always be safe.

## 2. The Noon rule *(built)*

While enemies are alive, the lamp sun flares about every 20 seconds.

| Step | Time | What happens |
| :--- | :---: | :--- |
| First calm of a room | 8 s | Time to read the room |
| Warning | 3.0 s | A rising hum, the word NOON, the lamp swings, and blue shade strips appear behind tall cover |
| Flare | 2.5 s | Everyone outside the shade is burnt every 0.5 s: 4 to players, 3 to enemies (20 and 15 for a whole flare) |
| Calm | 14.5 s | The strips fade |

- The sun changes sides each time, so the safe spots move. Shade never falls away from the camera, where the cover would hide it.
- The strip that is drawn is the strip that protects, plus 0.25 m in favour of whoever stands on the edge.
- Shade is 1.1 m long for each metre of cover height.
- The burn does not push or stagger. Dashing through it avoids that tick.
- Enemies ignore shade, except the Night-Cereus, which looks for it.
- A water barrel soaks everyone near it. Soaked bodies, friend or foe, sit out the next flare.
- Noon stops when the last enemy dies.

## 3. Rooms *(built, except the boss room)*

Sizes match Floor 3. Every room is on the 4 m grid, with tall north and west walls and low south and east ones. Each has shade in at least three places, at least one piece that cannot break, and shade within 10 m of every square. The generator and the test check this.

The walls are painted sky panels on a steel frame, with torn spots that show the works behind. Below the floor is the scaffold of a stage set, and hoppers full of sand.

| Room | Size | Landmark | Shade | Special |
| :--- | :---: | :--- | :--- | :--- |
| 1. Saguaro Court | 16 x 16 | One giant dead saguaro held up by steel braces, under a neon sun | The giant (never breaks), 3 saguaros | Teaches Noon |
| 2. Dune Gallery | 24 x 16 | Wind machines either side of a painted sunset | 2 rocks, 4 saguaros in a line | Long sight lines for the Rifleman |
| 3. Bone-Dry Aquifer | 20 x 20, L | An empty cistern with a cracked floor | 3 pipe stacks (never break), 2 saguaros | 2 sand geysers |
| 4. Lamp Works | 24 x 24, cross | The lamp that plays the sun, on its crane | 4 steel lamp frames (never break) | Noon every 15 s |
| 5. Cactus Nursery | 24 x 16, T | The original cactus in a scanner tube, between racks of numbered copies | 6 small saguaros, 1 rock | The most breakable cover |
| 6. Mirage Oasis | 24 x 20 | A pool that is only a mirror | 3 steel palms, 2 rocks (never break), 1 saguaro | The most prickly pears |
| Boss: The Pumphead | 28 x 28 | The Oasis Engine around its plant | 4 pump towers | See section 6 |

## 4. Props

| Prop | Behaviour | Numbers |
| :--- | :--- | :--- |
| Saguaro | Tall cover; breaks, and its shade goes with it. A stump stays | 90 toughness, 3.2 m high, shade 1.9 m wide. Charging enemies flatten it |
| Giant saguaro, sandstone, lamp frame, steel palm, pipe stack | Tall cover that never breaks | 2.9–4.4 m high, shade 1.9–2.7 m wide |
| Clay pot, dried shrub | Break in one hit | As the Floor 3 urn |
| Water barrel | Bursts when struck; soaked bodies do not burn in the next flare | 10 to enemies, 2.5 m, never hurts players |
| Prickly pear | Heals when struck, gives 1 seed | 8 health, as the Floor 3 bell |
| Sand geyser | A vent on a timer; can be struck first | 12 to players, 20 to enemies, every 7 s |

## 5. Enemies *(19–22 built)*

None of these lunges or dashes, and the player can turn each one's attack around. Health and speed are set beside existing enemies.

| Id | Enemy | Role | Health / speed | Attack | How the player turns it |
| :--- | :--- | :--- | :---: | :--- | :--- |
| 19 | **Cholla-Burr** | Swarm | 30 / 4.4 | Throws burrs that stick: 3 damage a second for up to 4 s | Dash to shake burrs off; they fly into nearby enemies |
| 20 | **Tumble-Drone** | Roller | 55 / 3.0, rolls at 7 | Rolls along a drawn lane, 14 | Hit it back: 22 to each enemy in its way. It also breaks saguaros |
| 21 | **Saguaro-Bruiser** | Heavy | 150 / 2.0 | Left hook 18, right slam 22, both together 26 | Each arm breaks at 40 damage and takes its attack with it |
| 22 | **Night-Cereus** | Shade hunter | 70 / 2.6 | Closed and armoured in the sun. Opens in shade and fires a fan of 5 petals, 10 each | Break its cover: caught in the open by Noon, it wilts for 2.5 s |
| 23 | **Agave-Century** *(later)* | Timer | 160 / 0 | Blooms once after 25 s: 40 to everyone outside shade | Kill it first, or stand in shade and let it burn its friends |
| 24 | **Lithops-Mine** *(later)* | Trap | 20 / 0 | A "stone" that opens when you are within 2 m, bursts after 0.9 s for 16 | Lure enemies over it |

**Returning:** Thorn-Rifleman, Thumper-Pylon, Pollen-Gyro.

How the built ones work:
- **Cholla-Burr:** keeps 3–6 m away. Several burrs still hurt for only 3 a second together, but each is one more to throw back: 12 damage onto the nearest enemy within 6 m. After three throws it stands 1.8 s to regrow and takes 1.4 times the damage.
- **Tumble-Drone:** any hit while it rolls sends it back; while it spins up, only a heavy hit does. It turns a little towards an enemy near that line. Walls, rock and being hit back leave it dizzy for 1.8 s, taking 1.4 times the damage.
- **Saguaro-Bruiser:** does not turn once a blow is drawn. Hits from its side wear that arm down; hits from the front count for the arm that is swinging, even in the middle of a blow. Without arms it can only follow, and takes 1.4 times the damage.
- **Night-Cereus:** closed, it takes a quarter of the damage. It walks to where the shade will fall at the *next* Noon, so it shows you the safe side. With no shade left in the room it opens in the sun, and every Noon wilts it: 1.6 times the damage.

### Fights

| Fight | Wave 1 | Wave 2 | Idea |
| :--- | :--- | :--- | :--- |
| High Sun *(built)* | Thumper-Pylon, 2 Cholla-Burrs | Rifleman, Pylon, 2 Cholla-Burrs | Rings, burrs and Noon together |
| No Shade *(built)* | Pollen-Gyro, Rifleman | Tumble-Drone, Gyro, 2 Cholla-Burrs | The rolling drone can cost you your shade |
| Sticky Feet *(built)* | 4 Cholla-Burrs | 3 Burrs, Bruiser | Shake burrs onto the Bruiser |
| Bowling Lane *(built)* | 2 Tumble-Drones | 2 Drones, Rifleman | Send the drones back |
| Night Garden *(built)* | 2 Night-Cereus | 2 Cereus, 3 Burrs | Fight over the same shade |
| Long Fuse | Agave, 2 Burrs | Agave, Bruiser, Gyro | A race against the bloom |

## 6. Boss: The Oasis Engine (B4) *(built, sounds missing)*

A giant water pump built around a thousand-year-old welwitschia, whose two long leaves are its arms. It hoards all the water the desert should have. Health 2600 (the Sovereign Glasshouse has 2300).

| Phase | Health | What it does | Opening |
| :--- | :---: | :--- | :--- |
| 1. Pumping | 100–65% | Leaf sweeps (18), drill slams (24). Noon every 20 s | A drill stuck in the sand, 2.0 s |
| 2. Sandstorm | 65–30% | Hidden in the storm. Follow the blue glow of its water | Hit the glow to clear the storm for 6 s |
| 3. Rain | 30–0% | Tanks crack and rain falls. Noon stops for good; mud slows everyone by 25% | A leaf sinks in the mud after each double sweep, 2.2 s |

**How it plays, where the table does not say:**

- **Leaves:** a sweep covers 210° of its front, 8.6 m out. Behind it and beyond that is safe. A slam (18) hits a straight lane.
- **Drill:** the red mark follows the player, holds still for 0.65 s, then bursts. In phase 3 it strikes twice.
- **Noon:** the boss starts no attack while the sun flares, because the towers' shade is the only place to go. The storm covers the sun, so there is no Noon in phase 2 either.
- **Storm:** it hunts under the sand, stops, warns for 1 s and bursts out (20, plus a ring for 12), then lies still for 1.4 s. The glow takes 130 damage before it is flushed out.
- **Rain:** it also throws heavy drops (12 each).
- **Openings** give 25% more damage, and enough poise damage topples it for 50% more.

**Arena, the Pumphead:** 28 x 28 m. Four pump towers give shade, cannot break and stand outside the leaves' reach.

Freeing it makes the desert bloom. This is where the run ends and the hero goes home to the Mother Tree.

## 7. Files

| File | What it is |
| :--- | :--- |
| `scripts/environment/noon_cycle.gd` | The Noon rule. Every number in section 2 is an exported setting |
| `scripts/environment/shade_cover.gd` | Tall cover that gives shade |
| `ClaudeModels/Source/f4_rooms_kit/` | The kit: `spec.py` layouts, `shell.py` walls, `props.py`, `floor.py` painted floors, `gen_scenes.py` Godot scenes |
| `scenes/rooms/floor4/room_01…06`, `scenes/rooms/floor4_run.tscn` | The six rooms and the run that plays them. In the game: Playtest menu, **Floor 4 · The False Desert** |
| `scripts/environment/floor4_room.gd` | Fans, blown sand, which things may cast shadows |
| `tests/test_floor4_rooms.gd` | Rooms, shade, props, gates, walking round cover. Parts: `rooms`, `props`, `cover` |
| `ClaudeModels/Source/f4_enemies_kit/` | Enemies 19–22: `m19…m22.py` models, `a19…a22.py` animations. `blender -b --factory-startup -P build.py -- <id> <preview folder>` |
| `scenes/enemies/{cholla_burr,tumble_drone,saguaro_bruiser,night_cereus}/` | The enemies. Their numbers are in `resources/enemies/<name>/<name>_data.tres` |
| `scripts/enemies/false_desert/` | What they share: effects base and ground strikes |
| `scripts/combat/clinging_burrs.gd`, `projectiles/cholla_burr_projectile.gd` | Burrs on the player and in the air |
| `tests/test_floor4_enemies.gd` | Parts: `cholla`, `drone`, `bruiser`, `cereus`, `fights`. Run with `--fixed-fps 60` |
| `ClaudeModels/Source/b4_kit/` | The boss: `m_boss.py` model, `a_boss.py` animations. `blender -b --factory-startup -P build.py -- <preview folder>` |
| `scenes/rooms/floor4_boss_fight.tscn` | The boss fight. In the game: Playtest menu, **Boss · The Oasis Engine** |
| `scripts/enemies/oasis_engine/`, `scripts/vfx/oasis/` | The boss's behaviour, and its effects and weather. Its numbers are in `resources/enemies/oasis_engine/oasis_engine_data.tres` |
| `tests/test_oasis_engine.gd` | Parts: `setup`, `leaves`, `drill`, `storm`, `rain`, `ending`, `fight`. Run with `--fixed-fps 60` |
| `scenes/environment/floor4/grey_*.tscn` | Grey stand-ins used by the grey test room |
| `scenes/rooms/floor4/room_test_noon.tscn` | The grey room, 24 x 20 |
| `scenes/rooms/floor4_noon_test.tscn` | The run that plays the grey room. Open it from the Godot editor |
| `resources/rooms/floor4_room_pool.tres`, `floor4_test_room_pool.tres`, `encounters/f4_encounter_*.tres` | Settings and fights |
| `tests/test_noon.gd` | The test. Run with `--fixed-fps 60` |

**To change a room:** edit `spec.py`, run `blender -b --factory-startup -P build.py -- <room id> floor:<room id>`, let Godot import, then `python gen_scenes.py`. That overwrites the room scenes.
**To change Noon:** open a room, select `NoonCycle`, edit the numbers in the Inspector.
**To add shade:** drop a cover scene into `Props`. It joins in by itself.

## 8. Not done yet

- [x] **Play the grey room.** Played on 2026-12-26: warning time, damage and the 20 s rhythm all stay. Players mostly hide from Noon, so enemies 19–22 must give reasons to use it as a weapon
- [x] Room kit `f4_rooms_kit`, six rooms, props
- [x] Enemies 19–22 with models, effects, sounds and tests, and five fights
- [x] Boss and its arena
- [ ] The boss's 23 sounds, listed in [Floor4_BossSoundList.md](Floor4_BossSoundList.md)
- [ ] Music, story beats, enemies 23 and 24
- [ ] Connect it: the Floor 3 boss exit, menus, loading screen, co-op lobby, developer tools
- [ ] Own sounds for Noon and the room (the enemies have theirs). Noon borrows the Bio-Vat charge and the Glasshouse beam, and the room uses Floor 3's music and ambience
- [ ] Check the speed on a phone
