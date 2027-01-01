class_name DungeonClue
extends Node3D
## Something to look at that tells a piece of the story. The plant in it goes free and leaves seeds, on every visit.

signal found(clue: DungeonClue, first_time: bool)

const MODEL := preload("res://assets/environment/floor1/F1_Dress_ScrapRobotWreck.glb")
const COLOR := Color("#4DFFBE")

## Kept in StoryState, so later parts of the story know it was seen.
@export var fact: StringName = &""
@export var title: String = ""
@export_multiline var text: String = ""
@export var seeds: int = 3

var is_found: bool = false

var _prompt: DungeonPrompt = null
var _glow: OmniLight3D = null


func _ready() -> void:
	var body := MODEL.instantiate() as Node3D
	body.scale = Vector3.ONE * 1.35
	add_child(body)
	_glow = OmniLight3D.new()
	_glow.position = Vector3(0.0, 1.9, 0.5)
	_glow.light_color = COLOR
	_glow.light_energy = 2.2
	_glow.omni_range = 5.0
	add_child(_glow)
	var breath := _glow.create_tween().set_loops()
	breath.tween_property(_glow, ^"light_energy", 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	breath.tween_property(_glow, ^"light_energy", 2.2, 1.3).set_trans(Tween.TRANS_SINE)
	_prompt = DungeonPrompt.new()
	_prompt.text = "LOOK INSIDE"
	_prompt.radius = 2.1
	_prompt.label_height = 2.6
	_prompt.enabled = false
	_prompt.used.connect(func(_player: PlayerBase) -> void: look())
	add_child(_prompt)


## Nobody reads in the middle of a fight.
func open_up() -> void:
	_prompt.enabled = not is_found


func look() -> void:
	if is_found:
		return
	is_found = true
	_prompt.enabled = false
	var first_time := StoryState.count(fact) == 0
	if StoryState.is_on():
		StoryState.record(fact)
		StoryState.save()
	RunPowers.find_seeds(seeds)
	PickupDrop.spawn(get_parent(), global_position + Vector3.UP * 0.8, seeds, PickupDrop.Look.SEED)
	SharedFx.burst(get_parent(), global_position + Vector3.UP * 1.3, SharedFx.GLOW, COLOR, 16, 1.6, 1.4, 0.26, -1.4)
	SharedFx.burst(get_parent(), global_position + Vector3.UP * 1.3, SharedFx.PETAL, Color("#D8FFB0"), 12, 2.4, 1.3, 0.24, -0.6)
	found.emit(self, first_time)
