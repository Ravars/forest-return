# Floor 1 Story Mission Plan — *"The Smallest Chute"* (Rat Pup Rescue)

> **Role in the Game:** The first story-driven rescue mission on **Floor 1: The Trashbin**, introducing the larger **"Save the Rats"** arc and permanently unlocking **P0 (The Sprout)** as a selectable form at the Mother Tree.
> **Related Guides:** [StoryGuide.md](StoryGuide.md) · [IntroGuide.md](IntroGuide.md) · [RatAlliesGuide.md](RatAlliesGuide.md) · [RatRoomsGuide.md](RatRoomsGuide.md) · [HubGardenGuide.md](HubGardenGuide.md)

---

## 1. Mission Parameters

| Field | Decision |
| :--- | :--- |
| **Target Rat** | **The Rat Pup** (`resources/allies/rats/rat_pup.tres`) |
| **Trigger Conditions** | `runs >= 3` **AND** `boss_met` (`harvester`) `>= 1` *(after the Intro Rescue is done)* |
| **Required Form** | **P0 — The Sprout** (`PlayerForms.SPROUT`) to enter the cramped rescue room |
| **Post-Mission Form State** | **P0 remains permanently playable** at the Mother Tree |
| **Future-Proofing** | Uses per-rat `StoryState` facts (`rat_pup_quest_active`, `rat_pup_rescued`) so future Rat rescues in the Hub and higher floors follow the exact same pattern |

---

## 2. Story Arc & Beats

### State Machine (`StoryState` Facts)
1. **Dormant:** `runs < 3` or `boss_met(harvester) == 0` — normal Floor 1 runs.
2. **Active (`rat_pup_quest_active`):** Triggered on arrival at the Hub once both conditions are met. The Pup is missing from the Rat Village, P0's root-hollow opens at the Mother Tree, and the **Narrow Vent Door** begins appearing on Floor 1.
3. **Completed (`rat_pup_rescued`):** Triggered upon freeing the Pup in Floor 1's cramped vent room. The Pup returns to the Rat Village permanently, a homecoming beat plays at the Hub, and P0 stays selectable.

### Draft Story Beats (`forest-return/resources/story/`)

Add `&"pup": {"name": "Rat Pup", "portrait": "pup"}` to `StoryCast.INFO` in `scripts/story/story_cast.gd`.

#### Beat 1 — `hub_pup_missing.tres` *(Quest Start)*
- **Moment:** `HUB` · **Priority:** `10`
- **Conditions:** `runs >= 3`, `boss_met` (`harvester`) `>= 1` · **Unless Told:** `hub_pup_rescued`
- **Side Effects:** Records `rat_pup_quest_active`, unlocks P0 selection at the Mother Tree.
```text
elder: Wait, root-walker. Have you seen the little one? The Pup slipped up a narrow scrap-chute chasing a glowing seed.
elder: We heard squeaking behind a crushed vent on the first floor—then the sweepers rolled in.
mother_tree: Your warrior shapes are too broad for that grate. Come back to my roots.
mother_tree: I can still grow you small, as you were at the start. Only the Sprout will fit.
```

#### Beat 2 — `f1_vent_too_big.tres` *(Optional Tease in P1 / P2 / P3)*
- **Moment:** Triggered once when interacting with the Narrow Vent Door on Floor 1 in a grown form (subsequent attempts show a brief world prompt: *"Too narrow — only The Sprout can fit."*).
```text
narrator: A crushed service grate rattles softly. Warm lantern light flickers on the far side, followed by a tiny squeak.
player: Too tight. I need my smallest shape to get through here.
```

#### Beat 3 — `f1_pup_freed.tres` *(Inside the Rescue Room)*
- **Moment:** Custom moment `QUEST_EVENT` (or direct `StoryDirector.tell()`) when the scrap barricade breaks after the ambush is cleared.
- **Side Effects:** Records `rat_pup_rescued`, opens the Drop-Chute shortcut straight back to the Hub.
```text
pup: You fit! You actually fit! I thought the metal-bugs were going to box me in forever!
pup: Don't go back out there—it's too big for us. I found a drop-pipe under the grate. Follow me down to the Tree!
```

#### Beat 4 — `hub_pup_rescued.tres` *(Homecoming & Foreshadowing)*
- **Moment:** `HUB` · **Priority:** `10`
- **Conditions:** `rat_pup_rescued >= 1`
- **Side Effects:** Grants homecoming gift (e.g., **+30 Scrap**, **+6 Seeds** for the Hub Garden).
```text
elder: Back in one piece! Look at you, little fool—never run up a chute alone again.
pup: I brought the seed back! And the small green one punched the bots right off the grate!
mother_tree: You did well. I will keep that small shape ready in my roots whenever you wish to wear it.
elder: Good thing, too. There are more of our kin still lost up there—and plenty of tight corners left in this tower.
```

---

## 3. Gameplay & Level Design Flow

### A. In the Base Level (`base_level.tscn`)
- **Sprout Selection:** When `rat_pup_quest_active` (or `rat_pup_rescued`) is true, a small **Sprout Root Pedestal** is active at the Mother Tree alongside the grown form pedestals. Players can switch to **P0** or back to **Stalker / Tank / Rose** freely before entering the tunnel.
- **Rat Pup Presence:**
  - When `rat_pup_quest_active` and not yet `rat_pup_rescued`: the Pup NPC is hidden from the Rat Village.
  - When `rat_pup_rescued`: the Pup is visible in the village (cheering / tending a tiny glowing sprout).
  - *(Note for later "Save All Rats" rework: if the Pup starts missing from the beginning of the game instead of disappearing on run 3, this same visibility check—show only when `rat_pup_rescued >= 1`—works with zero extra states.)*

### B. On Floor 1 (`RoomRunManager`)
- **Playing as a Grown Form (P1 / P2 / P3):**
  - Floor 1 runs play normally—the player is never forced into P0 before they want to do the mission.
  - While `rat_pup_quest_active` and not `rat_pup_rescued`, after clearing Room 1 or Room 2, an extra **Narrow Vent Door** spawns alongside the normal exit doors (low rusted grate + amber lantern glow + subtle squeak audio cue).
  - Approaching it in a grown form blocks entry and shows the *"Too narrow — need The Sprout"* hint.
- **Playing as P0 (The Sprout):**
  - **P0-Friendly Room 1:** Because P0 only has 3 light punches and a tumble (no weapon skills or heavy attacks), Room 1 uses a lighter Floor 1 wave (e.g., Compactors + Scrap-Isopods, with modest damage scaling similar to `scripts/intro/rescue_run.gd`) so reaching the vent feels brisk and fair.
  - **Guaranteed Vent Door:** Clearing Room 1 as P0 **always** opens the **Narrow Vent Door** immediately (no RNG frustration, and no need to survive 5 rooms + The Harvester as P0).
  - **The Rescue Room (`scenes/rooms/floor1_pup_rescue.tscn`):**
    - Compact, low-ceilinged Floor 1 Trashbin alcove built from existing Floor 1 assets.
    - The Rat Pup cowers behind a **scrap barricade / crate cage** at the back of the pocket.
    - **Encounter:** 1–2 short waves of small Floor 1 enemies (e.g., **Compactors** + a **Scrap-Magpie** guarding the barricade).
    - **Freeing the Pup:** Once the bots are cleared, punch the barricade **3 times** (echoing the Intro Rescue pod mechanic). The barricade shatters, `f1_pup_freed.tres` plays, and a **Drop-Chute** opens so P0 can return directly to the Mother Tree with any collected scrap and seeds.
  - **If P0 Falls:** Normal return to the Mother Tree; `rat_pup_quest_active` stays active so the player can retry immediately or switch forms.
- **Post-Rescue P0 Runs:**
  - After `rat_pup_rescued`, P0 stays permanently selectable at the Mother Tree for challenge runs on any floor (without the special quest-only Room 1 nerf or vent door).

---

## 4. Technical Implementation Blueprint

| Step | Files | Scope |
| :--- | :--- | :--- |
| **1. Story Cast & Beats** | `scripts/story/story_cast.gd`, `resources/story/hub_pup_missing.tres`, `f1_vent_too_big.tres`, `f1_pup_freed.tres`, `hub_pup_rescued.tres` | Register `&"pup"` speaker, author the 4 beats, and add a `QUEST_EVENT` moment (or direct trigger) if needed. |
| **2. Unlockable P0 Form** | `scripts/player/player_forms.gd`, `scripts/rooms/form_pedestal.gd` | Allow `PlayerForms.SPROUT` to be selected once `StoryState.count(&"rat_pup_quest_active") > 0` (or `rat_pup_rescued > 0`), and place/activate a Sprout pedestal at the Mother Tree. |
| **3. Hub Pup Visibility & Gift** | `scripts/hub/hub_life.gd`, `scenes/rooms/base_level.tscn` | Toggle the Rat Pup NPC based on `rat_pup_quest_active` / `rat_pup_rescued`; award the homecoming Scrap & Seeds once when `hub_pup_rescued` fires. |
| **4. Floor 1 Narrow Vent Door** | `scripts/rooms/room_run_manager.gd`, `scripts/rooms/room_exit_door.gd` | Spawn the Narrow Vent Door on Floor 1 when `rat_pup_quest_active` and not `rat_pup_rescued` (guaranteed after Room 1 as P0); check `player.stats.form_id == PlayerForms.SPROUT` on interact. |
| **5. Rescue Room Scene** | `scenes/rooms/floor1_pup_rescue.tscn` + small controller script | Build the cramped Trashbin alcove, 1–2 small enemy waves, 3-hit scrap barricade + `rat_npc.tscn` (`rat_pup.tres`), and Drop-Chute exit to `base_level.tscn`. |
| **6. Verification** | `tests/test_story.gd` + new `tests/test_pup_rescue.gd` | Validate all beat speaker/condition IDs, trigger gating (`runs >= 3` + `boss_met harvester >= 1`), P0-only door check, and permanent P0 unlock. |

---

## 5. Scaling to *"Save All the Rats"* Later

When you reduce the starting Rat count in `base_level.tscn` and add more rescue missions:
- Keep every rat tied to two `StoryState` facts: `rat_<id>_active` and `rat_<id>_rescued`.
- Each Hub Rat NPC can expose an `@export var rescue_fact: StringName` so `hub_life.gd` automatically hides/shows every rat without per-rat boilerplate.
- Future rescues can require different triggers or mechanics (e.g., **Blacksmith** trapped behind a heavy Tank-breakable door on Floor 1/2, **Herbalist** in a Floor 2 Hydroponics chamber, **Shaman** in Floor 3 Conservatory)—using the exact same door-gating + rescue-room framework established here.
