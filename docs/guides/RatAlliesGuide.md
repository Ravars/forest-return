# Forest Return: Rat Allies Kit

One rat body, one skeleton and one set of clips. Clothes and equipment are separate pieces, so a new rat is a list of pieces and colours, not a new model.

## What is in the kit

| Part | Count | Names |
| :--- | :--- | :--- |
| Body | 8 parts | Head, Ears, Torso, Arms, Hands, Legs, Feet, Tail. Parts fully covered by clothes are left out |
| Clothes | 39 pieces | `Hat_ Face_ Neck_ Torso_ Over_ Arms_ Waist_ Legs_ Feet_ Back_` |
| Equipment | 22 props | `Prop_Hammer`, `Prop_Lantern`, `Prop_Spear`, `Prop_Crossbow`, ... |
| Clips | 34 | Idles, walk and run (empty hands, carrying, armed), talk, wave, offer, cheer, sit, four kinds of work, and a combat set |

- Blender file: `ClaudeModels/Rats_Kit_Claude.blend` (built by `ClaudeModels/Source/rat_kit/rat_build.py`)
- Game model: `forest-return/assets/allies/rats/RatKit.glb`
- Presets: `forest-return/resources/allies/rats/`
- See them all: open `scenes/allies/rats/rat_gallery.tscn` and press F6. Left and right change the clip.

## Presets

| Villagers | Classes |
| :--- | :--- |
| Blacksmith, Shaman, Trader, Elder, Villager, Seamstress, Gardener, Tea Keeper, Pup | Sentinel, Ranger, Sapper, Duelist, Herbalist, Tinker |

The classes have their look, equipment and combat clips. They have no fighting behaviour yet.

## Make a new rat

1. Duplicate a `.tres` in `resources/allies/rats/`.
2. Pick pieces, props, colours, height, stoutness, head size and habit in the inspector. Each field offers a menu.
3. Set `Hands` to match: empty, carrying (right hand up) or armed (both hands up).
4. Drop `scenes/allies/rats/rat_npc.tscn` in a room and give it the outfit. It shows in the editor.

For a crowd, `RatOutfit.make_villager(seed)` gives a different villager for each seed.

## Use a rat in code

`RatCharacter` is only the look, so it can sit under any body:

- `play(&"Attack_Slash")`, and the `clip_finished` signal
- `play_move(speed)` picks idle, walk or run
- `set_item(&"right_hand", &"Prop_Hammer")`, also `left_hand`, `on_back`, `on_belt`
- `get_socket(&"right_hand")` is where to attach effects or hitboxes

`RatNpc` adds the manners: it works, turns to a player who comes near, greets them, then goes back to work. It emits `player_came_near` and `player_left`, which is where a dialogue can hook in. Set `service` to make it a shop, a rest or a trader in a run: see [RatRoomsGuide.md](RatRoomsGuide.md).

## Add a piece

- **By script:** add it to `rat_wardrobe.py` or `rat_props.py` and rebuild. `shell`, `skirt` and `limb` follow the body's own shape, so the piece fits.
- **By hand:** model it in the `.blend` on the same skeleton and export the GLB. A rebuild by script overwrites hand edits, so keep to one way.
- Name it `Slot_Piece` or `Prop_Name`. The game finds it by name.
- The custom property `hides` lists the body parts to leave out, for example `Torso,Arms`.
- Materials `Rat_ClothA`, `Rat_ClothB` and `Rat_Fur` take the rat's colours. `Rat_Fixed` keeps its own.

## Cost

A dressed rat is merged into one mesh with 2 to 4 materials, about 20,000 triangles with the outline. It takes roughly 25 to 40 ms to build the first time on this PC and is then reused. In the cozy camp, five rats add about 100 draw calls. Not measured on Android.
