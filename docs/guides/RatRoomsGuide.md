# Rat Rooms Guide

> The safe rooms between fights: buy, rest and trade for the current run. Built in `forest-return/scripts/rooms/hideout/`.

## How it plays
1. Fallen robots and cleared rooms give **scrap**. It belongs to the run: a new run starts at 0. Co-op players share it.
2. **Seeds** come from breaking what the robots grow. See "Seeds" below. They are shared and belong to the run too.
3. After a fight, a gold door signed **RATS** may open (40% per room on Floors 1, 2 and 3, one visit per floor). If nobody has been to the rats by the last room before the boss room, the door is certain there. It does not count as one of the five rooms.
4. Inside, rats with a sign over their head deal with you. Stand by one and press **E** or **Attack** (touch: the attack button).
5. Walking in no longer heals. Healing is one of the tea keeper's three choices.

| Rat | Sign | What it does |
|:--|:--|:--|
| Trader | SHOP | Six goods for scrap, each sold once per visit |
| Tea Keeper | REST | One free choice per visit: heal to full, +15 max health, or +1 level on a power |
| Elder | TRADE | Takes seeds, powers or health, never scrap |

Each co-op player gets their own goods, rest and trades.

## The shop
| Goods | Price | Effect |
|:--|:--|:--|
| New power | 45 / 85 / 140 by level | A power you do not own |
| Growth | 70 / 100 | +1 level on a power you own (to level 2 / 3) |
| Heartwood | 70 | +20 max health |
| Root Stew | 25 | Heals 40% |
| Whetstone | 60 | +10% damage (up to 3) |
| Tar Bark | 60 | -8% damage taken (up to 3) |
| Oiled Roots | 45 | +7% walking speed (up to 3) |
| Magnet Ring | 50 | +25% scrap found (up to 2) |
| Phoenix Seed | 130 | The next fall brings you back with half health (1) |

The cart holds one common charm. Another takes the place of anything the trader cannot offer you. Charms show above the health bar.

## The trades
| Trade | You give | You get |
|:--|:--|:--|
| Sow | 12 seeds | A new power, level 2 or higher |
| Feed | 10 seeds | +1 level on a power |
| Swap | A power | Another power at the same level |
| Graft | 20 max health (never below 60) | +1 level on a power |
| Sell a power | A power | 35 / 65 / 100 scrap by level |
| Sell sap | 30 health | 45 scrap |

The elder never takes a power that another one of yours needs.

## Seeds
The robots keep plants in pots and glass to experiment on them. Breaking the container frees the plant: it becomes seeds, and the new props also leave a small sprout growing on the floor. Your hits, dashes, and robots that charge through all break them.

| Breakable | Where | Seeds |
|:--|:--|:--|
| Terrarium | Floor 1 | 1 (also heals 8) |
| Seed pod, lotus bell | Floors 2, 3 | 1 (also heals 8) |
| Herb shelf, orchid stand | Floors 2, 3 | 2 |
| **Test pot:** a seedling wired to a battery | All floors | 2 |
| **Graft rig:** a flower held in the air by clamps | All floors | 3 |
| **Sprout garden:** two drilled rows under a work lamp | All floors | 4 |

The three experiments in bold stand in 1 to 3 random places per combat room, out of five. Crates and barrels give none.

## What a run earns
An enemy gives 2 scrap plus 1 for every 20 of its health, a cleared room 10, a boss 80. That is about 47 per room on both floors. Enemies that other enemies summon give nothing.

## Trying it
Press **F1** (or `` ` ``) in a run to open the Dev Console (**Powers** tab or type): `door hideout`, `scrap 100`, `seeds 10`, `hurt 50%`, `charm none`.

Automated: `godot --headless --path . --script res://tests/test_rat_services.gd` (add `-- visit`, `-- rooms`, `-- charms`, `-- deals` or `-- coop` for one part).

Seeds: `res://tests/test_plant_experiments.gd` (add `-- props`, `-- 1`, `-- 2` or `-- 3` for one part).

## Changing things
- **Seeds per breakable:** `SEEDS` in `scripts/environment/breakable_prop.gd`. **Seed prices:** `SOW_SEEDS` and `WATER_SEEDS` in `rat_deal.gd`.
- **Where experiments can stand:** the markers under `InteriorSlots/GardenSlots` in each room. **How many per room:** `FEWEST` and `MOST` in `scripts/environment/plant_experiments.gd`.
- **Their models:** `ClaudeModels/Source/seed_props_kit/` (`build.py`, `props.py`). `find_slots.gd` and `place_slots.py` there put the markers back if a room is generated again.
- **Prices, amounts and card texts:** top of `rat_deal.gd`. **Charms:** `scripts/powers/run_charms.gd`.
- **What the rats say, and which deals each one has:** `INFO` in `rat_service_flow.gd`.
- **Scrap earned:** `scrap_worth()` and `ROOM_CLEAR_SCRAP` in `room_run_manager.gd`, `BOSS_SCRAP` in `game_ui_controller.gd`.
- **How often the door shows:** `hideout_door_chance` and `max_hideouts_per_floor` in `resources/rooms/floor*_room_pool.tres`.
- **Another rat that deals:** drop `rat_npc.tscn` in a hideout and set **Service** in the Inspector.
