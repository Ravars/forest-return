# Dungeon Chambers Plan: Making the Game Feel Bigger Without Empty Space or Grind

> **Goal:** Expand *Forest Return*'s sense of scale, adventure, and story **without** stretching combat arenas into empty walking simulators or bloating runs from 5 to 10 repetitive combat rooms.
> **Status:** Phase 1 (Floor 1) is built, see [BigRoomsGuide.md](../guides/BigRoomsGuide.md). The other floors wait until it was played.
> **Fits alongside:** [RatsComeHome_Plan.md](RatsComeHome_Plan.md) and the existing `RoomRunManager` special-room architecture.

---

## 1. The Design Principle

- **Keep standard combat rooms tight (`16×16` to `24×20`) and floors at 5 rooms + 1 Boss.** Fast, punchy arenas are where combat feels best.
- **Add scale through *Dungeon Chambers*:** larger, handcrafted **multi-zone** rooms (`36×28` to `44×34`) divided into **3–4 connected pockets** with locked doors, light tactile puzzles, story beats, and Rat NPCs.
- **Why this solves the "big room" problem:**
  1. **Local Zone Aggro:** Enemies never roam across a huge empty room. Each pocket wakes up its own tight group of 2–3 enemies only when you enter that pocket (`DungeonZoneTrigger`).
  2. **Zero Dead Walking:** Every corridor between pockets has an active reason to exist — a locked gate, a switch/valve to hit, a rat to talk to, a lore relic, or a form-specific shortcut.
  3. **Player-Controlled Pacing:** A Dungeon Chamber appears as an **optional Exploration Door** (e.g., on Room 2 or Room 3) alongside a normal combat door. Players who want a quick run take the normal door; players who want story, puzzles, and double rewards enter the dungeon!

---

## 2. How a Dungeon Chamber Fits Into a Run

| Aspect | Rule |
|:--|:--|
| **Frequency** | Up to **1 Dungeon Chamber per floor** (offered on Room 2 or Room 3 as a distinct purple/amber **Chamber Door**). |
| **Run Length** | Counts as **1 room** toward the 5-room floor (never inflates the run to 10 rooms), taking ~60–90 seconds to clear. |
| **First Visit (Story)** | Plays a unique story encounter (Rat NPC dialogue or inspectable lore tied to the *Long Sweep* / *Mother Tree* mystery) and records a `StoryState` fact. |
| **Repeat Visits (Vault)** | Stays in the floor's pool as a replayable mini-dungeon vault with randomized bonus rewards (extra Power Pod, Scrap/Seed cache, or Charm) and optional shortcut alcoves. |
| **Co-op Friendly** | Works seamlessly in 2P co-op: zone triggers fire when *any* player enters, locked gates open for both, and optional side-alcoves can reward splitting up. |

---

## 3. Four Reusable Building Blocks (`scripts/rooms/dungeon/`)

Instead of writing custom one-off spaghetti for each dungeon, **4 tiny composable scripts** power every floor:

| Component | Base Node | What It Does |
|:--|:--|:--|
| **`DungeonZoneTrigger`** | `Area3D` | Activates a local pocket of 2–4 enemies (or a ceiling-drop mini-wave) when a player enters that sub-zone. Optional `lock_zone_doors` closes local gates until that pocket is cleared. |
| **`DungeonLockGate`** | `StaticBody3D` | A locked door/grate linked to `1..N` switches or cleared zones (`require_all = true/false`). Plays an unlock sound + brief camera glance/pulse toward the door so the player immediately sees what opened. |
| **`DungeonSwitch`** | `Area3D` / `Hurtbox3D` | Supports 4 combat-friendly puzzle verbs (no menus):<br>• **Hit Switch / Fuse** — smash with any attack (or Heavy-only for Tank)<br>• **Hold Plate** — stand in ring for 1s (or push/break a weight onto it)<br>• **Timed Relay** — hit to open a gate for 4s, then dash/vault through<br>• **Form Shortcut** — Sprout crawl-grate, Tank cracked wall, or Stalker gap to open a lock from behind |
| **`DungeonLoreSpot`** | `Area3D` | Walk-up inspectable prop (manifest, mural, broken terminal) or a Rat NPC (`RatNpc`) that triggers a short `StoryBeat` or floating story bark + drops a reward. |

---

## 4. Four Signature Dungeon Chambers (One Per Floor)

Each floor gets one memorable, handcrafted multi-zone chamber with its own puzzle verb and piece of the **Long Sweep** story:

### Floor 1 (The Trashbin) — *The Sorting Annex*
- **Layout (3 zones):** Entry Bay → Jammed Conveyor Wing (West) & Fuse Alcove (East) → Locked Foreman's Office (North).
- **Puzzle:** Two rusted power fuses keep the North bulkhead sealed. Each wing has a tight 3-enemy pocket guarding a breakable fuse. **Shortcut:** A tiny grate lets **The Sprout** crawl straight into the East alcove without fighting the West wing.
- **Story:** A Rat Scout (or inspectable Shipping Manifest) reveals the first anomaly: the Long Sweep's lock-logs show the Mother Tree's root door was sealed *from the inside*.
- **Reward:** Double-choice Power Pod + Scrap cache (`+35 Scrap`).

### Floor 2 (Hydroponics) — *The Flooded Cistern*
- **Layout (3 zones):** Pipe Overlook → West & East Valve Catwalks → Central Sluice Vault.
- **Puzzle:** Two acid channels block the central vault. Striking the West and East brass pressure valves lowers sluice bridges into place (each guarded by a small Hydroponics encounter). **Shortcut:** **Bamboo Stalker** can Vault Strike straight across a broken catwalk to a hidden seed cache.
- **Story:** Gardener's abandoned propagation log + a living sap-pipe showing how the rats tried to keep the lower beds alive after the sweep.
- **Reward:** `+12 Seeds` + Growth or Charm reward pod.

### Floor 3 (The Sovereign Conservatory) — *The Sun-Mirror Gallery*
- **Layout (3 zones):** Glass Vestibule → Twin Mirror Corridors → Inner Sanctum.
- **Puzzle:** Timed light-shutters sweep across the corridors. Hitting crystal relays freezes a shutter for 4 seconds so you can dash through to the Sanctum switch. **Shortcut:** **Briar Rose**'s double-dash slips through a narrow side shutter to grab a bonus relic.
- **Story:** A hidden alcove of Shaman's early carved masks — all facing downward toward the Mother Tree's roots.
- **Reward:** Guaranteed **Level 2+ Power Pod** + `+30 Scrap`.

### Floor 4 (The False Desert) — *The Sun-Dial Bunker*
- **Layout (3 zones):** Shaded Bunker Entry → Open Courtyard with 3 Perimeter Seals → Inner Vault.
- **Puzzle:** Three perimeter sun-seals must be struck to unbolt the Vault while **Noon heat cycles** sweep the courtyard — pushing you to dash out, strike a seal, and duck back behind indestructible shade pillars.
- **Story:** Sentinel's etched watch-log from the night the Root Door closed, setting up the final revelation in Mission 8.
- **Reward:** Full Heal + Guaranteed **Combined / Level 3 Power** offer right before *The Oasis Engine*.

---

## 5. Boss-Unlocked Floor Shortcuts (Skip Earlier Floors)

Once players have mastered an earlier floor, forcing them to replay Floor 1 every single time makes a larger game feel tedious instead of expansive. Boss-unlocked shortcuts solve this cleanly:

| Shortcut | Unlocked By | Lets You Start On | Catch-Up Draft on Entry |
|:--|:--|:--|:--|
| **Floor 2 Shortcut** | Beating **Floor 2 Boss** (*Conduit-Centipede*) | **Floor 2** (skip Floor 1) | 3 Power choices (at least 1 Level 2+) |
| **Floor 3 Shortcut** | Beating **Floor 3 Boss** (*Sovereign Glasshouse*) | **Floor 3** (skip Floors 1–2) | 6 Power choices (at least 2 Level 2+) |
| **Floor 4 Shortcut** | Beating **Floor 4 Boss** (*The Oasis Engine*) | **Floor 4** (skip Floors 1–3) | 9 Power choices (at least 3 Level 2+) |

### How It Works In-Game
- **Diegetic Hub Access:** Sits beside the main subterranean tunnel (or integrated with the **Tinker's Service Lift** from [RatsComeHome_Plan.md](RatsComeHome_Plan.md)). Before a shortcut is unlocked, its floor plate is dark and shows the boss required; once unlocked, players can choose **Floor 1** (full run, maximum scrap/powers) or jump straight to any unlocked shortcut floor.
- **Balanced Catch-Up:** Skipping floors skips their rooms and rewards, so the shortcut spawns a quick **Catch-Up Draft** (3 power offers per skipped floor, with Level 2+ weighting) right at the start of the run so the hero is immediately combat-ready without feeling overpowered compared to a full run.
- **Full-Run Incentive Stays Alive:** Starting on Floor 1 still yields more total Scrap, Seeds, Hideout charms, and Dungeon Chamber lore/relics — so shortcuts are a convenience for practicing later floors, hunting Floor 2–4 missions, or boss runs, not a strict replacement.
- **Clean Run-Start Hook:** Starting a run via a Hub shortcut explicitly triggers `RunPowers.start_new_run()` and `StoryState.begin_run()` (not just Floor 1's `resets_run_state`), so previous powers clear properly, run counters increment, and Hub trees still age and grow.

---

## 6. Additional Ways to Grow World Depth (Without Adding Rooms)

1. **Form-Specific Secret Alcoves in Existing Combat Rooms:** Add small `4m × 4m` side pockets to select normal rooms (a Sprout vent, a Tank cracked wall, a Stalker gap) holding a small Scrap/Seed chest or lore line. Rewards replaying floors with different forms without increasing room size.
2. **Meaningful Door Forks:** At Room 2/3, letting players choose between a **Fast Combat Room**, a **Dungeon Chamber** (story + puzzle + bigger reward), or a **Rat Hideout** (rest/shop) makes every run feel like navigating a real underground tower instead of a straight hallway.
3. **Seamless Multi-Floor Runs (Later):** Pair with Tinker's Lift and Sentinel's Vows from [RatsComeHome_Plan.md](RatsComeHome_Plan.md) so players can chain F1 → F2 → F3 → F4 in one continuous ascent.

---

## 7. Build Order (Phased & Testable)

| Phase | Scope | Deliverable |
|:-:|:--|:--|
| **Phase 1** | Core Dungeon Kit + **Floor 1: The Sorting Annex** | `DungeonZoneTrigger`, `DungeonLockGate`, `DungeonSwitch`, `DungeonLoreSpot`, `DUNGEON_CHAMBER` door in `RoomRunManager`, `goto dungeon.f1` in DevConsole, and automated test (`test_dungeon_chambers.gd`). |
| **Phase 2** | **Boss-Unlocked Floor Shortcuts** + Catch-Up Draft | Hub shortcut selector / Service Lift gated by `boss_beaten` (Centipede → F2, Glasshouse → F3, Oasis → F4), catch-up power draft on entry, and proper `begin_run()` / `start_new_run()` handling. |
| **Phase 3** | **Floor 2: The Flooded Cistern** | Valve-bridge puzzle, Stalker shortcut, seed vault reward, story log. |
| **Phase 4** | **Floor 3: Sun-Mirror Gallery** & **Floor 4: Sun-Dial Bunker** | Timed shutters + Noon seal courtyard, tied to Shaman & Sentinel lore. |
| **Phase 5** | **Form Secret Alcoves** & Co-op Dual-Plate Bonuses | Replayable micro-secrets across existing floor rooms. |
