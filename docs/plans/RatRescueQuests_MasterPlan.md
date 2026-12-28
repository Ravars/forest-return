# Forest Return — Rat Rescue Quests & Unlockable Run Rooms Plan

> **Goal:** Expand the **"Save the Rats"** story arc across all four floors and all four playable characters (**P0 Sprout**, **P1 Tank**, **P2 Briar Rose**, **P3 Bamboo Stalker**). Every rescue mission uses a character's signature ability to reach a trapped Rat, brings that Rat home to the Base Level, and **permanently unlocks a new Special Run Room** (like the `RATS` Hideout) to deepen every future run.
>
> **Completed Baseline:** [Floor1_RatPupRescue_StoryPlan.md](Floor1_RatPupRescue_StoryPlan.md) (*Q1: "The Smallest Chute"* — Rat Pup Rescue using P0 Sprout).

---

## 1. Full Arc Overview

| # | Quest Name | Floor | Rat Rescued | Required Form & Signature Move | New Run Room Unlocked |
| :-: | :--- | :-: | :--- | :--- | :--- |
| **Q1** *(Done)* | *"The Smallest Chute"* | Floor 1 | **Rat Pup** (`rat_pup`) | **P0 — The Sprout** *(tiny body squeezes through Narrow Vent)* | Permanently unlocks **P0 (The Sprout)** at the Mother Tree |
| **Q2** *(Done)* | *"The Sealed Foundry"* | Floor 1 | **Blacksmith** (`rat_blacksmith`) | **P1 — The Tank** *(Charged Maul smashes reinforced Blast Bulkhead)* | **Field Forge (`FORGE`)** — upgrade powers, forge combat charms, or reforge powers |
| **Q3** *(Done)* | *"The Broken Sluice"* | Floor 2 | **Gardener** (`rat_gardener`) | **P3 — Bamboo Stalker** *(Spear Vault leaps across broken acid-pipe chasm)* | **Overgrown Greenhouse (`GARDEN`)** — harvest Seeds, cross-pollinate Symbiosis powers, +Max HP |
| **Q4** | *"Between the Beams"* | Floor 3 | **Shaman** (`rat_shaman`) | **P2 — Briar Rose** *(Double Dash slips through fast-closing Prism Gate)* | **Mask Shrine (`SHRINE`)** — risk/reward Carved Masks (big boon + clear trade-off) |
| **Q5** | *"The Coolant Crawl"* | Floor 2 | **Tinker** (`rat_tinker`) | **P0 — The Sprout** *(crawls through low coolant duct into locked vault)* | **Salvage Workshop (`TINKER`)** — dismantle charms, buy Gadget Charms, or boost next room tier |
| **Q6** | *"The Last Watch"* | Floor 4 | **Sentinel** (`rat_sentinel`) | **Any Grown Form** *(endurance rescue alongside the Sentinel in the False Desert)* | **Sentinel's Trial (`TRIAL`)** — optional elite wave challenge for a Double Reward / Level 3 Pod |

---

## 2. Quest-by-Quest Plans

---

### Quest 2 — *"The Sealed Foundry"* (Blacksmith Rescue · Tank)

| Field | Details |
| :--- | :--- |
| **Target Rat** | **The Blacksmith** (`resources/allies/rats/rat_blacksmith.tres`) · Speaker `&"blacksmith"` |
| **Floor** | Floor 1: The Trashbin |
| **Trigger Conditions** | `boss_beaten` (`harvester`) `>= 1` **AND** `rat_pup_rescued >= 1` *(so the player already unlocked P1 Tank)* |
| **Required Form** | **P1 — The Tank** (`PlayerForms.TANK`) |
| **StoryState Facts** | `rat_blacksmith_quest_active`, `rat_blacksmith_rescued` |

#### Story Beats
1. **`hub_blacksmith_missing.tres`** (`HUB`, Priority `10`):
   ```text
   elder: The hammering stopped two runs ago. The Blacksmith went up to Floor 1 looking for Harvester steel—and the foundry doors slammed shut behind him.
   mother_tree: My heavy root-form can crack armor and glass. Take the Tank, and break the iron plate open.
   ```
2. **`f1_bulkhead_too_thick.tres`** (`QUEST_EVENT`, one-shot when non-Tank hits/interacts with the Blast Bulkhead):
   ```text
   narrator: Thick furnace-plate seals the doorway. A rhythmic clanging echoes from the far side.
   player: Too solid. Only the Tank's charged maul can shatter this bulkhead.
   ```
3. **`f1_blacksmith_freed.tres`** (`QUEST_EVENT`, inside the rescue room after clearing bots and smashing the iron clamp):
   ```text
   blacksmith: Ha! Now THAT is a proper hammer! Those scrap-bugs had my anvil pinned for hours.
   blacksmith: Go on ahead—I'll set up a travel forge in the side corridors from now on. Look for the ember sign!
   ```
4. **`hub_blacksmith_rescued.tres`** (`HUB`, Priority `10`, grants `+40 Scrap`):
   ```text
   blacksmith: Good to feel solid ground under the anvil again.
   blacksmith: Whenever you spot my ember-marked door upstairs, step in. I'll temper whatever the robots throw at you.
   ```

#### Gameplay & Rescue Room (`scenes/rooms/floor1_blacksmith_rescue.tscn`)
- **Door Mechanic:** A heavy riveted **Blast Bulkhead** door spawns on Floor 1 (guaranteed in Room 1 or 2 when playing as Tank). Non-Tank forms bounce off with the hint *"Too thick — requires The Tank's Charged Maul."* As **Tank**, landing a **Charged Heavy Attack** shatters the plate and opens the entrance.
- **Encounter:** A compact Floor 1 foundry alcove with armored enemies (`Scrap-Isopod`, `Junk-Hermit`, and 1 `Thumper-Pylon`). After clearing the wave, smash the **Iron Clamp** (1 charged heavy or 3 hits) pinning the Blacksmith's workbench.
- **Exit:** Opens a normal Floor 1 exit door (or Drop-Chute choice) so the Tank can keep going on their run or head home!

#### Unlocked Run Room — **The Field Forge (`FORGE` door · Floors 1–4)**
- **Door Look:** Warm ember-orange frame signed **FORGE** with anvil sparks.
- **Services (pick 1 per visit):**
  1. **Temper (55 Scrap):** Raise a chosen power by `+1` level.
  2. **Harden (50 Scrap):** Forge a random Combat Charm (`Whetstone` or `Tar Bark`).
  3. **Reforge (Free, 1/visit):** Reroll one of your Level 1 powers into a **Level 2** power of another plant.

---

### Quest 3 — *"The Broken Sluice"* (Gardener Rescue · Bamboo Stalker)

| Field | Details |
| :--- | :--- |
| **Target Rat** | **The Gardener** (`resources/allies/rats/rat_gardener.tres`) · Speaker `&"gardener"` |
| **Floor** | Floor 2: Hydroponics & Extraction Labs |
| **Trigger Conditions** | `rooms_cleared` (`FL-02`) `>= 3` |
| **Required Form** | **P3 — The Bamboo Stalker** (`PlayerForms.STALKER`) |
| **StoryState Facts** | `rat_gardener_quest_active`, `rat_gardener_rescued` |

#### Story Beats
1. **`hub_gardener_missing.tres`** (`HUB`, Priority `10`):
   ```text
   elder: Our Gardener climbed into the Hydroponics pipes looking for living cuttings. The catwalk collapsed into the acid sluice.
   mother_tree: No bridge remains, and the footing is wet. The Bamboo Stalker can vault where others fall.
   ```
2. **`f2_chasm_too_wide.tres`** (`QUEST_EVENT`, one-shot for non-Stalker at the Broken Sluice door):
   ```text
   narrator: A snapped metal walkway hangs over a hissing green trench. A lantern waves from the high ledge beyond.
   player: Too wide to step across. Only the Bamboo Stalker can vault that gap.
   ```
3. **`f2_gardener_freed.tres`** (`QUEST_EVENT`, inside the rescue room):
   ```text
   gardener: Easy, easy—don't crush the cuttings! Look what was still growing inside their vats!
   gardener: I know where the clean pipes run now. Watch for the green doors—I'll keep a patch alive for you in every wing.
   ```
4. **`hub_gardener_rescued.tres`** (`HUB`, Priority `10`, grants `+10 Seeds`):
   ```text
   gardener: Fresh seeds for the Mother Tree, and more waiting upstairs!
   mother_tree: My roots taste rain again. Thank you both.
   ```

#### Gameplay & Rescue Room (`scenes/rooms/floor2_gardener_rescue.tscn`)
- **Door Mechanic:** A **Broken Sluice Gate** spawns on Floor 2 with a visible gap/pipe rail before the doorway. Non-Stalker forms get *"Too wide to cross — requires The Bamboo Stalker's Vault."* As **Stalker**, pressing **Spear Vault** (or interacting at the edge) vaults across the gap into the room.
- **Encounter:** A mist-filled hydroponics chamber with `Sap-Siphon`, `Vial-Hauler`, and `Valve-Monk`. Clear the wave and shatter **3 Overgrown Glass Clamps** around the Gardener's planter.

#### Unlocked Run Room — **The Overgrown Greenhouse (`GARDEN` door · Floors 2–4)**
- **Door Look:** Lush emerald vine-wrapped frame signed **GARDEN**.
- **Services (pick 1 per visit):**
  1. **Seed Harvest (Free):** Break 3–4 glowing planter pods for **8–12 Seeds** + heal 30%.
  2. **Cross-Pollinate (10 Seeds):** Guaranteed **Symbiosis** power offer (if eligible) or a **Level 2** plant power matching your current build.
  3. **Deep Taproot (Free):** Gain `+15 Max HP` for the run and heal 20%.

---

### Quest 4 — *"Between the Beams"* (Shaman Rescue · Briar Rose)

| Field | Details |
| :--- | :--- |
| **Target Rat** | **The Shaman** (`resources/allies/rats/rat_shaman.tres`) · Speaker `&"shaman"` |
| **Floor** | Floor 3: The Sovereign Conservatory |
| **Trigger Conditions** | `boss_beaten` (`conduit_centipede`) `>= 1` **AND** `rooms_cleared` (`FL-03`) `>= 2` *(so the player has unlocked P2 Briar Rose)* |
| **Required Form** | **P2 — The Briar Rose** (`PlayerForms.ROSE`) |
| **StoryState Facts** | `rat_shaman_quest_active`, `rat_shaman_rescued` |

#### Story Beats
1. **`hub_shaman_missing.tres`** (`HUB`, Priority `10`):
   ```text
   elder: The Shaman went up to the Conservatory to listen to the old glass—and got sealed behind a light-shutter.
   mother_tree: The prism doors snap shut faster than bark can move. Only the Briar Rose's double-dash can slip between the beams.
   ```
2. **`f3_prism_too_fast.tres`** (`QUEST_EVENT`, one-shot for non-Rose at the Prism Gate):
   ```text
   narrator: A shutter of golden glass flashes open for half a heartbeat, then slams down.
   player: Too fast. Only the Briar Rose can dash through before it seals.
   ```
3. **`f3_shaman_freed.tres`** (`QUEST_EVENT`, inside the rescue room):
   ```text
   shaman: Sharp as a thorn, quick as a shadow. The Conservatory's light could not hold you.
   shaman: I have carved new masks from fallen wood. Seek the violet doors—every gift has a price, if you dare pay it.
   ```
4. **`hub_shaman_rescued.tres`** (`HUB`, Priority `10`, grants `+35 Scrap`, `+6 Seeds`):
   ```text
   shaman: The masks are home, and the shrines are lit.
   mother_tree: Tread carefully with the Shaman's bargains, child. Power taken in haste always asks for roots in return.
   ```

#### Gameplay & Rescue Room (`scenes/rooms/floor3_shaman_rescue.tscn`)
- **Door Mechanic:** A pulsing **Prism Shutter Gate** on Floor 3. Non-Rose forms get *"Closes too fast — requires The Briar Rose."* As **Briar Rose**, dashing through the doorway (or interacting as Rose) slips cleanly past the prism shutter.
- **Encounter:** A mirrored Conservatory sanctum with `Prism-Scarab`, `Lotus-Tender`, and `Bio-Vat Sentinel` (a great showcase for Briar Rose's **Petal Tempest** reflection and rapid dashes). Clear the room and break the **Prism Cage** (3 hits) around the Shaman.

#### Unlocked Run Room — **The Mask Shrine (`SHRINE` door · Floors 2–4)**
- **Door Look:** Deep violet & amber-lantern doorway signed **SHRINE**.
- **Service (Risk-Reward Roguelite Bargain — pick 1 of 3 Carved Masks, or Leave):**
  - **Mask of Thorns:** `+35%` attack damage, but take `+20%` more damage for the run.
  - **Mask of the Hoarder:** `+60%` Scrap & Seeds from all sources, but combat rooms spawn `+1` extra enemy.
  - **Mask of Swift Roots:** `-30%` Special & Dash cooldown, but `-20 Max HP`.
  - **Mask of Ash:** Survive one fatal hit at `1 HP` with a spore burst, but healing is `35%` less effective.

---

### Quest 5 — *"The Coolant Crawl"* (Tinker Rescue · P0 Sprout Return)

| Field | Details |
| :--- | :--- |
| **Target Rat** | **The Tinker** (`resources/allies/rats/rat_tinker.tres`) · Speaker `&"tinker"` |
| **Floor** | Floor 2: Hydroponics & Extraction Labs |
| **Trigger Conditions** | `rat_pup_rescued >= 1` **AND** `rooms_cleared` (`FL-02`) `>= 4` |
| **Required Form** | **P0 — The Sprout** (`PlayerForms.SPROUT`) *(second dedicated payoff for keeping P0 playable!)* |
| **StoryState Facts** | `rat_tinker_quest_active`, `rat_tinker_rescued` |

#### Story Beats
1. **`hub_tinker_missing.tres`** (`HUB`, Priority `10`):
   ```text
   pup: Hey! Small green one! The Tinker is stuck in a vault on Floor 2—they locked the big door to keep the snipers out, and now the latch is jammed!
   elder: Only a coolant pipe still leads inside. You know which shape fits.
   ```
2. **`f2_duct_too_small.tres`** (`QUEST_EVENT`, one-shot for non-Sprout at the Coolant Duct):
   ```text
   narrator: A narrow brass coolant pipe hums beside a jammed vault door. A wrench taps SOS from inside.
   player: Another tight squeeze. I'll need the Sprout to crawl through.
   ```
3. **`f2_tinker_freed.tres`** (`QUEST_EVENT`, inside the rescue room):
   ```text
   tinker: Whoa—didn't expect rescue to come out of the coolant pipe!
   tinker: Here, take the service chute back down. Next time you're up here, look for the blue wrench sign—I'll wire you something loud!
   ```
4. **`hub_tinker_rescued.tres`** (`HUB`, Priority `10`, grants `+45 Scrap`):
   ```text
   tinker: Workshop's up and running! Bring me scrap or spare charms—nothing goes to waste in this tower.
   ```

#### Gameplay & Rescue Room (`scenes/rooms/floor2_tinker_rescue.tscn`)
- **P0-Friendly Floor 2 Pacing:** Just like Q1 on Floor 1, if the player starts a run as **P0** while `rat_tinker_quest_active` is true, **a Floor 2 shortcut pipe** (or lighter Room 1 on Floor 2 via the hub shortcut once Floor 1 boss is beaten) guarantees the **Coolant Duct** appears right after Room 1 with P0-scaled damage (`0.65x`).
- **Encounter:** Tight Floor 2 relay bay with a P0-friendly wave (`Brood-Hopper` + `Aegis-Canister`). Punch the **Jammed Fuse Box** 3 times to release the vault lock, then ride the **Drop-Chute** back to the Hub.

#### Unlocked Run Room — **The Salvage Workshop (`TINKER` door · Floors 1–4)**
- **Door Look:** Industrial blue/brass doorway signed **TINKER**.
- **Services:**
  1. **Dismantle (Free):** Break down a Charm you don't want into `40 Scrap + 6 Seeds`.
  2. **Overclock (55 Scrap):** Choose 1 of 3 utility/gadget Charms (`Magnet Ring`, `Oiled Roots`, or new **Scrap Capacitor** — picking up scrap zaps nearby enemies).
  3. **Tune the Lift (45 Scrap):** Guarantee the next combat room's reward pod is **Level 2+**.

---

### Quest 6 — *"The Last Watch"* (Sentinel Rescue · Finale Trial)

| Field | Details |
| :--- | :--- |
| **Target Rat** | **The Sentinel** (`resources/allies/rats/rat_sentinel.tres`) · Speaker `&"sentinel"` |
| **Floor** | Floor 4: The False Desert |
| **Trigger Conditions** | `rat_blacksmith_rescued >= 1` **AND** `rat_gardener_rescued >= 1` **AND** `rat_shaman_rescued >= 1` **AND** `rooms_cleared` (`FL-04`) `>= 2` |
| **Required Form** | **Any Grown Form** *(player's favorite form — culmination of the rescue arc)* |
| **StoryState Facts** | `rat_sentinel_quest_active`, `rat_sentinel_rescued` |

#### Story Beats
1. **`hub_sentinel_missing.tres`** (`HUB`, Priority `10`):
   ```text
   elder: Almost everyone is home—all but the Sentinel. They stayed behind in the False Desert to cover the others' retreat.
   mother_tree: Take whichever shape you trust most. Bring the last watchman home.
   ```
2. **`f4_sentinel_freed.tres`** (`QUEST_EVENT`, inside the desert bunker):
   ```text
   sentinel: Thought I'd be holding this dune alone forever. You fight well, root-walker.
   sentinel: Whenever you want a real test—and real spoils—step through my red banner doors.
   ```
3. **`hub_sentinel_rescued.tres`** (`HUB`, Priority `10`, grants `+60 Scrap`, `+12 Seeds`):
   ```text
   elder: Every lantern in the village is lit again. Look at what you brought back to the roots.
   sentinel: The watch is set. Now let's finish climbing this tower.
   ```

#### Gameplay & Rescue Room (`scenes/rooms/floor4_sentinel_rescue.tscn`)
- **Encounter:** A sunlit False Desert bunker where the **Rat Sentinel** stands behind a barricade cheering/holding ground while you clear 2 intense Floor 4 waves (`Cholla-Burr`, `Tumble-Drone`, `Saguaro-Bruiser`, `Night-Cereus`).

#### Unlocked Run Room — **The Sentinel's Trial (`TRIAL` door · Floors 1–4)**
- **Door Look:** Crimson & gold bannered doorway signed **TRIAL**.
- **Gameplay:** Step into the ring to trigger a **high-intensity Elite Wave**.
  - **Win:** Drops a **Double Reward Pod** (2 power choices or 1 guaranteed **Level 3** power) + `60 Scrap`.
  - **Optional Bailout:** A side hatch opens if you're low HP before starting the ring, so you can inspect and walk away.

---

## 3. Shared Architecture Refactor (Before Implementing Q2–Q6)

To avoid duplicating the Q1 wiring five times—and to support reducing the starting Rats in `base_level.tscn` so you save them all—do one small generalization pass first:

### A. Data-Driven Hub Rat Visibility (`scripts/hub/hub_life.gd` + `rat_npc.tscn`)
Add two optional export properties to `RatNpc` (or a small lookup table in `hub_life.gd`):
- `quest_active_fact: StringName`
- `rescued_fact: StringName`
- `starts_in_hub: bool` *(set `false` when you switch to "start with few rats and save them all"; set `true` if the rat starts in the hub and vanishes when the quest triggers)*.

### B. Data-Driven Quest Door Config (`resources/story/quests/*.tres`)
Generalize Q1's `DoorDestination.NARROW_VENT` into a lightweight `QuestDoorConfig` resource:
- `quest_id: StringName`
- `floor_code: String` (`FL-01`, `FL-02`, `FL-03`, `FL-04`)
- `active_fact: StringName`, `rescued_fact: StringName`
- `required_form: StringName` *(empty = any form)*
- `door_label: String`, `door_accent_color: Color`
- `blocked_beat_id: StringName`, `blocked_prompt: String`
- `rescue_scene_path: String`
- `p0_friendly_scaling: bool`

### C. Special Run Room Pool (`FloorRoomPool` + `RoomRunManager`)
Generalize the `RATS` hideout door into an **Unlocked Special Room Pool**:
- `RATS` Hideout *(always unlocked)*
- `FORGE` *(unlocked by `rat_blacksmith_rescued`)*
- `GARDEN` *(unlocked by `rat_gardener_rescued`)*
- `SHRINE` *(unlocked by `rat_shaman_rescued`)*
- `TINKER` *(unlocked by `rat_tinker_rescued`)*
- `TRIAL` *(unlocked by `rat_sentinel_rescued`)*
- **Pacing Rule:** Cap at **1 Hideout + 1 Special Room per floor** (max 2 non-combat/bonus doors per floor) so runs stay snappy and every unlocked Rat feels rewarding without bloating floor length.

---

## 4. Recommended Implementation Order

1. **Architecture Prep:** Generalize `QuestDoorConfig`, `RatNpc` hub visibility (`starts_in_hub`), and the Special Room Pool in `RoomRunManager`.
2. **Quest 2 — Blacksmith + `FORGE` Room** *(immediately rewards beating Floor 1 Boss & gives Tank a signature moment)*.
3. **Quest 3 — Gardener + `GARDEN` Room** *(gives Floor 2 & Bamboo Stalker a signature moment + boosts Seed economy)*.
4. **Quest 4 — Shaman + `SHRINE` Room** *(gives Floor 3 & Briar Rose a signature moment + adds high-replayability risk/reward Masks)*.
5. **Quest 5 — Tinker + `TINKER` Room** *(gives P0 Sprout a second story mission + deepens Charm management)*.
6. **Quest 6 — Sentinel + `TRIAL` Room** *(culminates the "Save All Rats" arc on Floor 4)*.
