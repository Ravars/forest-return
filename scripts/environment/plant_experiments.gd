class_name PlantExperiments
extends RefCounted
## The robots' little gardens. Every combat room has more spots for them than are used, so each visit differs.
## The spots are the markers under InteriorSlots/GardenSlots: move, add or delete them in the room scene.

const SCENES: Array[PackedScene] = [
	preload("res://scenes/environment/experiments/test_pot.tscn"),
	preload("res://scenes/environment/experiments/sprout_garden.tscn"),
	preload("res://scenes/environment/experiments/graft_rig.tscn"),
]
const FEWEST := 1
const MOST := 3


static func fill(room: Node3D) -> void:
	var slots := room.get_node_or_null(^"InteriorSlots/GardenSlots")
	if slots == null:
		return
	var spots := slots.get_children()
	spots.shuffle()
	var kinds := SCENES.duplicate()
	kinds.shuffle()
	for i in mini(randi_range(FEWEST, MOST), spots.size()):
		var garden := (kinds[i % kinds.size()] as PackedScene).instantiate() as Node3D
		room.add_child(garden)
		garden.global_transform = (spots[i] as Node3D).global_transform
