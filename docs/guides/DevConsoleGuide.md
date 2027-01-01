# Dev Console Guide

The unified **Dev Console** replaces the old F1–F4 test panels with one debug-only tool available in **every scene** (including the main menu, hub, floors, bosses, arenas, and audio lab). It is stripped automatically from Release and Web Demo exports.

---

## Opening & Navigating

| Action | How |
|:--|:--|
| **Open / Close** | Press **F1** or the key above **Tab** (`` ` `` / `~`, physical `KEY_QUOTELEFT`) |
| **Mobile / Touch** | Tap the **DEV** button (opens directly on the **Points** tab) |
| **Repeat last command** | Press **F5** (without opening the console) |
| **Performance overlay** | Press **F9** (or run `perf off\|full\|mini`) |
| **Autocomplete** | Start typing any command or value → **Up/Down** to choose, **Tab** to accept |
| **History** | **Up/Down** in the empty input line (persisted across sessions in `user://dev/history.txt`) |
| **Command chaining** | Separate commands with `;` — e.g. `goto f2; build 5; god on` |
| **Co-op targeting** | Prefix or append `@1`, `@2`, or `@all` — e.g. `heal @2`, `power thornskin 3 @all` |
| **Pinning a tab** | Click **Pin** on **Points**, **Story**, **Powers**, or **Audio** to dock it on the left and unpause the game while you play |

---

## Visual Tabs

| Tab | What It Does |
|:--|:--|
| **Console** | Command line with live suggestions, typo hints, scrollable output, and chaining |
| **Points** | One-click Story Points (`new` → `everything`), `Next Point`, `Sandbox On/Off`, `Undo`, `Missions`, `Where`, and `Go to:` buttons for Hub, F1–F4, B1–B4, Menu, Intro, Rescue, and Test Arenas |
| **Story** | Live `StoryState` facts, Seed Film buttons (`Tank`, `Stalker`, `Rose`), `Trigger Hub`, `Reset Story`, and every `StoryBeat` with **Stage / Play / Forget** |
| **Powers** | Player 1/2 toggle (in co-op), **Random build**, **All at max**, **Remove all**, **Reset counts**, **Example builds** (*Swamp Briar*, *Hungry Thorns*, *Rooting Spores*), live toggles (*Keep powers*, *Enemies don't attack*, *God mode*, *Show hitboxes*, *Free camera*, *Freeze game*), **Render** dropdown, icon **Drop reward** buttons, Rat & Hub shortcuts, form buttons, and grouped power rows with live `×N` trigger counts and **Try** |
| **Enemies** | Pinnable **Enemy Spawner & Live Balance** tab: searchable list of every enemy with `+1` / `+3` spawn buttons, live sliders for `EnemyStats` (Max HP, Move Speed, Detect/Leash/Pack Aggro Range, Poise, Knockback Resistance, Attack Delay) that update live spawned enemies immediately, plus **Save `.tres`** and **Revert** |
| **Audio** | Live `AudioMonitor` coverage, **Group** dropdown, **All / Played / Unplayed** toggles, **Filter clip...** search bar, live play feed, grouped section headers, **Copy report**, **Stop**, **Reset counts**, and per-clip **▶** preview (does not increment play counts) |

---

## Sandbox & Story Points

Your real save (`story.cfg` and `garden.cfg`) is protected automatically:

- Running any `point <name>` automatically switches to the **sandbox** (`user://dev/story.cfg` & `user://dev/garden.cfg`) and shows a **SANDBOX** badge.
- `sandbox on` copies your real save into the sandbox so you can experiment safely.
- `sandbox off` (or quitting the game) restores your real save byte-for-byte.
- `save <name>` / `load <name>` saves and restores named sandbox snapshots; `undo` reverts the last story/base mutation.
- Commands that mutate saved progress (`fact`, `weapon`, `area`, `beat`, `reset story`, etc.) refuse to touch your real save unless you enable `sandbox on` or add `!` (e.g. `fact runs 3 !`).

### Standard Mission Point Naming
Every rescue mission has three points:
- `<mission>.ready` — prerequisites met; loads the Hub so the intro talk triggers immediately.
- `<mission>.active` — mission accepted, recommended form selected; loads the target floor so the quest door can spawn.
- `<mission>.home` — rat rescued; loads the Hub so the thank-you talk and new Hub station are active.

Built-in points: `new`, `intro.done`, `rescue.done`, `pup.ready`, `pup.active`, `pup.home`, `boss1.beaten`, `blacksmith.ready`, `blacksmith.active`, `blacksmith.home`, `boss2.beaten`, `gardener.ready`, `gardener.active`, `gardener.home`, `boss3.beaten`, `everything`. Use `point next` to step through them in order.

---

## Command Reference

### Story, Points & Hub
| Command | Example | Description |
|:--|:--|:--|
| `point [name\|next]` | `point blacksmith.active` | Jump to a story point (auto-enables sandbox) or list all points |
| `sandbox [on\|off]` | `sandbox off` | Enter or leave the isolated sandbox save |
| `save <name>` / `load <name>` | `save before_boss` | Save or restore a sandbox snapshot |
| `undo` | `undo` | Revert the last story/garden change |
| `where` | `where` | Show current scene, point, form, room, and active mission facts |
| `missions` | `missions` | Show every rat mission's status (`waiting` / `ready` / `active` / `home`) |
| `facts [filter]` | `facts rat_` | List recorded `StoryState` facts |
| `fact <key> [value]` | `fact boss_beaten/harvester 1` | Set a story fact (defaults to `1`) |
| `beats [ready\|told\|waiting]` | `beats ready` | List story beats by status |
| `why <beat>` | `why hub_gardener_missing` | Explain what conditions a beat is still waiting for |
| `beat <play\|stage\|forget> <id>` | `beat play hub_pup_missing` | Play, stage requirements for, or forget a beat |
| `arrive` | `arrive` | Trigger Hub arrival beat check |
| `film <tank\|stalker\|rose>` | `film rose` | Play a form's seed film without unlocking it |
| `area <name\|next\|all>` | `area next` | Clear Hub garden trash areas |
| `plant`, `grow [runs]`, `bury` | `grow 2` | Plant all Hub beds, advance tree growth, or reset Hub garden |
| `weapon <form> <0-3>` | `weapon tank 2` | Set permanent Blacksmith Anvil weapon upgrade level |
| `ring <ring\|all> <1\|2\|off>` | `ring step 1` | Grow a ring of the Mother Tree on its first or second side, or remove it |
| `root <root id\|born\|all> [open\|lock]` | `root gate` | Open a weapon root and put it in your hands (changes your form if needed), go back to the first weapon, or take the feat away |
| `rare <tree\|all> <seed\|plant\|grown\|off>` | `rare honey_fig seed` | Find, plant or remove a rare tree |
| `pressure <unlock\|lock\|valve\|all> [level]` | `pressure boiler 1` | Unlock the Pressure Gauge or open a valve (`fast`, `hard`, `lean`, `crowd`, `shift`, `boiler`) |
| `reset story` | `reset story` | Wipe story & garden state (requires sandbox or `!`) |

### Places & Rooms
| Command | Example | Description |
|:--|:--|:--|
| `goto <place>` | `goto f2` | Load a scene (`menu`, `hub`, `f1`–`f4`, `b1`–`b4`, `intro`, `rescue`, `lobby`, `quest.pup`, `quest.blacksmith`, `quest.gardener`, `arena.enemy`, `arena.power`, `lab.audio`) |
| `restart` | `restart` | Reload the current scene |
| `win`, `next`, `reroll` | `win` | Force-win current room, advance room, or reroll current room |
| `room <1-5>` | `room 5` | Jump directly to a room index in the current floor run |
| `door <hideout\|garden\|annex>` | `door annex` | Load a Rat Hideout, the Overgrown Greenhouse or the floor's big room |
| `danger <swarm\|plated\|overclocked\|unstable\|off>` | `danger unstable` | Start the current room again with a danger rule |
| `cage` | `cage` | Clear the room and raise a sealed cage |
| `collector [1-4]` | `collector 3` | Win the waves of this room and bring the Collector, at its next meeting or the one named |
| `rust <amount\|clean\|off\|blackout\|leaks\|alarm>` | `rust blackout` | Add rust, clean it, remove all, or switch one Fault on or off |

### Player & Combat
| Command | Example | Description |
|:--|:--|:--|
| `god [on\|off]` | `god on` | Toggle persistent invulnerability (`hurtbox.ignores_hits`, survives form/scene swaps) |
| `heal`, `die` | `heal @2` | Restore full health or defeat the player |
| `hurt <amount\|%>` | `hurt 50%` | Deal non-lethal damage (leaves at least 1 HP) |
| `form <sprout\|tank\|artist\|stalker\|rose>` | `form stalker` | Swap hero form immediately. `artist` is the Tank with the 3D artist's test model, until `form tank` or the game closes |
| `kill [all\|boss]` | `kill boss` | Defeat active enemies or the current boss |
| `spawn <enemy> [count]` | `spawn compactor 2` | Spawn enemies near the player |
| `calm [on\|off]` | `calm on` | Toggle enemies holding their attacks |
| `speed <scale>` | `speed 0.5` | Set game speed cleanly via `TimeScaleCoordinator` (`speed 1` restores normal) |

### Run Items & Powers
| Command | Example | Description |
|:--|:--|:--|
| `scrap <n>`, `seeds <n>` | `scrap 200` | Add scrap or seeds (both run & hub when applicable) |
| `power <name\|all\|none> [0-3\|max]` | `power all max` | Set one or all powers, or clear with `none` |
| `try <power>` | `try wall_bloom` | Close console and demonstrate a power via `PowerTryout` |
| `build [count]` | `build 5` | Roll a random build of run powers |
| `reward <type>` | `reward heartwood` | Drop a reward pod (`thorn`, `sludge`, `sap`, `spore`, `root`, `heartwood`, `growth`, `graft`) |
| `charm <name\|none> [count]` | `charm whetstone 2` | Add run charms or clear with `none` |
| `keep [on\|off]` | `keep on` | Keep run powers across deaths |

### Audio, Hotkeys & Scripts
| Command | Example | Description |
|:--|:--|:--|
| `audio [play <clip>\|stop\|missing [group]\|report [group]\|reset]` | `audio missing enemies_f1` | Inspect, preview, report, or reset `AudioMonitor` coverage |
| `hitboxes [on\|off]` | `hitboxes on` | Show live 3D `Hitbox3D` (orange=player, red=enemy) and `Hurtbox3D` (green=vulnerable, cyan=invulnerable) overlays |
| `freecam [on\|off\|reset]` | `freecam on` | Toggle free-look 3D camera (works while paused: drag to look, WASD/QE to fly, Shift fast, Alt slow, Wheel speed, R reset) |
| `pause [on\|off]` | `pause on` | Freeze/unfreeze the game without opening the Pause Menu (stays paused when closing the console) |
| `step [frames]` | `step 1` | Advance the frozen game by N physics frames while staying paused |
| `render [normal\|lighting\|unshaded\|wireframe\|overdraw\|normals]` | `render lighting` | Switch live 3D viewport debug draw mode (`lighting` = clay view without materials) |
| `perf <off\|full\|mini>` | `perf mini` | Set the performance overlay mode |
| `bind [f5-f12] [command...]` / `unbind <key>` | `bind f6 point blacksmith.active` | Bind or clear function keys (saved in `user://dev/binds.cfg`) |
| `run <script_name>` | `run smith_test` | Run commands line-by-line from `user://dev/scripts/<name>.txt` (`#` comments supported) |
| `help [command]`, `clear` | `help point` | Show command help or clear console output |

---

## Architecture & Export Safety
- **Autoload:** `scripts/core/dev_boot.gd` (`DevBoot`) — loads `scripts/dev/dev_console.gd` only in debug builds (`OS.is_debug_build()`).
- **Export stripping:** `res://scripts/dev/` is excluded from Release and Web Demo exports in `addons/debug_test_arenas/test_arena_exporter.gd`.
- **Tests:** `forest-return/tests/test_dev_console.gd`.
