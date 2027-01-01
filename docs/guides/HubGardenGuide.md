# Hub garden guide

The Mother Tree's home is a level of eleven places joined by doors. Six start buried in trash. Scrap clears them for good; seeds plant trees; trees grow with every run, and the Mother Tree comes alive with them.

> **State:** everything around the Mother Tree and the rats' quarter is finished. The Garden, the Archive, the Greenhouse, the Orchard and the Old Dock still have simple boxes for walls. The Archive's wall and the practice yard come in later steps.

## The places

```
 ORCHARD ─ GARDEN ──── THE HEART ──── ROOT HOLLOW ──── WAY UP
 GREENHOUSE ─┘ │       Mother Tree    forms, weapons   Floor 1
               │            │ The Spill, Rat Door         │
            ARCHIVE ── RAT VILLAGE ── LANTERN ROW ──── OLD DOCK
```

| Place (node name) | Opens with | What is there |
| :--- | :--- | :--- |
| The Heart (`heart`) | | The Mother Tree, her rings, 2 beds, where you wake up. The Pup, until the rats' door opens |
| Root Hollow (`root_hollow`) | | The four forms, the weapon cradle, the practice robot |
| The Way Up (`way_up`) | | The tunnel to Floor 1, the Pressure Gauge |
| The Garden (`garden`) | | 10 beds in rows by tree, the 3 rare trees, the Gardener |
| The Spill (`spill`) | 40 scrap | The hall in front of the rats' door, 1 bed |
| Rat Village (`village`) | The Rat Door | Elder, Villager, Pup, Blacksmith, the lantern wall |
| Lantern Row (`lantern_row`) | 80 scrap | Trader, Seamstress, Shaman, Sentinel, 1 bed |
| The Old Dock (`old_dock`) | 120 scrap | 1 bed, the dead lift. Later the practice yard |
| The Archive (`west_gallery`) | 160 scrap | 1 bed, empty shelves. Later the collection |
| The Greenhouse (`cold_store`) | 200 scrap | 4 beds |
| The Orchard (`long_yard`) | 260 scrap | 5 beds |

A buried place can be cleared from any door a player can stand at. The ring lies in front of that door. Rats who come home before their own place is open wait elsewhere, at a marker called `<Name>Waits`: the Pup in the Heart, the others in the village.

## How it plays

- **Money comes home.** Scrap and seeds a run did not spend go to the hub when the run ends, won or lost. In the hub the HUD shows what is at home.
- **Clear a place:** stand in its ring for 1.2 seconds. No button, so it works the same on touch, gamepad and in co-op.
- **Plant:** stand in a bed, pay seeds. Lumen Willow, Ember Maple or Moon Blossom, depending on the bed.
- **Grow:** sapling, *young* after 1 run, *grown* after 3. A run counts once a robot was broken or a room cleared.
- **The Mother Tree** has four looks (bare, then three stages of leaves, flowers and light). A new stage gets a short camera shot.

- **Find the way:** slices of fallen trees lead from the spot where you wake up, through the Root Hollow, to the tunnel.
- **Practice robot:** stands in the Root Hollow beside the weapon cradle. It takes every blow, never bites and never breaks. Above it stands the damage and the number of hits since you started; after 2 seconds of calm it starts again. Nothing you do to it counts as a feat. Script: `practice_robot.gd`.

- **Homes:** every rat has one, dark until that rat is home; then its windows light up. Near a dark home you read where its rat may be found (the same hints as on the lantern wall). In the village: Elder, Blacksmith, Pup. In Lantern Row: Seamstress, Shaman, Sentinel, Trader. Script: `hub_home.gd`; the model needs a part called `Glow`.
- **The rats' gates** (`hub_door.gd`) swing open together once the Rat Door is opened, and stay open.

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
- **Rare trees** stand on three platforms along the back wall of the Garden. Until a seed is found, a faint shape shows which tree is missing and the sign says where to look. Planting is free, and from then on two new powers can turn up in runs. A seed found in a run goes home at once, even if you fall later.
- **Fruit:** after its first run a rare tree bears fruit. Press interact to pick it. You carry one at a time, each player their own, and it stays until you change it. The first power choice of every run then always has one of that tree's two powers.

| Tree | Shape | Where its seed is | Adds |
| :--- | :--- | :--- | :--- |
| Needle Pine | A dark green spire with lime cones | The first sealed cage you win | Needle Fan, Root Thread |
| Honey Fig | A wide golden crown with hanging figs | The clue in the Sorting Annex | Overflow, Drifting Spore |
| Tar Cypress | A violet flame over black pools | The first danger room cleared on Floor 2 or higher | Tar Grave, Undertow |

Models: `run.sh rare` in the hub kit (`rare.py`). Names, colours, seeds and the fruit: `grove.gd`. Platform and sign: `hub_rare_bed.gd`. Try it: `rare all plant`, then `grow 1`.

## Weapon roots

The root cradle in Root Hollow shows the two other weapons of player 1's form, dark until they are earned. Press interact to choose. A choice is free, each player has their own, and it stays until changed. The Sprout has no weapon roots.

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

It stands in the Way Up once the last boss was beaten (`hub_gauge_spot.gd`, placed by the marker `GaugeSpot` in `way_up.tscn`). Its valves are explained in `PowersAndRewardsGuide.md`. Try it with `pressure unlock`.

## Try it in the engine

Open `scenes/rooms/base_level.tscn`, press **F6**, then **F1** (or `` ` ``) for the Dev Console (**Powers** / **Story** tabs or commands: `area next`, `plant`, `grow 1`, `bury`, `scrap 100`, `seeds 10`, `reset story`, `ring all 1`, `rare all seed`).

The save is `user://garden.cfg`. Rings and rare trees: `tests/test_tree_rings.gd`. Automated check: `tests/test_hub_garden.gd` (also walks a grid over the whole home: buried places are closed, every place, bed and rat can be reached, and the way up is under 8 seconds away for the Tank).

## Change it

- **Prices, time in the ring:** select an area under `Areas`, or a bed, and edit `price`. `YOUNG_AGE` and `GROWN_AGE` are in `scripts/hub/hub_garden.gd`; the Mother Tree's stages are `STAGES` in `mother_tree.gd`.
- **Layout:** open a place in `scenes/hub/` and edit it by hand; `base_level.tscn` only puts the places next to each other. `gen_hub_places.py` in the hub kit wrote their first version: running it again overwrites hand-made changes. `gen_hub.py` made the old hall and is no longer used.
- **Doors:** every place has a marker in `Doors` for each neighbour, with the neighbour's node name. Signs, rings and the question "can a player get there" all come from these. The gap in the wall must be at the same spot in both places.
- **New place:** an instance below `Places`, a marker in `Doors` on both sides, and inside `HALL` in `hub_life.gd` (the floor material has the same numbers).
- **New area or bed:** also raise `AREAS` / `BEDS` in `hub_garden.gd`. The id (node name) is what is saved: do not rename it later. A bed may stand in any place.
- **Models:** `ArtSource/05_Generators_Source/hub_kit/run.sh tree|heaps|plants|rare|village|places|homes|textures`; Blender files are in `ArtSource/Hub/`. `places` are the finished shells (walls, doorways, floor pieces); `homes` has those of the rats' quarter and every home. Collision is in the scenes, and so are the plain boxes that cast the shadow of the walls.
- **Story:** the facts `area_cleared` (about the area id) and `tree_planted` are counted for story beats.

## Parts (`scripts/hub`)

| Script | Does |
| :--- | :--- |
| `hub_garden.gd` | What is remembered, and the save |
| `hub_life.gd` | Runs the hub: money, growing, moss and grass, camera |
| `hub_place.gd` | A place: its size, its doors and their signs |
| `hub_area.gd` | A buried place and how it comes free |
| `hub_door.gd`, `rat_door_spot.gd` | The village's doors, and the ring that opens them |
| `hub_bed.gd` | A bed and its tree |
| `hub_spot.gd` | The ring that takes scrap or seeds |
| `tree_rings.gd`, `hub_ring_spot.gd` | The rings: prices, sides and numbers; the spot where they are turned |
| `hub_root_spot.gd` | The cradle where weapon roots are chosen |
| `grove.gd`, `hub_rare_bed.gd` | What trees give to a run, and the beds of the rare ones |
| `mother_tree.gd` | Her stages and sap light |
