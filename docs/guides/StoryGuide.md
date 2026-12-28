# Story guide

How the game remembers what happened, and how to attach lore to it.

## Add a beat (no code)
A **beat** is one conversation plus when to tell it. Every `.tres` in `forest-return/resources/story` is one, subfolders included.

1. In Godot, duplicate a beat in `resources/story` that is close to what you want, and name it. The file name is its id.
2. Set **Moment** and **About**, for example `DEATH` and `harvester`: the Harvester killed the player.
3. Add **Conditions** if it needs any, for example `deaths`, `harvester`, `EXACTLY`, `3`.
4. Write **Script Text**, one speech per line:
   ```
   mother_tree: Three times now it has thrown you back to me.
   player: There is something alive in there.
   ```
   A line without a speaker continues the speech above it.

Play the game and press **F1** (or `` ` ``) to open the Dev Console → **Story** tab to see every beat, what it is still waiting for (`why <beat>`), stage its requirements, or play it at once.

## Moments
| Moment | When | About |
| :-- | :-- | :-- |
| `DEATH` | All players are down, before the summary | The killer |
| `HUB` | Arriving at the Mother Tree | Who ended the last run. Empty after giving up or winning |
| `BOSS_START` | Before the fight | The boss |
| `BOSS_BEATEN` | The boss was freed | The boss |
| `ROOM_CLEARED` | A normal room was cleared | The floor: `FL-01`, `FL-02`, `FL-03` |
| `HIDEOUT` | Inside a rat hideout | The floor |

Leave About empty for any. Bosses are `harvester`, `conduit_centipede`, `sovereign_glasshouse`; other enemies are named after their
folder in `scenes/enemies`. Dying in a boss fight always counts as killed by the boss.

## Conditions
| Fact | Counts | About |
| :-- | :-- | :-- |
| `runs` | Runs started on Floor 1 | |
| `deaths` | Deaths of the whole party | The killer |
| `kills` | Enemies broken, bosses not included | The enemy |
| `boss_met`, `boss_beaten` | Boss fights started, bosses freed | The boss |
| `rooms_cleared`, `hideouts` | Rooms cleared, hideouts visited | The floor |
| `area_cleared`, `tree_planted` | Hub areas cleared, trees planted | The hub area |

Tests: `AT_LEAST`, `EXACTLY`, `AT_MOST`, `EVERY` (every 5th). **This Run** counts only the current run; in the hub, the one that just ended.
"Never beaten" is `boss_beaten`, `AT_MOST`, `0`. The count already includes what just happened: on the first death `deaths` is 1.

## Order
- A beat is told once, unless **Repeatable** is on.
- **After**: these beats must have been told first. **Unless Told**: never once one of these was told.
- One beat is told per moment: the highest **Priority**, and on a tie the one with an About. The others keep waiting.
- A beat with `EXACTLY` that loses to another can miss its chance. Use `AT_LEAST` when it must be seen.

## From code
```gdscript
StoryState.count(StoryState.BOSS_BEATEN, &"harvester")  # how often
StoryState.count(StoryState.DEATHS)                      # every death
StoryState.was_told(&"death_harvester_1")                # this beat already?
StoryState.record(&"met_the_shaman")                     # a fact of your own, usable in conditions
```
Call `StoryState.save()` after recording a fact of your own that must survive at once; leaving a scene also saves.

## Parts (`scripts/story`)
| File | Does |
| :-- | :-- |
| `story_state.gd` | Counts and told beats, saved in `user://story.cfg` |
| `story_beat.gd`, `story_condition.gd` | The resources above |
| `story_catalog.gd` | Finds the beats, picks one, reports mistakes |
| `story_cast.gd` | Who can speak: name and portrait. Add new speakers here |
| `story_director.gd` | One per scene, made by `GameUIController`: records and tells |

The screen is `scenes/ui/screens/story_screen.tscn`. Testing uses the unified **Dev Console** (`F1` / `` ` ``, `scripts/dev/dev_console.gd`); `reset story` (or **Reset Story** on the Story tab) restarts the story.
A new moment is a value in `StoryBeat.Moment`, a delay in `StoryDirector.DELAY`, and a call to `tell()`.
`tests/test_story.gd` also checks every beat for unknown speakers and misspelled ids. Renaming a beat makes it new again.
Test arenas count nothing. Tests started with `godot -s` never touch the real story.
