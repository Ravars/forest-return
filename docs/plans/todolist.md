1. [X] Using joystick the UI don't work the "select" option, and the "next" in the talking. So I can not move to the next message or select powers, or buy items from the rats
2. [X] After killing the first boss, one animation is needed to show the new character unlocked. You will be able to continue to the Floor 2 but a animation showing the new seed being send to the mother tree is needed.
3. [X] The characters: Weed-Wacker, Sprinkler-Spire, Magnet-Wench, Bark-Golem need a strong improvement in model, animation and vfx
4. [X] The characters: Pruner, Sap-siphon, Glasswing-Skimmer, Pitcher-Mortar need a better VFX
5. **Open Holes (`H`) vs. Chain-Hook Enemy (Magnet-Winch):** Rooms built with Open Hole (`H`) tiles place an invisible `HoleCol_*` box inside `Collision/WallBody` so characters don't fall endlessly. Because that collider shares the wall body/layer, the chain-hook enemy's hook (and/or pulled player) can get caught on invisible collision over the empty hole. Revisit later (e.g., separate collision layer for floor-void blockers so hooks/projectiles pass cleanly across open holes while walking stays blocked).
6. **Room Clear Slow-Motion Beat:** When the last enemy in a room dies, trigger a brief slow-motion beat (1–2s time-scale dip + clear visual/animation cue) so the player clearly feels that the room is cleared and safe.
7. **Deactivate Traps on Room Clear (Safe State + Visual Cue):** Once all enemies in a room are defeated, disable all active room traps (`CrusherPit`, `PressureVent`, `HeatVent`, `SandGeyser`, etc.) so they can no longer hurt the player, and switch them to an unmistakable safe visual state (e.g., stop crusher rollers rotating / close hatches / dim warning glow) so the player knows the floor is safe to walk across.
8. **Camera Height & 45° Isometric Angle Test:** Current gameplay camera feels too close to the player and is straight-on (0° yaw). Test pulling the camera higher/farther back and rotating it to a 45° isometric yaw angle (note: also check movement input mapping & wall/curb visibility if rotated 45°).
9. **Player Health & Enemy Damage Rebalance (Higher Difficulty to Boss):** Getting to the boss is currently too easy. Tune player HP / enemy damage so **5 strong enemy attacks kill the player** (20% max HP per heavy hit) and **small enemy attacks deal half of that** (~10% max HP per light hit, ~10 hits to kill), plus review player damage output alongside it.
10. **Wall Camera-Occlusion Cutout Shader (Like Base Hub Trees):** Apply the same player-occlusion fade/cutout shader used on the Base Hub trees to room walls as well, so whenever the player walks behind a tall wall (especially with the 45° isometric camera or complex dungeon rooms) the wall smoothly fades/cuts out instead of hiding the player.




