1. [X] Using joystick the UI don't work the "select" option, and the "next" in the talking. So I can not move to the next message or select powers, or buy items from the rats
2. [X] After killing the first boss, one animation is needed to show the new character unlocked. You will be able to continue to the Floor 2 but a animation showing the new seed being send to the mother tree is needed.
3. [X] The characters: Weed-Wacker, Sprinkler-Spire, Magnet-Wench, Bark-Golem need a strong improvement in model, animation and vfx
4. [X] The characters: Pruner, Sap-siphon, Glasswing-Skimmer, Pitcher-Mortar need a better VFX
5. [X] **Open Holes (`H`) vs. Chain-Hook Enemy (Magnet-Winch):** Rooms built with Open Hole (`H`) tiles place an invisible `HoleCol_*` box inside `Collision/WallBody` so characters don't fall endlessly. Because that collider shares the wall body/layer, the chain-hook enemy's hook (and/or pulled player) can get caught on invisible collision over the empty hole. Revisit later (e.g., separate collision layer for floor-void blockers so hooks/projectiles pass cleanly across open holes while walking stays blocked).
6. [X] **Room Clear Slow-Motion Beat:** When the last enemy in a room dies, trigger a brief slow-motion beat (1–2s time-scale dip + clear visual/animation cue) so the player clearly feels that the room is cleared and safe.
7. [X] **Deactivate Traps on Room Clear (Safe State + Visual Cue):** Once all enemies in a room are defeated, disable all active room traps (`CrusherPit`, `PressureVent`, `HeatVent`, `SandGeyser`, etc.) so they can no longer hurt the player, and switch them to an unmistakable safe visual state (e.g., stop crusher rollers rotating / close hatches / dim warning glow) so the player knows the floor is safe to walk across.
8. [X] **Camera Height & 45° Isometric Angle Test:** Current gameplay camera feels too close to the player and is straight-on (0° yaw). Test pulling the camera higher/farther back and rotating it to a 45° isometric yaw angle (note: also check movement input mapping & wall/curb visibility if rotated 45°).
9. [X] **Player Health & Enemy Damage Rebalance (Higher Difficulty to Boss):** Getting to the boss is currently too easy. Tune player HP / enemy damage so **5 strong enemy attacks kill the player** (20% max HP per heavy hit) and **small enemy attacks deal half of that** (~10% max HP per light hit, ~10 hits to kill), plus review player damage output alongside it.
10. [X] **Wall Camera-Occlusion Cutout Shader (Like Base Hub Trees):** Apply the same player-occlusion fade/cutout shader used on the Base Hub trees to room walls as well, so whenever the player walks behind a tall wall (especially with the 45° isometric camera or complex dungeon rooms) the wall smoothly fades/cuts out instead of hiding the player.
11. **3D Projectile Art Rework (Compactor & Floor 1 Boss):** Replace/upgrade the 3D models & visuals for the **Compactor's throwable item** (scrap projectile) and the **Floor 1 Boss (The Harvester)** thrown projectiles/powers — current 3D meshes look rough and need proper art polish.
12. [X] **Room Exit Door VFX Polish:** Remove the harsh flat green VFX on unlocked exit doors (`RoomExitDoor`) and replace it with a cleaner, more subtle VFX or rely primarily on the door gate opening animation + lamp/sign cues.
13. [X] **Repeat Boss Kill Death Animation (Post-First-Clear):** On the **first** time you defeat a boss, playing the "flower/plant liberation" sequence makes sense. On **repeat** kills (after the flower/form has already been liberated), replaying the same flower-release interaction feels awkward — replace repeat boss kills with a clean standard defeat/shutdown animation & reward drop instead.
14. **Expand Floor Run Structure Beyond 5 Combat Rooms:** Find a richer way to expand each floor's run length and variety beyond just 5 linear combat rooms before the boss (see [DungeonChambers_Plan.md](DungeonChambers_Plan.md) for larger multi-beat Dungeon Chambers + boss-unlocked floor shortcuts, and [PlantPatrons_And_RootChambers_Plan.md](PlantPatrons_And_RootChambers_Plan.md) for Patron Root Chambers, branching risk/reward doors, mini-bosses, and story/puzzle rooms).
15. [X] **Boss Anti-Stunlock & Disengage Mechanics:** Currently all bosses are too vulnerable to timed heavy/strong attacks — players can repeatedly stun-lock them without taking damage. Upgrade boss combat with:
    - **Stun / Poise Diminishing Returns or Cooldown** (temporary hyper-armor / poise immunity after recovering from a stagger so bosses can't be chained endlessly).
    - **Get-Off-Me / Disengage Attacks** (telegraphed radial shockwave, pushback slam, or hazard burst that forces the player to back off).
    - **Brief Invulnerable / Guard Phases** (short telegraphed armored/invincible windows where the player must stop attacking and reposition or dodge).
16. [X] **Floor 4 Boss (Oasis Engine / Pumphead) — Replace Underground Attack:** Currently one of the Floor 4 boss's attacks makes it disappear underground and expects the player to hit a tiny VFX to pull it back up, which has poor readability and doesn't fit a giant machine's silhouette. Remove the underground/burrow attack and replace it with a more fitting, clearly telegraphed heavy-machine attack (e.g., pressurized steam/sand-jet sweep, piston shockwave slam, or heat-vent barrage).
17. [X] **Floor 3 Boss (Sovereign Glasshouse) — Shield Boss Until Spawned Plants Are Killed:** When the Floor 3 boss spawns its two plants, make the boss invulnerable/shielded (with a clear visual shield/tether beam linking the plants to the boss) until the player destroys both spawned plants — prevents burning down the boss too fast and gives the add-spawn phase clear tactical priority.
18. [X] **Floor 3 Boss (Sovereign Glasshouse) — Final Phase Window Plants Attack on Proximity:** In the low-HP final phase when the boss breaks the windows and 4 plants spill into the arena, currently those plants are purely decorative. Give them an active proximity attack (e.g., telegraphed lash/bite/spore snap whenever the player gets close) so they act as real arena hazards during the climax.
19. **Larger Flow-Driven Rooms (2×–3× Normal Size via Room Sketcher):** Use `tools/room_sketcher/index.html` + `tools/room_builder.py` to build bigger rooms (2× to 3× the footprint of a standard `16×16m` room) — avoid empty open boxes; design clear combat flow with central open holes (`H`), loops, split corridors, chokepoints, cover pillars (`P`), and trap slots (`T`).
20. **Base Hub Layout Overhaul (Multi-Room Sanctuary Instead of One Box):** Expand `base_level.tscn` beyond a single square box with the Mother Tree in the center and trash around it. Build a larger, multi-room Hub layout with distinct connected areas (Mother Tree sanctuary, upgrade/smithy wing, garden/planting room, rat village quarters, and a dedicated run-departure hall) so the exit tunnel isn't right next to the tree and the player naturally walks through their upgrade & planting spaces before starting a run.
21. **Hub Plants Grant Real Player Upgrades (Not Just Visuals):** Rework the Base Hub planting beds/trees so planting and growing trees in the Hub gives meaningful permanent or run-start upgrades to the player (e.g., max HP, starting scrap/seeds, weapon/power bonuses, or Patron affinities) instead of being purely decorative.
22. **Multiple Save Slots (Save Slot Picker on Play):** Upgrade the save system (`SaveData`) to support multiple save slots (e.g., 3 slots: `slot_1`, `slot_2`, `slot_3`). When pressing **Play** from the main menu, open a Save Slot selection screen showing each slot's progress (unlocked forms, rescued rats, runs/playtime, or `Empty Slot`) so the player can load, start new, or delete a specific slot, with all saves/loads scoped to the active slot.
23. **Mother Tree Face & Direct Dialogue (Great Deku Tree Style):** Consider giving the Mother Tree in the Base Hub an expressive bark/root face (inspired by the Great Deku Tree in *The Legend of Zelda*) so the player can walk up and talk directly to her for story beats, lore, and blessings.
24. **Mother Tree Meta-Upgrades (Base Skills):** Add a permanent upgrade tree / skills menu at the Mother Tree in the Base Hub (complementing the Blacksmith's weapon upgrades) so players can invest resources into core gameplay stats like **Max Health**, **Damage**, **Movement Speed**, and other permanent run-wide upgrades (e.g., dash cooldown, extra revival/Phoenix Seed charge, starting scrap/rerolls).

















