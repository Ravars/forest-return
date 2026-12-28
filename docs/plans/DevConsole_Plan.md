# Dev Console: one tool for all testing

> **Status:** Implemented (27–28 Dec 2026). See [DevConsoleGuide.md](DevConsoleGuide.md) for the live usage reference.
> **Replaced:** the legacy F1, F2, F3 and F4 panels.
> **Made for:** testing the missions in [RatsComeHome_Plan.md](RatsComeHome_Plan.md).

## 1. Short version

- **One key, one place.** `F1` (or the key above Tab) opens a console in **every** scene, the main menu included.
- **Jump to any story moment with one line.** `point blacksmith.active` sets the story, the base, the money and the form, then loads the right scene.
- **Your real save is safe.** Points play in a **sandbox** save. `sandbox off` brings your own game back.
- **The panels stay, as pages.** Powers and Audio are better to look at than to type. They become pages of the console, and their buttons run the same commands.
- **Build first:** the console, the sandbox and the story points (step 1 in section 8). That is what you need now, and no old tool has to change for it.

## 2. What exists today

| Tool | Key | What it does | Problem |
|:--|:--|:--|:--|
| Dev tools | F1, `` ` `` | Win, lose, heal, kill, reroll, next room, go to floors and bosses | A button for each floor, more with every floor |
| Powers | F2 | Powers, Try, rewards, scrap, seeds, hideout, hub garden, form | Hub and rats ended up in the powers panel |
| Story | F3 | Facts, beats, 7 mission presets, seed films | Presets **wipe your real story and garden** |
| Audio monitor | F4 | What played, how often, preview, report | Fine, only separate |
| Performance | F9 | FPS overlay | Fine |
| Playtest drawer | Main menu | Floors, bosses, arenas, intro | Only in the main menu |

**Problems the new tool should fix**

1. **Presets set only half the state.** They set facts and told beats, but no scrap, cleared areas, trees, weapon levels or form, and they do not change scene.
2. **Presets are copied code.** Each new mission repeats the setup of all earlier ones in `story_dev_presets.gd`. Eight missions would make that long and easy to break.
3. **No way back.** `apply_preset()` starts with `StoryState.reset()`, which also buries the garden.
4. **They ship with the game.** F1, F2 and F3 have no debug check, so a player of a release build can open them. Only the audio monitor turns itself off.
5. **F1 to F3 only exist where the game HUD is,** so not in the main menu, the co-op lobby or the audio lab.

## 3. How it looks and behaves

```
┌ Console ─ Points ─ Story ─ Powers ─ Audio ───────────── SANDBOX: blacksmith.active ┐
│ > point blacksmith.active                                                          │
│   Sandbox on. Harvester beaten, Pup home, 80 scrap, form: Tank. Loading Floor 1.  │
│ > why hub_gardener_missing                                                         │
│   Waiting for: rooms_cleared FL-02: at least 3 (now 0)                             │
│ > god                                                                              │
│   God mode is on.                                                                  │
├────────────────────────────────────────────────────────────────────────────────────┤
│ > power bram_                                                                      │
│   bramble_blow   0-3   Heavy attacks grow thorns where the enemy lands             │
└────────────────────────────────────────────────────────────────────────────────────┘
```

| Feature | How |
|:--|:--|
| **Suggestions** | Appear while typing, for commands *and* values: powers, beats, enemies, forms, sounds. `Tab` fills in, arrows choose |
| **Forgiving** | Capitals do not matter. A typo gets "Did you mean `power`?" |
| **History** | Arrow up, kept after closing the game |
| **Several at once** | `god; scrap 200; goto f2` |
| **Hotkeys** | `bind f6 point blacksmith.active`. `F5` repeats the last line by default |
| **Scripts** | `run smith_test` plays a text file with one command per line, from `user://dev/scripts/` |
| **The game waits** | The game is paused while the console is open, and goes on when it closes |
| **Pages can stay open** | The pin keeps Powers or Audio open beside the game while you play, as F2 and F4 do today |
| **Phone** | The DEV button opens it on **Points**, where every point is a button. Nothing has to be typed |
| **Co-op** | Player commands act on player 1. Add `@2` or `@all`: `heal @2` |

**Why it must pause:** the hero reads the keyboard directly, so typing "wasd" would make them walk behind the console. Pausing solves this, and the game already ignores the first frames after a pause.

## 4. Story points

A point is a complete state of the game: story, base, money, weapon levels, form and place.

Each point names the one **before** it and lists **only what is new**. The console plays the whole chain from a new game. So adding a mission means adding a few lines, and a fix to an early point reaches every later one.

```gdscript
&"blacksmith.ready": {
	"after": &"pup.home",
	"about": "Harvester beaten. The Elder asks for help.",
	"facts": {"boss_met/harvester": 1, "boss_beaten/harvester": 1},
	"scrap": 80,
	"scene": "hub",
},
&"blacksmith.active": {
	"after": &"blacksmith.ready",
	"about": "The bulkhead is on Floor 1.",
	"told": [&"hub_blacksmith_missing"],   # its grants_fact is set too
	"form": "tank",
	"scene": "f1",
},
```

**Every mission gets the same three names**, so you never have to look them up:

| Ending | State | Starts in |
|:--|:--|:--|
| `.ready` | The rat is missing, nobody has said it yet | Base, the talk begins |
| `.active` | The mission is given, the right form is chosen | The place where it is done |
| `.home` | The rat was just freed | Base, the thank-you talk begins |

**The list**

| Point | Possible |
|:--|:--|
| `new`, `intro.done`, `rescue.done` | Now |
| `pup.ready` `.active` `.home` | Now |
| `blacksmith.ready` `.active` `.home` | Now |
| `gardener.ready` `.active` `.home` | Now |
| `boss1.beaten`, `boss2.beaten`, `boss3.beaten` | Now |
| `door.ready` `.home` (the Rat Door) | With that mission |
| `trader`, `tinker`, `shaman`, `sentinel` | With each mission |
| `ending`, `everything` | `everything` now, `ending` with mission 8 |

`point next` goes to the next one in the chain, so you can walk through the whole story. `point` alone lists all of them and marks where you are.

**Three rules**

- Going past a point counts its talk as heard. `pup.home` starts the Pup's thank-you talk, `blacksmith.ready` comes after it.
- A point turns the **form locks on**, as in a real game. Otherwise you would test missions with forms the player cannot have yet.
- **Building a mission includes adding its points.** The test in section 7 fails when a mission has none.

## 5. The sandbox

| Command | Does |
|:--|:--|
| `point ...` | Switches to the sandbox by itself |
| `sandbox on` | Copies your real game into the sandbox, to try things on it |
| `sandbox off` | Back to your real game, exactly as it was |
| `save <name>` / `load <name>` | Keeps and restores a sandbox state, for example just before a bug |
| `undo` | Takes back the last command that changed the story or the base |

While it is on, a small **SANDBOX** tag stays on the screen. Closing the game always returns to the real save.

**How:** `StoryState.path` and `HubGarden.path` can already be pointed at another file, which the tests use. The sandbox does the same with `user://dev/story.cfg` and `user://dev/garden.cfg`. Weapon levels and the intro are inside those two files, so nothing else is needed.

Commands such as `fact`, `beat stage`, `weapon` or `area clear` change saved things. In the real game they answer *"This changes your real save. Use `sandbox on`, or add `!` to do it anyway."*

## 6. The commands

### Points, story and base

| Command | Example | Replaces |
|:--|:--|:--|
| `point [name\|next]` | `point pup.active` | F3 mission presets, "Before the rescue", "Rescue done" |
| `sandbox`, `save`, `load`, `undo` | `save before_bug` | New |
| `where` | | New: point, facts of the active mission, form, floor, room |
| `missions` | | New: every rat with ready, active or home, and what it waits for |
| `facts [filter]` | `facts rat_` | F3 list |
| `fact <name[/about]> [number]` | `fact boss_beaten/harvester 1` | New |
| `beats [ready\|told\|waiting]` | `beats ready` | F3 list |
| `why <beat>` | `why hub_pup_missing` | F3 list |
| `beat <play\|stage\|forget> <beat>` | `beat stage hub_pup_rescued` | F3 buttons |
| `arrive` | | "Trigger Hub" |
| `film <form>` | `film rose` | "Watch the seed of" |
| `area <name\|next\|all>` | `area spill` | "Clear next area" |
| `plant`, `grow [runs]` | `grow 3` | "Plant all beds", "A run goes by" |
| `bury` | | "Bury it again" |
| `weapon <form> <0-3>` | `weapon tank 2` | New, for the Anvil |
| `reset story` | | "Forget everything" |

### Places and rooms

| Command | Example | Replaces |
|:--|:--|:--|
| `goto <place>` | `goto b2` | Eight F1 buttons, the Playtest drawer |
| `restart` | | "Restart Level" |
| `win`, `next`, `reroll` | | F1, "Clear room" |
| `room <1-5>` | `room 5` | New |
| `door <hideout\|garden>` | `door hideout` | "Go to a hideout" |

**Places:** `menu` `hub` `f1` to `f4` `b1` to `b4` `intro` `rescue` `lobby` `quest.pup` `quest.blacksmith` `quest.gardener` `arena.enemy` `arena.power` `lab.audio`

### Player and enemies

| Command | Example | Replaces |
|:--|:--|:--|
| `heal`, `die` | `heal @2` | F1 |
| `hurt <amount\|%>` | `hurt 50%` | "Lose half health" |
| `god [on\|off]` | | Enemy arena only today |
| `form <name>` | `form rose` | F2 "Form" |
| `kill [all\|boss]` | `kill boss` | F1 |
| `spawn <enemy> [count]` | `spawn compactor 3` | New outside the arena |
| `calm [on\|off]` | | "Enemies don't attack" |
| `speed <number>` | `speed 0.25` | New |

### Run items

| Command | Example | Replaces |
|:--|:--|:--|
| `scrap`, `seeds` `<number>` | `scrap 200` | F2 |
| `power <name\|all\|none> [level]` | `power thornskin 3` | F2 |
| `try <power>` | `try wall_bloom` | F2 "Try". Closes the console to show it |
| `build [count]` | `build 6` | "Random build" |
| `reward <type>` | `reward heartwood` | "Drop reward" |
| `charm <name\|none> [count]` | `charm whetstone 2` | "Drop charms" |
| `keep [on\|off]` | | "Keep powers after death" |

`goto f3` alone starts with empty hands. `goto f3; build 6` gives a believable hero for that floor.

### Audio, speed and the console itself

| Command | Example | Replaces |
|:--|:--|:--|
| `audio` | | F4, opens the page |
| `audio play <clip>`, `audio stop` | `audio play ui_confirm` | F4 preview |
| `audio missing [group]` | `audio missing enemies_f4` | F4 "Unplayed" |
| `audio report`, `audio reset` | | F4 |
| `perf <off\|full\|mini>` | `perf mini` | F9, which keeps working |
| `help [command]`, `clear`, `bind`, `run` | `help point` | New |

## 7. How to build it

| Part | File | Does |
|:--|:--|:--|
| Starter | `scripts/core/dev_boot.gd`, autoload | In a debug build, loads the console. In a release, does nothing |
| Window | `scripts/dev/dev_console.gd` | Input line, output, suggestions, history, pages |
| Engine | `scripts/dev/dev_commands.gd` | Splits a line, finds the command, checks values, returns text and success |
| Commands | `scripts/dev/commands/*.gd` | One file per table above. Each command: name, values, help, function |
| Points | `scripts/dev/dev_points.gd` | The chain from section 4 |
| Sandbox | `scripts/dev/dev_sandbox.gd` | Save paths, snapshots, undo |
| Pages | `scripts/dev/pages/*.gd` | Points, Story, Powers, Audio |

A command returns its answer instead of printing it:

```gdscript
console.add("heal", [], "Full health", func(args: DevArgs) -> String:
	args.player.health.heal(args.player.health.max_health)
	return "Healed.")
```

So the console, a button, a hotkey and a test all use the same `run("heal")`.

**Things that will go wrong if forgotten**

| Trap | Do this |
|:--|:--|
| The key above Tab differs between keyboard layouts | Compare `physical_keycode`, not `keycode` as F1 does now |
| A story talk, a trade or the pause menu also pauses the game | Only end the pause if the console started it |
| `StoryDirector.tell()` waits while the game is paused | Close the console **before** `arrive`, `goto` and `point` |
| Leaving a scene saves the story, so the old scene could write into the sandbox | Order: end the talk, save, switch paths, call `load_save()` on both, set the state, then load the scene |
| Only Floor 1 starts a new run | `goto` and `point` call `RunPowers.start_new_run()` themselves, on the old save, before switching |
| `speed` fights hit-stop and slow motion | Go through `TimeScaleCoordinator`, never set `Engine.time_scale` |
| `god` through `hurtbox.invulnerable` ends with the next dash | Set `hurtbox.ignores_hits`, as the Enemy Arena does, and set it again after a form or scene change |
| Points in the base after a change of facts | Always load the scene again. Do not try to repair the open one |

**Keep it out of the release**

- Add `res://scripts/dev/` to `TEST_PREFIXES` in `addons/debug_test_arenas/test_arena_exporter.gd`. It already drops the test arenas from release and web demo.
- No game script may name a class from `scripts/dev`, or the release cannot load it. Today `game_ui_controller.gd` creates the F2 and F3 panels by name, so that has to go in step 4.

**The test** (`tests/test_dev_console.gd`)

- Every command has help, and answers a wrong value with a sentence, not an error.
- Every point can be reached from `new`.
- At every `.ready` point, the mission's talk is the one the base would tell next.
- At every `.active` point, the mission's door can appear.
- Every fact ending in `_quest_active` has its three points. This catches a forgotten mission.
- `sandbox on`, then a change, then `sandbox off` leaves both real files the same, byte for byte.

## 8. Build order

| Step | What | You can then |
|:-:|:--|:--|
| **1** | Starter, window, engine, sandbox, points, and `goto` `form` `scrap` `seeds` `weapon` `facts` `fact` `beats` `why` `win` `god` `heal` `kill` | **Test every mission you have, safely** |
| **2** | The rest of the commands, hotkeys, scripts | Stop using F1 and the Playtest drawer |
| **3** | Points, Story, Powers and Audio pages, pinning, phone | Stop using F2, F3 and F4 |
| **4** | Remove the old tools, move the tests, close the release hole | One tool |

In steps 1 to 3 the old panels keep working. In step 1 the console opens with the key above Tab, and F1 still opens the old panel. F1 changes over in step 2.

**Step 4 in detail.** Eight tests use the old panels: `test_dev_tools`, `test_run_powers`, `test_story`, `test_pup_rescue`, `test_audio_monitor`, `test_mobile_controls`, `test_web_demo` and `test_performance_monitor`. Move each to console commands **before** deleting its panel. Then update the guides that name the keys: Story, Powers, Rat Rooms, Hub Garden and Intro.

**Stays as it is**

- The Enemy Arena, the Power Arena and the Audio Lab. `goto` opens them.
- `AudioMonitor`, `PowerTryout` and the performance overlay. Only what is in front of them changes.

**Step 1 is done when**

- `point blacksmith.active` from the main menu puts you on Floor 1 as the Tank, with the bulkhead possible.
- `point blacksmith.home` starts the thank-you talk in the base, and the Anvil can be used.
- After `sandbox off`, or after closing the game, your own progress is untouched.
- Typing never moves the hero.
- The new test and the story, garden and rescue tests pass.
