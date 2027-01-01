# Rats Come Home: missions, story and permanent upgrades

> **Status:** proposal, 27 Dec 2026. Nothing here is built unless it says so.
> **Replaces:** [RatRescueQuests_MasterPlan.md](RatRescueQuests_MasterPlan.md), once you approve it.
> Numbers marked *start at* are first guesses to tune in play.

## 1. Short version

- **The base starts empty.** Only the Mother Tree is there. Every rat in the village is one you brought back.
- **Rats come home in three ways:** a rescue in a run, a door you open in the base, or trust you earn.
- **A rat who is home changes the game for good.** The Blacksmith leaves the runs and works at his anvil in the base.
- **One mystery runs through all of it:** who shut the door on the rats?
- **Build first:** the empty base, the Rat Door and the Blacksmith's anvil (step 1 in section 7).

## 2. What exists today

| Part | State |
|:--|:--|
| Pup rescue (Floor 1, Sprout) | Built, tests pass |
| Blacksmith rescue (Floor 1, Tank) | Built, tests pass. Rewards a FORGE room in runs |
| **Gardener rescue (Floor 2, Stalker)** | **Also built**, tests pass, not committed yet. Rewards a GARDEN room in runs |
| Base | Nine rats stand there from the start |

What I would change:

| Problem | Why it matters | Change |
|:--|:--|:--|
| Special doors open when the right form **walks into them** | The Tank never smashes the plate and the Stalker never vaults. It is a lock, not a moment | The door asks for the real move |
| All three rescues are "two waves, then break a thing" | A fourth and fifth would feel the same | Each new mission gets its own verb |
| The Tinker mission needed the **Sprout on Floor 2** | The Sprout has no heavy attack and no special, and would have to beat the Harvester first | His mission moves to the base and Floors 1 and 2 |
| Scrap has no use at home once the base is clean | All six areas cost 860 scrap together, then it piles up | Permanent upgrades |
| Trees only look nice | 25 beds and 157 seeds give the player nothing in a fight | The Gardener makes them count |
| Rats still lost upstairs already sit in the hideouts | Gardener, Pup and Sentinel are in the Cozy Camp, the Tinker in the Supply Alley | They show there only once they are free |

## 3. The story: who shut the door?

**Before the game.** The rats lived around the Mother Tree and kept her alive. One night the robots came down to clean the lowest floor: **the Long Sweep**. The rats ran for the door between her roots. It was shut. They fled up into the walls and were scattered over the tower.

**What everyone believes.** The robots shut the door.

**The truth.** She did. She had one seed left, too small for the machines to want, and she closed her roots around it. **That seed is the player.**

This fits what she already says: "I sent you up too early, too small", and "That is the only promise I have left."

Each rat who comes home remembers one piece:

| Rat | Their piece of that night |
|:--|:--|
| Pup | "I was little. Somebody carried me. I remember roots, moving." |
| Elder | Knows, and changes the subject |
| Blacksmith | "I made that door's hinges. Robots never touched them." |
| Gardener | "Sap on the frame. Fresh. I thought she was hurt." |
| Trader | "Everybody sells me a story about that door. Nobody sells me the same one." |
| Tinker | "No power on that door. No motor. So what moved it?" |
| Shaman | "I asked the masks who shut it. They all turned to face the Tree." |
| Sentinel | Was the last one outside, and saw it |

The player can guess it around the Tinker. The Mother Tree says it herself at the end (mission 8).

## 4. The missions

| # | Mission | Where | Who comes home | How it plays | Changes for good |
|:-:|:--|:--|:--|:--|:--|
| 1 | The Smallest Chute *(built)* | Floor 1 | **Pup** | Squeeze in as the Sprout, fight small | The Sprout can be chosen |
| 2 | **The Rat Door** *(new)* | Base | **Elder**, Villager | Clear The Spill, open the hatch behind it | The Lantern Wall: who is missing, and where |
| 3 | The Sealed Foundry *(built)* | Floor 1 | **Blacksmith** | Smash in as the Tank | **The Anvil** |
| 4 | The Broken Sluice *(built)* | Floor 2 | **Gardener** | Vault in as the Stalker, protect the cuttings | **Living trees** |
| 5 | **A Good Customer** *(new)* | Hideouts | **Trader** | Trade until he trusts you | **Packed Lunch** |
| 6 | **The Dead Lift** *(new)* | Base, Floors 1 and 2 | **Tinker** | Win back two fuses, fit them as the Sprout | **The Lift**: start on a higher floor |
| 7 | Between the Beams *(changed)* | Floor 3 | **Shaman** | Dash through three shutters as the Rose | **Masks** |
| 8 | The Last Watch *(changed)* | Floor 4 | **Sentinel** | Hold the line through three Noons | **Vows**, and the truth |

**Order**

```
1 Pup ─ 2 Rat Door ─┬─ 3 Blacksmith   (Harvester beaten)
                    ├─ 4 Gardener     (3 rooms cleared on Floor 2)
                    ├─ 5 Trader       (any time)
                    └─ 6 Tinker       (Harvester beaten, Old Dock cleared)
                            └─ 7 Shaman     (Centipede beaten, 2 rooms cleared on Floor 3)
                                  └─ 8 Sentinel   (3, 4 and 7 done, 2 rooms cleared on Floor 4)
```

**Small arrivals, with no mission.** The village should fill up between the big ones.

| When | Who |
|:--|:--|
| Lantern Row is cleared | The Seamstress, and the first tents with lights on |
| West Gallery is cleared | The Tea Keeper |
| Every other area cleared | One new villager. `RatOutfit.make_villager(seed)` already makes them |

**Moving freely.** Once the Rat Door is open, the rats use the walls again. Those at home walk between two or three spots instead of standing still, and now and then you meet one in a hideout.

---

### Mission 1: The Smallest Chute *(built, small changes)*

- **Starts:** from the 2nd run. It now waits for 3 runs and meeting the Harvester, which is long for an empty base.
- **Words:** the Elder is not home yet, so the Mother Tree tells it.

```text
mother_tree: Listen. Not to me. Up there, behind the first wall.
mother_tree: Something small is breathing. Not a machine. Not one of mine.
mother_tree: I had neighbours once, little one. I thought they were all gone.
mother_tree: Your new shape is too broad for that grate. I can grow you small again, as you were at the start.
```

Back home:

```text
pup: It's so big in here! Where's everybody?
mother_tree: ...You are the first.
pup: But I hear them. Behind that heap. They knock when they think nobody's there.
```

### Mission 2: The Rat Door *(new, no fight)*

- **Starts:** the Pup is home. The Pup stands at **The Spill** and points. Knocking can be heard.
- **Play:** clear The Spill (40 scrap, as today). Behind it is a rusted hatch. Hold in its ring, and roots and paws pull it open together.
- **Why it is good:** it teaches cleaning the base, and turns the first cleared heap into a story moment. The Pup's 30 scrap nearly pays for it.
- **Reward:** the Elder and the Villager move in. The **Lantern Wall** goes up: one lantern per missing rat, with a hint about the floor and the form needed. Each rescue lights one.

```text
elder: Paws off the hinge, it bites. There. Hello, old roots.
mother_tree: You came back.
elder: We never got far. We only stopped knocking.
elder: Eight lanterns used to hang on this wall. Light them again, root-walker, and I will tell you who we were.
```

### Mission 3: The Sealed Foundry *(built, the reward changes)*

- **Starts:** the Harvester is beaten and the Rat Door is open.
- **Door:** the plate breaks to a **fully charged heavy**. Lighter hits ring and leave a dent.
- **Reward:** the Blacksmith works at his smithy in the base (section 5). **The FORGE door leaves the runs.** The trader still sells Growth, Whetstones and Tar Bark there. Only the free Reforge goes; the Elder's Swap is the closest thing left.

```text
elder: You brought the big furnace down. So it is quiet up there, and in the quiet I heard a hammer.
elder: Three slow, one quick. That is our Blacksmith. He has been locked in the foundry since the Long Sweep.
mother_tree: Take the Tank. That plate was made to stop anything lighter.
```

In the foundry:

```text
blacksmith: Ha! Now THAT is a proper hammer. Who swings it? You? Give it here, the balance is terrible.
blacksmith: I am done making things for furnaces. Show me the way down. I'll build an anvil where the roots are.
```

Back home:

```text
blacksmith: Solid ground. Good. Bring me scrap and I'll put it into that weapon, and it will stay there.
blacksmith: Funny thing, that old root door. I made those hinges. Robots never touched them.
```

### Mission 4: The Broken Sluice *(built, small changes)*

- **Door:** a real gap in the floor. Only **Vault Strike** carries you over.
- **New in the room:** three trays of cuttings. Each one still whole at the end gives **+4 seeds**. The player has to pull the fight away from them.
- **Reward:** the trees in the base start to help (section 5). The GARDEN room stays in runs, because all three of its offers are about the current run.

### Mission 5: A Good Customer *(new, no fight)*

- **Starts:** the Rat Door is open. No marker: the Trader only comments on it.
- **Play:** buy from him **6 times**, over as many runs as you like.
- **Reward:** he parks a second cart in the base (section 5).

```text
trader: That's six. Nobody buys six. Most of them die around three.
trader: I hear the old hatch is open. Is it warm down there? Asking for a cart.
```

### Mission 6: The Dead Lift *(new)*

- **Starts:** the Harvester is beaten and the **Old Dock** is cleared. Behind the heaps is a dead service lift. Someone taps SOS inside the shaft.
- **Play, part 1:** the lift needs two fuses, one from Floor 1 and one from Floor 2. A **Scrap-Magpie** carries each one. Hit it while it is loaded and the fuse drops. It lives only on Floor 1 today, so Floor 2 needs its own fight with one. A fuse you have won **stays yours even if you fall**.
- **Play, part 2:** the fuse box is behind a tiny gap in the base. Step into the Sprout's ring, crawl in and fit them. This is the Sprout's second big moment, with no unfair fight.
- **Reward:** the Tinker climbs out, and the lift runs (section 5).

```text
tinker: Is that a hand? A leaf? I'll take either.
tinker: Miles of cable and I got stuck one metre from home. Don't tell the Pup.
```

### Mission 7: Between the Beams *(changed)*

- **Starts:** the Tinker is home, the Centipede is beaten and two rooms are cleared on Floor 3. The Lift makes Floor 3 quick to reach again.
- **Play:** a corridor with **three light shutters**. They open for a moment, then slam shut. The Rose needs both dashes to pass. Behind each one waits a small group, so you fight with a beam sweeping past.
- **Reward:** masks (section 5).

```text
shaman: You came between the beams. Good. Most only ask whether it can be done.
shaman: I carved a face for every one we lost that night. Then I asked them who shut the door.
shaman: They all turned the same way. Walk with me. I would like to ask her myself.
```

### Mission 8: The Last Watch *(changed, the finale)*

- **Starts:** the Blacksmith, the Gardener and the Shaman are home, and two rooms are cleared on Floor 4.
- **Form:** any.
- **Play:** the Sentinel holds a bunker in the False Desert. Survive **three Noons**. Most cover can be broken. Only the shade at the Sentinel's barricade cannot, so you are pushed out to fight and back to stand together.
- **Reward:** the last rat is home. Vows open (section 5).

```text
sentinel: Password.
player: ...
sentinel: There isn't one. There hasn't been anyone to ask. Get in the shade.
```

**The ending**, on the first return to the base once all eight are home. If the Trader is still missing, the Elder says so and it waits:

```text
sentinel: I was the last one at the door. I saw what closed it. It had bark.
elder: That's enough.
mother_tree: No. Let it be said. I shut it.
mother_tree: I had one seed left. Too small for the machines to want. I closed my roots around it, and I heard you all outside.
player: ...Me.
mother_tree: You. I sent you up to look for them before you could even hold a weapon. I could not wait any longer.
pup: So the green one was in there the whole time? And then came and got us?
elder: Eight lanterns, old roots. All lit. Leave the door open this time.
```

## 5. What each rat gives, for good

Every rat owns a different part of the game, so none of them compete.

| Rat | Owns | Paid with |
|:--|:--|:--|
| Blacksmith | Your weapon | Scrap |
| Gardener | Your body | Grown trees, no extra cost |
| Trader | What you start with | Scrap |
| Tinker | Where you start | Scrap |
| Shaman | How you play | Scrap and seeds |
| Sentinel | How hard it is | Nothing |

**The Anvil (Blacksmith).** Each form has its own weapon with three levels. All *start at*:

| Level | Scrap | Needs | Gives |
|:-:|:-:|:--|:--|
| 1 | 60 | | +6% damage |
| 2 | 120 | Harvester beaten | +6% damage |
| 3 | 200 | Centipede beaten | +6% damage, and the weapon's own trait |

| Weapon | Trait at level 3 |
|:--|:--|
| Tank's maul | A fully charged blow also cracks the ground: a small second shockwave |
| Stalker's spear | One joint is already lit when a room starts |
| Rose's rapier | A full bloom reaches further (2.6 m to 3.2 m) |

One weapon costs 380 scrap, all three 1,140. The total is only +18% damage, less than two Whetstones. Run powers must stay the exciting part.

**Living trees (Gardener)** *(built, `scripts/hub/grove.gd`)*. Every *grown* tree helps. There are 8 or 9 beds of each kind:

| Tree | Each one gives | All of them |
|:--|:--|:--|
| Lumen Willow | +2 max health | +18 |
| Ember Maple | Healing is 2% stronger | +16% |
| Moon Blossom | +1 point of chance that a power comes at level 2 | +8 points on 26% |

**Packed Lunch (Trader).** Before a run, buy **one** item to take along: Root Stew, a Whetstone, Tar Bark or Oiled Roots. *Start at* 50 scrap. Never scrap or seeds: unspent money comes home, so that could be farmed.

**The Lift (Tinker).** Start on Floor 2 once the Harvester is beaten, on Floor 3 once the Centipede is, on Floor 4 once the Glasshouse is. *Start at* 40 scrap per floor skipped. You also skip its rewards, so you get **three power choices per floor skipped**, one of them level 2 or higher.

**Masks (Shaman).** Buy a mask once, keep it, wear **one** per run or none. *Start at* 120 scrap and 10 seeds each.

| Mask | Good | Bad |
|:--|:--|:--|
| Thorns | +35% damage | +20% damage taken |
| Hoarder | +60% scrap and seeds | One more enemy per wave |
| Swift Roots | Dash and special ready 30% sooner | -20 max health |
| Ash | Survive one deadly hit at 1 health | Healing is 35% weaker |

**Vows (Sentinel).** Before a run, pick up to three ways to make it harder. Each gives +25% scrap: *enemies hit 20% harder*, *no hideouts*, *one more enemy per wave*.

## 6. Three decisions for you

| Question | My pick | Otherwise |
|:--|:--|:--|
| Is the Mother Tree the one who shut the door? | **Yes.** It gives every rescue a reason, and the player a secret of their own | The robots shut it. The missions still work, the ending is only a party |
| Does the FORGE room leave the runs? | **Yes**, the Blacksmith is home | Keep it as a rare door, with him in both places |
| Tank after the Harvester, Rose after the Centipede? | **Keep it.** Missions 3 and 7 count on it | If you change it, their start conditions move too |

## 7. Build order

Each step can be played by itself.

| Step | What | Result |
|:-:|:--|:--|
| **1** | Empty base, new Pup words, Rat Door, Blacksmith's anvil, FORGE door off | Your two main wishes, playable |
| **2** | Doors that need the real move, cuttings in the sluice room, living trees | The three built missions feel different |
| **3** | Trader, small arrivals, rats that walk around | The village fills up |
| **4** | Dead Lift and the lift | Higher floors are quick to reach, needed before 5 |
| **5** | Shaman and masks | |
| **6** | Sentinel, vows, the ending | The arc closes |

### Step 1 in detail

| Work | Where |
|:--|:--|
| Hide every rat until its fact is set. Today only Pup, Blacksmith and Gardener have one, and those three start visible | `HUB_RAT_QUESTS` in `scripts/hub/hub_life.gd` |
| Same for the four rats sitting in the hideouts | `room_hideout_01_cozy_camp.tscn`, `room_hideout_02_supply_alley.tscn` |
| The hatch, its ring, the fact `rat_door_open` | New script in `scripts/hub`. Place it through `gen_hub.py`, which overwrites the scene: check for hand edits first |
| Upgrades and money in **one** save file, so a purchase can never take the scrap and lose the upgrade | `scripts/hub/hub_garden.gd` |
| Selling in the base. `RatDeal` pays with the run's scrap, which is always 0 there | `scripts/rooms/hideout/rat_deal.gd`, `rat_service_flow.gd` |
| Damage per form. All attacks already pass through here | `damage_bonus()` in `scripts/player/player_base.gd` |
| New words and conditions. `hub_after_harvester` lets the Elder speak too, so it must wait for the Rat Door | `resources/story/*.tres` |
| Sprout's hint "FACE THE HARVESTER" is no longer true | `HINTS` in `scripts/player/player_forms.gd` |
| Pictures: Pup, Blacksmith and Gardener show a tree icon when they speak. Shaman, Tinker and Sentinel need one later, and a line in `story_cast.gd` | `assets/ui/portraits` |
| F3 buttons for the new states | `scripts/story/story_dev_presets.gd` |

**Done when**

- A new game shows no rats in the base, and a save with rescued rats keeps them.
- No rat speaks in the base before they live there.
- An upgrade is still there after closing the game, for that form only.
- No FORGE door appears in runs.
- The tests for the story, the three rescues, the garden and the rat services pass. Those that expect rats at the start, or the forge room, change with the design.

### Watch out in later steps

- **The Lift:** only Floor 1 starts a new run today, both for the powers (`resets_run_state`) and for the story's run count (`story_director.gd`). Starting on Floor 2 must do both, or last run's powers stay and the trees do not grow.
- **Rescues on Floors 2 to 4 end the run,** because the chute leads home. After beating a boss that hurts. Offer two exits there: *home with the rat*, or *the rat takes the chute and you go on*. Going on needs the floor to restart at the right room, because it now always begins at room 1.
- **The generic quest door:** `quest_door_config.gd` exists, but nothing uses it. The three doors are copies of each other in `room_run_manager.gd`. Move them onto it in step 2, before adding a fourth.
