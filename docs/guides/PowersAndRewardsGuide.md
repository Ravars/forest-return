# Powers & Rewards Guide

> Run powers, door rewards, and how to test them. Built in `forest-return/scripts/powers/`.

## How a run works
1. Clearing a room drops a **pod**. Walk into it to choose 1 of 3 powers. A pod you leave behind follows you to the next room.
2. The open doors show what the **next** room will give: one of the five plants, **Heartwood** (+20 max health) or **Growth** (raise a power you own by one level).
3. A plant reward leads with up to two powers of that plant.
4. Powers have three levels. Card colour shows the level: Sprout, Bloom, Canopy. Combined powers are Symbiosis.
5. The Floor 1 boss gives a plant reward of level 2 or higher.
6. **Grafts** change how the weapon works. One door offers a graft from room 3 of Floor 1, and a second one from Floor 3, again at every choice until somebody takes it. Three offers, all for the form you play.
7. A red **danger door** leads to a harder room that pays a power of level 2 or more and 15 extra scrap.
8. Sometimes a **sealed cage** rises in a cleared room. Three hits break it: the doors lock, robots come up through hatches in the floor, and the plant inside gives a power of level 2 or more. You can leave it alone.
9. Danger doors and cages add **rust**. A full meter brings a **Fault** for the rest of the run.
10. On Floor 1 a violet door leads to the **Sorting Annex**, a big room to explore. See [BigRoomsGuide.md](BigRoomsGuide.md).
11. Powers last until everyone dies, or until a new Floor 1 run starts. Each co-op player chooses their own.

Powers can also be bought, swapped and sold in the rat rooms: see [RatRoomsGuide.md](RatRoomsGuide.md).

## The powers
| Plant | Power | Effect (levels 1 / 2 / 3) |
|:--|:--|:--|
| Thorn | Bramble Blow | Heavy attacks grow thorns where the enemy lands: 6 / 9 / 12 every 0.6 s |
| Thorn | Thorn Step | Dash bursts thorns: 10 / 15 / 20 |
| Thorn | Thornskin | Being hurt hits everyone near: 16 / 24 / 32 |
| Thorn | Barbed Edge | The last hit of the combo bleeds: 15 / 24 / 33 over 3 s |
| Sludge | Slick Step | Dash leaves a gold puddle: 3 / 4 / 5 s |
| Sludge | Caustic | Slowed enemies take +20 / 30 / 40% (needs something that slows) |
| Sludge | Tar Touch | Basic attacks slow by 25 / 35 / 45% for 2 s |
| Sap | Sweet Escape | Perfect dodge heals 5 / 8 / 11 |
| Sap | Sap Harvest | Each enemy that falls heals 2 / 3 / 4 |
| Sap | Sweet Sting | Each basic hit readies the Special 0.3 / 0.45 / 0.6 s sooner |
| Spore | Wall Bloom | Enemies knocked into a wall burst: 15 / 22 / 30 |
| Spore | Last Breath | Enemies burst when they die: 12 / 18 / 24, can chain |
| Spore | Ripe Spores | Every fifth basic hit bursts: 14 / 20 / 27 |
| Root | Deep Roots | Special roots enemies 0.8 / 1.2 / 1.6 s longer |
| Root | Root Grip | Rooted enemies take +25 / 35 / 45% (every form but the Tank needs something that roots) |
| Root | Quick Growth | Each enemy that falls readies the Special 0.6 / 0.9 / 1.2 s sooner |
| Root | Grasping Blows | Five basic hits on one enemy root it for 0.7 / 1.0 / 1.3 s |
| Thorn + Sludge | Swamp Briar | Slick Step puddles grow thorns: 7 every 0.6 s |
| Thorn + Sap | Hungry Thorns | Thorn damage heals 1, twice a second at most |
| Spore + Root | Rooting Spores | Spore bursts root for 1.2 s |
| Thorn + Spore | Seed Thorns | Spore bursts leave thorns: 7 every 0.6 s for 2.5 s |
| Thorn + Root | Briar Cage | Rooted enemies take 7 every 0.6 s |
| Sludge + Sap | Honeyed Tar | An enemy that falls while slowed heals 4 |
| Sludge + Spore | Rank Bloom | Spore bursts slow by 40% for 3 s |
| Sludge + Root | Quicksand | Slowed for 2 s, then rooted for 1.2 s |
| Sap + Spore | Pollen Gift | Spore bursts heal 1 per enemy, up to 4 |
| Sap + Root | Deep Sap | 25% less damage taken while any enemy is rooted |

**Six more need a rare tree planted at home** (see [HubGardenGuide.md](HubGardenGuide.md)). Whoever carries the fruit of a tree always finds one of its two powers in the first choice of a run:

| Tree | Plant | Power | Effect (levels 1 / 2 / 3) |
|:--|:--|:--|:--|
| Needle Pine | Thorn | Needle Fan | The last hit of the combo throws needles up to 7 m ahead: 9 / 14 / 19 |
| Needle Pine | Root | Root Thread | Rooting an enemy also roots the closest one within 5 m: 0.7 / 1.0 / 1.3 s |
| Honey Fig | Sap | Overflow | Healing past full health is stored, up to 20; the next heavy attack adds it x1 / 1.5 / 2 |
| Honey Fig | Spore | Drifting Spore | Every 4 s a spore bursts on the closest enemy: 10 / 15 / 20 |
| Tar Cypress | Sludge | Tar Grave | An enemy that falls while slowed leaves a gold puddle: 3 / 4 / 5 s |
| Tar Cypress | Sludge | Undertow | The Special first pulls in slowed enemies within 6 / 8 / 10 m |

## The grafts
One level each. They cannot be sold or swapped, and they do not count as a plant for combined powers.

| Form | Graft | What changes |
|:--|:--|:--|
| Tank | Flung Maul | The heavy throws the maul out and back; charge to throw further |
| Tank | Root Hedge | The last swing raises a hedge: 9 damage and a hold |
| Tank | One Great Swing | No combo: every swing is the last one, 35% stronger, all around and not interrupted. Each that lands makes the next faster, up to three times |
| Stalker | Second Thrust | A spear tip hit sends a second thrust on, 50% damage |
| Stalker | Planted Pole | The vault leaves a cane; beside it the next vault is ready at once |
| Stalker | Evergreen | The bamboo ring stays until you leave the room, one at a time |
| Rose | Self-Bloom | Three buds make a full bloom and bloom by themselves |
| Rose | Third Petal | A third dash, and dashes plant buds; 20 less max health |
| Rose | Second Lance | A lance of petals flies back, 60% damage |

## Danger doors and cages
Never in the intro, in missions or before room 2 of Floor 1. At most one danger door per choice, and always another way on.

| Rule | In the room |
|:--|:--|
| One More Wave | One wave more |
| Thick Plates | Robots have 40% more health |
| Overclocked | Robots are 25% faster and wait half as long |
| Unstable | Robots blow up 0.95 s after they fall: 16 damage |

## Rust and Faults
A danger door adds 35 rust when you enter, a cage adds 35 when it breaks. Both signs say so before. At 100 you get a random Fault you do not have yet, and the meter goes on from what was left over. Both players share it, and a new run starts clean.

| Fault | What it does |
|:--|:--|
| Blackout | You only see about 7 m around each player. The rats' rooms stay lit |
| Leaks | Robots leave acid 0.6 s after they fall, for 3.5 s |
| Alarm | One more robot in every wave, ambushes too |

A beaten boss or the rats' **Hot Tea** removes the newest Fault, or 50 rust when there is none. The meter is under the floor's name; the pause menu explains it.

## The Pressure Gauge
Beating the Oasis Engine for the first time puts the gauge beside the way up in the hub. Its valves stay as you leave them, for every run.

| Valve | Pressure | What it does |
|:--|:--|:--|
| Hot Gears | 1 / 2 | Robots are 12% / 24% faster and wait less between attacks |
| Heavy Hands | 1 / 2 | You take 20% / 40% more damage |
| Dry Sap | 1 / 2 | All healing is 25% / 50% weaker |
| Full Crew | 2 | One more robot in every wave, on top of the Alarm |
| Shift Clock | 1 / 2 | After 8 / 6 minutes of fighting on a floor: 10 rust every 12 s until the next floor. Won rooms, rat rooms and bosses do not count |
| Open Boiler | 2 | Bosses blast steam up through the floor: three blasts that follow you, a ring, or a row |

Every point gives 5% more scrap. Winning with more pressure than that form ever won with pays 5 seeds for each new point.

## The Collector
The Steward sends it once the Conduit-Centipede was beaten: at most once a run, on Floors 2 to 4, from room 2, in 3 of 10 won rooms. It drops in before the doors open.

It is a sub-boss: each meeting it has lost a piece and the move that came with it, and it has learned another.

| Move | Meetings | What to do |
|---|---|---|
| **Combo** | all | Two slashes and a slam. Move away after a slash and it stops; after the slam it is bent over. |
| **Lunge** | all | Along a lane. Then its saw is **stuck**: every hit counts 50% more. Twice in a row from the third meeting. |
| **Sweep** | all | A full turn when you are close. |
| **Hook** | 1, 2 | Catches you and pulls you into the combo. Missed, the claw is **stuck**. Gone with the arm. |
| **Thrown saw** | 2, 3, 4 | Flies out and comes back. |
| **Hat bombs** | 2, 3 | One at you, four around you. Gone with the hat. |
| **Leap** | 4 | Its mark follows you, stops, and it lands there. |

- **Cage:** at 70% and 35% health it kneels and drinks from the sprout it carries, to heal 16%. Hit it to break the cage; hits from behind count double. Broken, it is helpless for 3.2 s and every player heals 12.
- **Stagger:** enough poise damage leaves it open for 2.6 s. Then its gold guard goes up and it sweeps, like the bosses.
- **Rage:** at half health. It pushes you away and everything goes further: one more lunge, a crack along the floor after the slam, a third flight of the saw, a second round of bombs, a second leap, and a sweep that chases you until it is dizzy.

Without health it flees and loses a piece: its coat, an arm, its hat. At the fourth meeting it is finished and leaves a level 3 power. Damage is kept when you fall. It pays 60 to 200 scrap and 3 to 12 seeds.

## Testing in the engine
- **Power Test Arena:** open `scenes/test/power_test_arena.tscn` and press **F6**, or pick it in the main menu.
- **F1** (or `` ` ``) opens the unified Dev Console in every scene — switch to the **Powers** tab (and click **Pin** to keep it open while playing) or type commands like `power thornskin 3`, `try wall_bloom`, `build 6`, `reward graft`, `try flung_maul`, `danger unstable`, `cage`, `rust 35`, `rust blackout`, `form rose`, `keep on`, `calm on`, or `win`.
- **Automated:** `godot --headless --path . --script res://tests/test_run_powers.gd` (add `-- tank`, `-- stalker`, `-- rose` or `-- loop` for one part). Also `test_grafts.gd`, `test_room_risks.gd`, `test_run_rust.gd`, `test_run_pressure.gd` and `test_collector.gd`.

## Changing things
- **Numbers and text:** the `.tres` files in `resources/powers/`, in the Inspector. `{v}` in the text becomes the level's value.
- **Radii, durations, cooldowns:** constants at the top of `player_powers.gd`.
- **Odds:** level odds in `run_powers.gd`, Heartwood and Growth odds in `run_rewards.gd`.
- **Danger and cages:** `room_danger.gd` (odds, rules, pay), `sealed_cage.gd`, and `CAGE_CHANCE` in `room_run_manager.gd`.
- **Rust:** amounts, Faults and cleaning in `run_rust.gd`; how far you see in `blackout_overlay.gd`.
- **Pressure:** valves, numbers and pay in `run_pressure.gd`; the bosses' steam in `boss_steam.gd`.
- **The Collector:** odds, health, pay and words in `collector_hunt.gd`; which attack, when and how often in `collector_brain.gd`; numbers of an attack at the top of its state; lost pieces in `collector_rig.gd`. The model and its 32 clips are made by `ArtSource/05_Generators_Source/collector_kit`.
- **Icons** of the newer powers, grafts and Faults: `python tools/make_power_icons.py`.
- **A new graft:** the same as a power, but with `form` set and listed under `grafts` in the catalog.
- **A new power:** add a `.tres` (with `needs_tree` if a rare tree must be planted first), list it in `power_catalog.tres`, write its effect in `player_powers.gd` and its setup in `power_tryout.gd`. The test then covers it by itself.
