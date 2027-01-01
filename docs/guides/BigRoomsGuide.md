# Big rooms (dungeon chambers)

A big room is explored, not fought in waves. Floor 1 has the first one, the **Sorting Annex**: plants to one side, scrap to the other.

## How it plays
1. Its **violet door** appears once per floor run: half the time after room 1, else after room 2. A plain door is always beside it. A room with a door to a trapped rat has no violet door.
2. It counts as one of the 5 rooms and gives a power of level 2 or more, plus 35 extra scrap.
3. Robots land only in the **zone** you walk into, and they cannot cross the striped lines on the floor.
4. Beat each wing, then hit its **fuse** twice. Two broken fuses open the office.
5. Beat the office and the exits open. The broken robot there can be looked at: the first clue of Floor 1, and 3 seeds each visit.

**Secrets:** the Sprout can crawl through the grate in the bay straight into the office, which also opens the gate for the other player. The Tank's fully charged heavy breaks the cracked wall in the plant wing: scrap and a garden.

**Two players:** either one wakes a zone. Beating a zone brings a fallen player back. The exits wait until every robot that woke is gone.

## Try it
Console on Floor 1: `door annex`. `win` clears it. `form sprout` and `form tank` try the secrets.

## Change it
- **Layout:** `tools/room_sketcher/blueprints/room_chamber_sorting_annex.room.json`.
- **Zones, robots, props, lights:** the numbers in `tools/build_sorting_annex.py`. Then run `python tools/build_sorting_annex.py`. It replaces the scene, so edits made in the scene are lost.
- **Odds:** `chamber_door_chance` in `floor1_room_pool.tres`. **Extra scrap:** `CHAMBER_SCRAP` in `room_run_manager.gd`.

## The parts, in `scripts/rooms/dungeon/`
| Part | What it does |
|---|---|
| `dungeon_chamber.gd` | Runs the room. A node called `Chamber` in the room scene; the other parts are its children |
| `dungeon_zone.gd` | Wakes its own robots and keeps them in. Markers below it are landing spots |
| `dungeon_fuse.gd`, `dungeon_gate.gd` | The lock: one lamp per fuse |
| `dungeon_cracked_wall.gd`, `dungeon_crawl_grate.gd` | The secrets |
| `dungeon_clue.gd`, `dungeon_prompt.gd` | Something to look at, and the button prompt |

For another floor, set `chamber_scene_path` and `chamber_title` in its room pool. Check with `tests/test_dungeon_chambers.gd`.
