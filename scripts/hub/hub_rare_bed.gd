class_name HubRareBed
extends StaticBody3D
## The bed of one rare tree. Empty, it says where its seed can be found; with the seed at home, standing in it plants
## the tree. HubLife puts these near the Mother Tree.

signal planted(bed: HubRareBed)

const BED := preload("res://assets/environment/hub/Hub_Bed.glb")

## A Grove.INFO id.
var tree_id: StringName = &""

var _spot: HubSpot = null
var _plant: Node3D = null
var _hint: Node3D = null
var _stage: int = -1


func _ready() -> void:
	var info: Dictionary = Grove.INFO[tree_id]
	collision_mask = 0
	collision_layer = 0
	var shape := CollisionShape3D.new()
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.45
	trunk.height = 3.0
	shape.shape = trunk
	shape.position.y = 1.5
	add_child(shape)
	add_child(BED.instantiate())
	_spot = HubSpot.new()
	_spot.money = HubSpot.Money.SEEDS
	_spot.price = 0
	_spot.title = info["title"]
	_spot.radius = 1.15
	add_child(_spot)
	_spot.paid.connect(_on_paid)
	_hint = Node3D.new()
	add_child(_hint)
	var title := WorldSign3D.make_label(info["title"], info["color"])
	title.position.y = 1.75
	_hint.add_child(title)
	var where := WorldSign3D.make_label(info["where"], UITokens.TEXT_SECONDARY)
	where.font_size = 30
	where.position.y = 1.35
	_hint.add_child(where)
	refresh(false)


func refresh(lively: bool) -> void:
	var age := HubGarden.rare_age(tree_id)
	_spot.open = age == HubGarden.RARE_SEED
	var stage := -1
	if age >= 0:
		stage = 2 if age >= HubGarden.GROWN_AGE else (1 if age >= HubGarden.YOUNG_AGE else 0)
	collision_layer = 1 if stage >= 1 else 0
	if stage == _stage:
		return
	_stage = stage
	if _plant != null:
		_plant.queue_free()
		_plant = null
	if stage < 0:
		return
	var color: Color = Grove.INFO[tree_id]["color"]
	_plant = (HubBed.SAPLING if stage == 0 else Grove.INFO[tree_id]["scene"] as PackedScene).instantiate() as Node3D
	add_child(_plant)
	_plant.position.y = 0.12
	for part: MeshInstance3D in _plant.find_children("*", "MeshInstance3D", true, false):
		part.visible = stage == 0 or String(part.name).begins_with("Young") == (stage == 1)
		part.set_instance_shader_parameter(&"recolor", Color(color, 0.85))
	if lively:
		HubBed.spring_up(self, _plant, stage, color)


## The sign of an empty bed only speaks up close by.
func _process(_delta: float) -> void:
	var nearest := HubSpot.FAR
	if HubGarden.rare_age(tree_id) == HubGarden.RARE_UNKNOWN:
		for player in CoopPlayerSpawner.get_all_players(self):
			nearest = minf(nearest, player.global_position.distance_to(global_position))
	_hint.visible = nearest < 2.6


func _on_paid() -> void:
	if HubGarden.plant_rare(tree_id):
		refresh(true)
		planted.emit(self)
