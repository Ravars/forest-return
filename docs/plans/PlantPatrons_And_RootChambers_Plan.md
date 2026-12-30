# Plant Patrons & Root Chambers — Design Plan

> Living Plant (and Creature) Patrons hidden across the building who gift run powers (*Hades*-style boons), plus **Patron Root Chambers** where clearing enemies lets you free/awaken a Patron's roots to grow permanently and mid-run stronger.

---

## 1. Core Vision
The Mother Tree gives you life in the Base Hub, but she is not the only ancient plant still clinging to life inside the facility. Scattered across the floors are **living Patrons** — surviving flora (and symbiotic creatures) whose roots still push through pipes, vats, and cracked concrete.

Instead of anonymous power pods, every power family in [PowersAndRewardsGuide.md](../guides/PowersAndRewardsGuide.md) belongs to a **Patron**:
- **Boon Identity:** Picking up a power pod opens a gift screen with that Patron's **portrait, color theme, and a short 1-line greeting** (reacting to your current form — Sprout, Tank, Stalker, Rose — or another Patron's power you already carry).
- **Symbiosis = Duo Gifts:** Existing dual-family powers (`Swamp Briar`, `Hungry Thorns`, `Rooting Spores`) become **Duo Boons** with a 2-line banter exchange between both Patrons.
- **Root Chambers:** Special combat rooms containing **sealed or guarded Roots** of a Patron. Defeating the enemies lets you unlock the roots to become stronger.

---

## 2. The Five Patrons (Mapped to Existing Power Families)

| Power Family | Patron Concept | Personality & Voice | Home Floor | Existing Powers |
| :--- | :--- | :--- | :--- | :--- |
| **Root** | **The Mother Tree** *(or **Old Taproot**)* | Warm, grounding, patient; controls space and holds foes still | **Base Hub** (unlocked from Run 1) | Deep Roots, Root Grip, Quick Growth |
| **Thorn** | **Bramblejaw** — ancient scarred Blackthorn coiled around a smashed compactor | Fierce, proud, protective; rewards aggression & retaliation | **Floor 1 (The Trashbin)** | Bramble Blow, Thorn Step, Thornskin |
| **Sludge** | **Oozewort** *(or **Bog-Pitcher**)* — carnivorous pitcher plant thriving on factory runoff | Mischievous, sly; loves chaos, slows, and melting machines | **Floor 1 / Floor 2 Border** | Slick Step, Caustic |
| **Sap** | **The Golden Fig** *(tended by Ambermoths)* — glowing honey-sap tree in a sealed pod | Gentle, restorative; turns dodges and survival into healing | **Floor 2 (Hydroponics)** | Sweet Escape, Sap Harvest |
| **Spore** | **Mycelia** — bioluminescent shelf-mushroom colony speaking as *"We"* | Dreamy, eerie, explosive; loves chain reactions & wall bursts | **Floor 3 (Conservatory)** | Wall Bloom, Last Breath |

*(Future expansion for Floor 4 — False Desert: a 6th Patron such as **Saguaro-King / Sun-Cactus** focused on solar crits, burn, or heat shields — or animal/plant hybrid patrons like a Moss-Turtle or Fire-Beetle.)*

---

## 3. Patron Root Chambers (New Special Room Loop)

A **Root Chamber** is a special room that can appear on a floor run (marked by a distinct glowing root symbol on the exit door, similar to Hideout / Forge / Garden doors).

### Gameplay Flow
1. **Enter the Chamber:** You see a Patron's **tangled, glowing roots** bursting through the floor or walls, pinned down by robotic clamps/inhibitors and guarded by enemies.
2. **Clear the Enemies:** Fight through the room's encounter (can be a slightly denser or themed ambush wave).
3. **Unlock the Roots:** Once the last enemy falls, the root restraint unlocks. Interacting with (or breaking) the root node awakens it with a VFX burst and a short line from the Patron.
4. **Become Stronger:** Unlocking the roots grants a reward based on whether you have met this Patron before:

| Visit Type | What Unlocking the Roots Does |
| :--- | :--- |
| **First Discovery** | Permanently **unlocks that Patron's power family** for all future runs + sends a small living offshoot back to the Base Hub near the Mother Tree + grants an immediate Patron boon for the current run. |
| **Mid-Run Strengthening** *(already discovered)* | Lets you choose a **stronger boon** (guaranteed Level 2–3 power, or **+1 Level** to an existing power of that Patron, or a **Symbiosis Duo** offer if eligible). |
| **Root Rank / Meta Growth** *(optional meta layer)* | Each Root Chamber cleared for a Patron raises that Patron's **Root Rank** (e.g. Rank 1 → 3), permanently boosting their presence (e.g. higher chance for Bloom/Canopy rarity, +10% to their family's effect, or unlocking a signature Hub passive). |

### Visual & Level Design Notes
- Can be rapidly prototyped using the **2D Room Sketcher** (`tools/room_sketcher/index.html`) by placing an `S` (**Story / Root Spot**) marker in the center or alcove of a custom room layout.
- Pairs naturally with [DungeonChambers_Plan.md](DungeonChambers_Plan.md) (larger landmark rooms with environmental storytelling and clear objectives).

---

## 4. Phased Implementation Roadmap

1. **Phase 1 — Patron Identity on Power Picker (Fast Feel Test):**
   - Add Patron metadata (name, title, accent color, portrait/icon, 3–4 greeting lines) per power family in `resources/powers/` and display it on the Power Picker UI.
2. **Phase 2 — First Root Chamber Prototype (Floor 1 — Bramblejaw):**
   - Sketch 1 Root Chamber layout in Room Sketcher (`S` spot for the sealed root node).
   - Build a reusable `PatronRootNode` interactable/breakable (locked during combat → unlocks on room clear → speaks + drops a Level 2+ Patron boon).
   - Wire Root Chamber door chance into `RoomRunManager` (like Field Forge / Overgrown Garden).
3. **Phase 3 — Discovery Unlocks & Root Rank:**
   - Persist `discovered_patrons` and `patron_root_rank` in `SaveData`.
   - Start new saves with Root + Thorn active, unlocking Sludge, Sap, and Spore as you free their roots across Floors 1–3.
4. **Phase 4 — Base Hub Offshoots & Duo Banter:**
   - Grow a small visual offshoot of each discovered Patron around the Mother Tree in `base_level.tscn`.
   - Add 2-line Duo exchanges when a Symbiosis power is offered.
