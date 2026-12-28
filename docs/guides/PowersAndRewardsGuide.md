# Powers & Rewards Guide

> Run powers, door rewards, and how to test them. Built in `forest-return/scripts/powers/`.

## How a run works
1. Clearing a room drops a **pod**. Walk into it to choose 1 of 3 powers. A pod you leave behind follows you to the next room.
2. The open doors show what the **next** room will give: one of the five plants, **Heartwood** (+20 max health) or **Growth** (raise a power you own by one level).
3. A plant reward leads with up to two powers of that plant.
4. Powers have three levels. Card colour shows the level: Sprout, Bloom, Canopy. Combined powers are Symbiosis.
5. The Floor 1 boss gives a plant reward of level 2 or higher.
6. Powers last until everyone dies, or until a new Floor 1 run starts. Each co-op player chooses their own.

Powers can also be bought, swapped and sold in the rat rooms: see [RatRoomsGuide.md](RatRoomsGuide.md).

## The powers
| Plant | Power | Effect (levels 1 / 2 / 3) |
|:--|:--|:--|
| Thorn | Bramble Blow | Heavy attacks grow thorns where the enemy lands: 6 / 9 / 12 every 0.6 s |
| Thorn | Thorn Step | Dash bursts thorns: 10 / 15 / 20 |
| Thorn | Thornskin | Being hurt hits everyone near: 16 / 24 / 32 |
| Sludge | Slick Step | Dash leaves a gold puddle: 3 / 4 / 5 s |
| Sludge | Caustic | Slowed enemies take +20 / 30 / 40% (needs Slick Step) |
| Sap | Sweet Escape | Perfect dodge heals 5 / 8 / 11 |
| Sap | Sap Harvest | Each enemy that falls heals 2 / 3 / 4 |
| Spore | Wall Bloom | Enemies knocked into a wall burst: 15 / 22 / 30 |
| Spore | Last Breath | Enemies burst when they die: 12 / 18 / 24, can chain |
| Root | Deep Roots | Special roots enemies 0.8 / 1.2 / 1.6 s longer |
| Root | Root Grip | Rooted enemies take +25 / 35 / 45% (the Rose needs Deep Roots or Rooting Spores) |
| Root | Quick Growth | Each enemy that falls readies the Special 0.6 / 0.9 / 1.2 s sooner |
| Thorn + Sludge | Swamp Briar | Slick Step puddles grow thorns: 7 every 0.6 s |
| Thorn + Sap | Hungry Thorns | Thorn damage heals 1, twice a second at most |
| Spore + Root | Rooting Spores | Spore bursts root for 1.2 s |

## Testing in the engine
- **Power Test Arena:** open `scenes/test/power_test_arena.tscn` and press **F6**, or pick it in the main menu.
- **F1** (or `` ` ``) opens the unified Dev Console in every scene — switch to the **Powers** tab (and click **Pin** to keep it open while playing) or type commands like `power thornskin 3`, `try wall_bloom`, `build 6`, `reward heartwood`, `form rose`, `keep on`, `calm on`, or `win`.
- **Automated:** `godot --headless --path . --script res://tests/test_run_powers.gd` (add `-- tank`, `-- rose` or `-- loop` for one part).

## Changing things
- **Numbers and text:** the `.tres` files in `resources/powers/`, in the Inspector. `{v}` in the text becomes the level's value.
- **Radii, durations, cooldowns:** constants at the top of `player_powers.gd`.
- **Odds:** level odds in `run_powers.gd`, Heartwood and Growth odds in `run_rewards.gd`.
- **A new power:** add a `.tres`, list it in `power_catalog.tres`, write its effect in `player_powers.gd` and its setup in `power_tryout.gd`. The test then covers it by itself.
