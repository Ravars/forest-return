# Forest Return — Floor 3 ("The Sovereign Conservatory") Environment Asset Bible

> **Sources of truth:** [README.md](README.md), [EnemyArtAndCombatBible.md](EnemyArtAndCombatBible.md) section 6
> **Scope:** rooms, cover, breakables, moving props and boss rotunda for Floor 3. Enemies `13`–`18` and boss `B3` are tracked in [EnemyModelingQueue.md](EnemyModelingQueue.md).

---

## 1. Look

**A cathedral-sized glasshouse that the machines keep perfect, and that the garden is starting to break.**
Floor 1 is rust, Floor 2 is wet blue steel and brass, Floor 3 is ivory ceramic, gold and stained glass over dark marble.

| Role | Colour | Rule |
| :--- | :--- | :--- |
| Floor marble | `#27434A` / `#1C3239` | Dark and cool, so ivory and gold enemies and all warnings stand out |
| Ceramic | `#CCCAC0`, `#A9A79E`, `#7A7B76` | Walls, columns, cabochons. Greyer than enemy white `#ECE9DF` |
| Gold | `#B2963E`, `#E0C878`, `#6E5A28` | Trim and tracery only. Player-caused effects are a brighter, glowing gold |
| Stained glass | rose, sun, mint, sky, violet | On walls only. On the floor it is a soft wash near the north wall |
| Beetle enamel | emerald / cyan / violet, shifts with the view | Small jewels; prepares the player for the Prism-Scarab |
| Flytrap | `#D01F58`, `#FF7A98`, `#9CC83A` | Behind glass, at room edges, or below the floor; never in the fighting space |

Shapes: pointed arches, petals, octagons. Dark ink outlines as on the other floors. South and east sides stay low for the camera.

---

## 2. Rooms

| Room | Size | Landmark | Cover | Heat vents |
| :--- | :--- | :--- | :--- | :-: |
| 01 Orangery Court | 16 x 16 | Rose window | 2 lotus columns, hedge planter | – |
| 02 Lotus Gallery | 24 x 16 | Glass organ, lily pools, fountain | 2 bell jars, 2 prism rails, planter | – |
| 03 Prism Walk | 20 x 20, L | Heliostat lenses, giant prism below | 2 columns, bell jar, 2 prism rails | – |
| 04 Sun Cross | 24 x 24, cross | Spinning orrery, two sun-sail domes | 2 columns, 2 bell jars, planter | 1 |
| 05 Flytrap Vivarium | 24 x 16, T | Giant flytrap bursting from a dome | Bell jar, 2 planters | – |
| 06 Heart Nave | 24 x 20 | Heart-tree sapling in an apse | 4 columns, 2 prism rails | 3 |
| Boss: Rotunda | 28 x 28, stepped | 12 m cathedral front | Open floor | 6 tendril hatches |

**Boss rotunda.** `InteriorSlots/BossSpawn` sits in a 3 m socket ring for the Sovereign Glasshouse. `TendrilSlots` marks six hatches where the phase 2 flytraps can burst out. A seed pedestal waits north of the ring for the ending. The fight is `floor3_boss_fight.tscn`.

---

## 3. Asset list

**Wall bays (4 m):** Plain arcade, Window (three mosaics: lotus, vine, sun), Niche (magnolia in an urn), Scarabs (jewel cabinet), Organ, Prism lens, Vivarium, Fall (fountain), Overgrown.
**Centrepieces:** Rose, Choir, Orrery, Apse (8 m), Throne (12 m).
**Structure:** Portal door, balustrade, corner turret, lamp post, arcade under the balcony, garden domes below.

| Cover | Size | Collision |
| :--- | :--- | :--- |
| Lotus column | 2.1 m wide, 3.4 m high | cylinder r 1.0 |
| Bell jar (lotus or flytrap inside) | 2.2 m wide, 2.7 m high | cylinder r 1.05 |
| Hedge planter | 3.1 x 1.6 x 1.6 m | box |
| Prism rail | 3.1 x 1.1 x 1.6 m | box |

| Prop scene (`scenes/environment/floor3/`) | Behaviour (same rules as its Floor 2 partner) |
| :--- | :--- |
| `porcelain_urn` | Breaks (flask crate) |
| `orchid_stand` | Breaks (herb shelf) |
| `nectar_canister` | Bursts for 10 on nearby enemies and leaves a gold spill; never hurts players (sap canister) |
| `lotus_bell` | Heals the breaker by 8 (seed pod) |
| `heat_vent` | Blows about every 7 s: 12 to players, 20 to enemies. Struck first: gold, 34 to enemies, none to players (pressure vent) |

**Moving pieces:** portal gate, orrery, sun-sail, lily chandelier, lotus pad. **Boss pieces:** socket ring, seed pedestal.

---

## 4. Files and how to change a room

| What | Where |
| :--- | :--- |
| Layouts (walls, cover, breakables, spawns, colours) | `ClaudeModels/Source/f3_rooms_kit/spec.py` |
| Builder | `ClaudeModels/Source/f3_rooms_kit/build.py` (uses mesh helpers from `f1_rooms_kit`) |
| Editable Blender files, one per room | `ClaudeModels/F3_Rooms/` |
| Every wall, cover and landmark as a separate object | `ClaudeModels/F3_Rooms/F3_AssetKit.blend` |
| Game meshes, textures, materials | `forest-return/assets/environment/floor3/kit/` |
| Room scenes | `forest-return/scenes/rooms/floor3/` |
| Playable test run | `forest-return/scenes/rooms/floor3_run.tscn` |
| Test | `forest-return/tests/test_floor3_rooms.gd` |

1. Edit `spec.py`.
2. Run `blender -b --factory-startup -P build.py -- <room id> floor:<room id>`.
3. Open the Godot project so it imports, then run `python gen_scenes.py`. It refuses layouts with blocked doors or spawns.

**`gen_scenes.py` overwrites the Floor 3 room and prop scenes**, so hand edits to them are lost.

---

## 5. The run

Boss 2's lift leads to `floor3_run.tscn`: five random rooms, then the Grand Rotunda with the boss (`floor3_boss_fight.tscn`), then back to the Mother Tree at the seed pedestal. Rat hideouts can appear as on the other floors.

**Boss fight (`B3`).** The throne never leaves its socket. All numbers are in `resources/enemies/sovereign_glasshouse/sovereign_glasshouse_data.tres`.

| Phase | Attacks | How to answer |
| :--- | :--- | :--- |
| 1 · Pristine | Sweeping beam, slam with a shock ring, shield carousel | Behind the throne, out of the disc, in a shield's shade |
| 2 · Dome cracks (60%) | Adds sap rain, light spokes and flytrap tendrils from the hatches | Tear a tendril out, or let the boss's beam cut it: it hurts the boss |
| 3 · Overgrown (25%) | Adds a three-armed rotor | Walk with the arms or dash through |

A raised shield stops blows but casts the only shade from the sunburst. Breaking it topples the boss, and that shade is gone for good. After each attack string the boss vents and takes 25% more damage.

| Encounter | Enemies |
| :--- | :--- |
| Glass Garden | Sentinel + Lotus-Tender, then Pollen-Gyro + Lotus-Tender + Sentinel |
| Split Beam | Prism-Scarab + Sentinel, then the same with a Glasswing |
| Sun Procession | Two Scarabs, then Scarab + Lotus-Tender + Thorn-Rifleman |
| Pollen Season | Pollen-Gyros, a Lotus-Tender and a Scarab over three waves |
| Hall of Mirrors | Mirror-Lily + Sentinel, then Lily + Rifleman + Scarab |
| Locked Greenhouse | Aegis-Canister + Sentinel, then Aegis + Lotus-Tender + Valve-Monk |

Edit them in `forest-return/resources/rooms/encounters/f3_encounter_*.tres`. Try them from the main menu, the Dev Tools panel (F1) or the Enemy Test Arena.

---

## 6. Not done yet

- **Three enemies missing.** `16`, `17` and `18` have no model.
- Props and gates reuse existing sounds; the combat music is Floor 1's.
- Android performance is not measured.
