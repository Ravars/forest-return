# Intro guide

How the game begins, which forms are unlocked when, and how to try each part.

1. **Run 1:** the Sprout falls into an ambush nobody survives, a cleanup robot throws it down the chute, and the Mother Tree explains.
2. **Hub:** the Sprout walks around. There are no root rings yet, and the tunnel leads to the rescue.
3. **Run 2, the rescue:** three rooms with fists only. In the last one, clear the room and punch the pod three times. The captive becomes a seed and falls down the chute with the Sprout.
4. **Hub:** the Mother Tree grows the seed into the **Bamboo Stalker**. The tunnel now leads to Floor 1.

Falling in Run 2 has no death screen: back to the Mother Tree, and each try hurts less.

## Unlocks
| Form | Unlocked by |
| :-- | :-- |
| Bamboo Stalker | the rescue |
| Tank | beating the Harvester (after the rescue) |
| Briar Rose | beating the Conduit-Centipede (after the rescue) |

## The seed film

The first time one of those two bosses falls, the run stops for about 15 seconds: the form's seed leaves the wreck,
falls down the pipe and takes root at the Mother Tree, where the new form is seen for the first time. After it the
fight's room is as it was, the lift opens and the run goes on. It can be skipped, and is never shown twice.

- Watch it at any time: **F1** (or `` ` ``) → `film tank|stalker|rose` (or the **Story** tab). This unlocks nothing.
- `scenes/intro/seed_film.tscn` + `scripts/intro/seed_film.gd`; when it plays: `GameUIController._give_boss_scrap()`.
- Seeds: `F1I_TankSeed`, `F1I_BambooSeed`, `F1I_RoseSeed`, built with `build.py -- seeds` / `-- rescue`.
- Test: `tests/test_seed_film.gd`.

Change it in `UNLOCKS` and `HINTS` in `scripts/player/player_forms.gd`. The floor and boss buttons of the Playtest drawer, the Dev Console `form` command (or Powers tab) and scenes started from the editor have every form open; Play Together (co-op) follows the same story progression and Sprout intro as singleplayer.

## Try it
- Main menu > Playtest > **Intro (run 1)** or **Intro (run 2 · the rescue)**. Nothing saved is lost.
- Dev Console (**F1** / `` ` ``) → **Points** tab: `point new`, `point intro.done`, `point rescue.done`, or `reset story`.
- `win` in a room clears it at once.
- `tests/test_intro.gd`, `tests/test_rescue.gd`

## Change it
| What | Where |
| :-- | :-- |
| Enemies per room, third room, scenes | `ClaudeModels/Source/f1_rooms_kit/gen_rescue.py` (the scenes are generated: edit it and run it) |
| Damage taken, help per try, healing | constants on top of `scripts/intro/rescue_run.gd` |
| Words | `resources/intro/*.tres`. A beat with the same file name is not new, so "Forget everything" to hear it again |
| Pod and seed models | `props_intro.py` in the same folder, built with `build.py -- rescue` |
