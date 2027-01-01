class_name HubBed
extends StaticBody3D
## A bed of earth in the hub. Seeds put a sapling in it, and every run makes the tree older: sapling, young, grown.

signal planted(bed: HubBed)

enum Kind { WILLOW, MAPLE, BLOSSOM }

const INFO := {
	Kind.WILLOW: {"title": "LUMEN WILLOW", "scene": preload("res://assets/environment/hub/Hub_Tree_Willow.glb"), "color": Color("#7FDCB0")},
	Kind.MAPLE: {"title": "EMBER MAPLE", "scene": preload("res://assets/environment/hub/Hub_Tree_Maple.glb"), "color": Color("#F09A3E")},
	Kind.BLOSSOM: {"title": "MOON BLOSSOM", "scene": preload("res://assets/environment/hub/Hub_Tree_Blossom.glb"), "color": Color("#FFC0DC")},
}
const SAPLING := preload("res://assets/environment/hub/Hub_Sapling.glb")
const GROW_SOUND := preload("res://assets/audio/shared/shared_hybrid_liberate.wav")

@export var kind: Kind = Kind.WILLOW
@export var price: int = 5

## Still under the trash: nothing can be planted yet.
var is_buried: bool = false

var _spot: HubSpot = null
var _plant: Node3D = null
var _stage: int = -1


func _ready() -> void:
	HubGarden.note_kind(name, kind)
	_spot = HubSpot.new()
	_spot.money = HubSpot.Money.SEEDS
	_spot.price = price
	_spot.title = INFO[kind]["title"]
	_spot.radius = 1.15
	add_child(_spot)
	_spot.paid.connect(_on_paid)
	refresh(false)


## How far moss reaches around the bed.
func reach() -> float:
	return [0.0, 2.4, 3.6, 5.2][_stage + 1]


## Shows the tree at its age. With `lively`, a new shape springs up.
func refresh(lively: bool) -> void:
	var age := HubGarden.age_of(name)
	var stage := -1
	if age >= 0:
		stage = 2 if age >= HubGarden.GROWN_AGE else (1 if age >= HubGarden.YOUNG_AGE else 0)
	_spot.open = age < 0 and not is_buried
	# Nobody walks through a trunk, but a player who has just planted stands right here.
	collision_layer = 1 if stage >= 1 else 0
	if stage == _stage:
		return
	_stage = stage
	if _plant != null:
		_plant.queue_free()
		_plant = null
	if stage < 0:
		return
	_plant = (SAPLING if stage == 0 else INFO[kind]["scene"] as PackedScene).instantiate() as Node3D
	add_child(_plant)
	_plant.position.y = 0.12
	_plant.rotation.y = hash(String(name)) % 628 * 0.01
	if stage > 0:
		for part in _plant.find_children("*", "MeshInstance3D", true, false):
			(part as Node3D).visible = String(part.name).begins_with("Young") == (stage == 1)
	if lively:
		spring_up(self, _plant, _stage, INFO[kind]["color"])


func _on_paid() -> void:
	if HubGarden.plant(name, price):
		refresh(true)
		planted.emit(self)


static func spring_up(bed: Node3D, plant: Node3D, stage: int, color: Color) -> void:
	plant.scale = Vector3(0.1, 0.02, 0.1)
	var grow := bed.create_tween()
	grow.tween_property(plant, ^"scale", Vector3.ONE, 1.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var top := bed.global_position + Vector3.UP * (0.8 + 1.2 * stage)
	CentipedeFx.dust_ring(bed, bed.global_position + Vector3.UP * 0.1, 0.8, Color(0.30, 0.22, 0.14, 0.8), 9, 2.2)
	CentipedeFx.burst(bed, top, CentipedeFx.PETAL, color, 16, 3.0, 1.4, 0.24, 1.6)
	CentipedeFx.burst(bed, bed.global_position + Vector3.UP * 0.5, CentipedeFx.GLOW, Color("#A8F070"), 12, 1.6, 1.3, 0.22, -1.4)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = GROW_SOUND
	sound.volume_db = -8.0
	sound.pitch_scale = randf_range(1.05, 1.2)
	sound.bus = &"SFX"
	bed.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
