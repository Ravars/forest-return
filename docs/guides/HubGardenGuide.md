# Hub garden guide

The Mother Tree's hall starts buried in trash. Scrap clears it for good, area by area; seeds plant trees in the freed ground; trees grow with every run, and the Mother Tree comes alive with them.

## How it plays

- **Money comes home.** Scrap and seeds a run did not spend go to the hub when the run ends, won or lost. In the hub the HUD shows what is at home.
- **Clear an area:** stand in its ring for 1.2 seconds. No button, so it works the same on touch, gamepad and in co-op.
- **Plant:** stand in a bed, pay seeds. Lumen Willow, Ember Maple or Moon Blossom, depending on the bed.
- **Grow:** sapling, *young* after 1 run, *grown* after 3. A run counts once a robot was broken or a room cleared.
- **The Mother Tree** has four looks (bare, then three stages of leaves, flowers and light). A new stage gets a short camera shot.

| Area (id) | Scrap | Beds, seeds each | Needs |
| :--- | :--- | :--- | :--- |
| Around the tree | free | 2, 4 | |
| The Spill (`spill`) | 40 | 3, 5 | |
| Lantern Row (`lantern_row`) | 80 | 4, 5 | |
| The Old Dock (`old_dock`) | 120 | 3, 6 | |
| West Gallery (`west_gallery`) | 160 | 4, 7 | |
| Cold Store (`cold_store`) | 200 | 4, 7 | |
| The Long Yard (`long_yard`) | 260 | 5, 8 | The Spill |

## Her rings

In front of the Mother Tree lie five rings. Press interact there. Seeds grow a ring **once**; each has **two sides**, and changing sides is **free**. In co-op a ring is paid for once and each player wears their own side.

| Ring | Seeds | Opens | One side | Other side |
| :--- | :--- | :--- | :--- | :--- |
| Bark | 4 | from the start | Thick Bark: +15 max health | Morning Dew: heal 5 per cleared room |
| Step | 6 | she has leaves | Second Step: one more dash | Ramming Step: the dash hits for 12 and throws back |
| Core | 8 | she has leaves | Quick Sap: special 20% sooner | Rich Sap: special +30% damage |
| Bud | 10 | she has flowers | Second Look: new cards twice per run | Early Bloom: first power is level 2 or higher |
| Scar | 14 | full bloom | Bare Thorns: +30% damage below 35% health | Hard Shell: first hit in a room is halved |

## Trees that help

- **Grown trees**, once the **Gardener** is home: each Lumen Willow +2 max health, each Ember Maple +2% healing, each Moon Blossom +1% chance of a level 2 power. The total is at the bottom of the rings screen.
- **Rare trees** have three beds of their own beside her. Planting is free, and from then on two new powers can turn up in runs. A seed found in a run goes home at once, even if you fall later.

| Tree | Where its seed is | Adds |
| :--- | :--- | :--- |
| Needle Pine | The first sealed cage you win | Needle Fan, Root Thread |
| Honey Fig | The clue in the Sorting Annex | Overflow, Drifting Spore |
| Tar Cypress | The first danger room cleared on Floor 2 or higher | Tar Grave, Undertow |

Their models are the three common trees in other colours, until they get their own.

## Weapon roots

The root cradle beside the rings shows the two other weapons of player 1's form, dark until they are earned. Press interact to choose. A choice is free, each player has their own, and it stays until changed. The Sprout has no weapon roots.

| Form | Root | Attack | Heavy attack | Feat (during a run) |
|---|---|---|---|---|
| Tank | Swinging Stump | Long, heavy swings that reach a crowd | Hold: whirl it around you while you walk. Let go: throw it down ahead | Hit 4 robots with one swing |
| Tank | The Gate | Short, fast shoves | Hold: block the front. Each block adds to the slam but breaks one of four planks (a heavy blow two) and lets 30% through. A last-moment block is free and counts twice. Without planks the Gate is broken for 5 s | Be hit while charging and still land the blow, 8 times |
| Stalker | Split Cane | An endless chain of quick cuts while walking. Close hits light the joints, each lit joint is faster | Throw one cane into a robot, press again to leap to it and tear it out | Destroy 20 robots right beside you |
| Stalker | Crook | Three wide blows that pull robots in, the last gathers all ahead | Hook a robot, swing it round and hurl it. Big robots pull the Stalker to them instead | Hit 3 robots with one vault |
| Rose | Bramble Whip | Long lashes, a bud on everyone | Stand still, all buds around bloom | Buds on 4 robots at once |
| Rose | Hornet Thorn | Stabs fly through the robot, two buds | The lance jumps between budded robots | 12 last-moment dodges |

Damage, timing and reach: `resources/player/<form>/roots/*.tres`. Names, texts and feat goals: `scripts/player/roots/weapon_roots.gd`. The Gate's planks: `gate_guard.gd`. Clips of their own: `assets/player/weapon_roots/<root>_clips.glb`, made by `ArtSource/05_Generators_Source/weapon_roots_kit/wr_anim_*.py`; a clip named with the root's prefix stands in for the plain one. Other special rules: constants in `player_tank.gd`, `player_stalker.gd`, `player_rose.gd`. Console: `root gate`. Test: `tests/test_weapon_roots.gd`.

## The Pressure Gauge

It stands right of the way up once the last boss was beaten (`hub_gauge_spot.gd`, placed by `GAUGE_SPOT` in `hub_life.gd`). Its valves are explained in `PowersAndRewardsGuide.md`. Try it with `pressure unlock`.

## Try it in the engine

Open `scenes/rooms/base_level.tscn`, press **F6**, then **F1** (or `` ` ``) for the Dev Console (**Powers** / **Story** tabs or commands: `area next`, `plant`, `grow 1`, `bury`, `scrap 100`, `seeds 10`, `reset story`, `ring all 1`, `rare all seed`).

The save is `user://garden.cfg`. Rings and rare trees: `tests/test_tree_rings.gd`. Automated check: `tests/test_hub_garden.gd` (also walks a grid over the hall to prove that buried areas are closed and every bed can be reached).

## Change it

- **Prices, time in the ring:** select an area under `Areas`, or a bed, and edit `price`. `YOUNG_AGE` and `GROWN_AGE` are in `scripts/hub/hub_garden.gd`; the Mother Tree's stages are `STAGES` in `mother_tree.gd`.
- **Layout:** edit the tables at the top of `ClaudeModels/Source/hub_kit/gen_hub.py` and run it. It writes the whole scene, so changes made by hand in `base_level.tscn` are lost; use one or the other.
- **New area or bed:** also raise `AREAS` / `BEDS` in `hub_garden.gd`. The id (node name) is what is saved: do not rename it later.
- **Models:** `ClaudeModels/Source/hub_kit/run.sh tree|heaps|plants|village|shell|textures`; Blender files are in `ClaudeModels/Hub/`.
- **Story:** the facts `area_cleared` (about the area id) and `tree_planted` are counted for story beats.

## Parts (`scripts/hub`)

| Script | Does |
| :--- | :--- |
| `hub_garden.gd` | What is remembered, and the save |
| `hub_life.gd` | Runs the hub: money, growing, moss and grass, camera |
| `hub_area.gd` | A buried area and how it comes down |
| `hub_bed.gd` | A bed and its tree |
| `hub_spot.gd` | The ring that takes scrap or seeds |
| `tree_rings.gd`, `hub_ring_spot.gd` | The rings: prices, sides and numbers; the spot where they are turned |
| `hub_root_spot.gd` | The cradle where weapon roots are chosen |
| `grove.gd`, `hub_rare_bed.gd` | What trees give to a run, and the beds of the rare ones |
| `mother_tree.gd` | Her stages and sap light |
