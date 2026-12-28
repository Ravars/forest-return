@tool
class_name RatNpc
extends StaticBody3D
## A rat that lives somewhere: goes about its habit, turns to a player who comes near and greets them once.

signal player_came_near(player: Node3D)
signal player_left(player: Node3D)

## What the rat does for players in a run. RatServiceFlow opens the matching screen.
enum Service { NONE, SHOP, REST, TRADE, FORGE, GARDEN, ANVIL }

const LOOK_AROUND := &"Idle_Sniff"
const SERVICE_GROUP := &"rat_service"
const SERVICE_SIGNS := {
	Service.SHOP: {"title": "SHOP", "icon": preload("res://assets/ui/icon_scrap.svg")},
	Service.REST: {"title": "REST", "icon": preload("res://assets/ui/icon_power_heartwood.svg")},
	Service.TRADE: {"title": "TRADE", "icon": preload("res://assets/ui/icon_trade.svg")},
	Service.FORGE: {"title": "FORGE", "icon": preload("res://assets/ui/icon_charm_whetstone.svg")},
	Service.GARDEN: {"title": "GARDEN", "icon": preload("res://assets/ui/icon_power_sap.svg")},
	Service.ANVIL: {"title": "ANVIL", "icon": preload("res://assets/ui/icon_charm_whetstone.svg")},
}

@export var outfit: RatOutfit:
	set(value):
		outfit = value
		if is_node_ready():
			_apply()
## Leave empty to use the outfit's own habit.
@export var activity: StringName = &""
@export var service: Service = Service.NONE
## Optional StoryState facts controlling Hub presence for Rat Rescue quests.
@export var quest_active_fact: StringName = &""
@export var rescued_fact: StringName = &""
## Whether this rat is visible in the Hub before its rescue quest becomes active.
@export var starts_in_hub: bool = true
@export_range(0.0, 10.0, 0.1) var notice_distance: float = 3.4
@export var turns_to_player: bool = true
@export_range(0.5, 20.0, 0.5) var turn_speed: float = 6.0

@onready var rat: RatCharacter = $RatCharacter
@onready var _shape: CollisionShape3D = $CollisionShape3D

var near_player: Node3D = null
var _home_yaw: float = 0.0
var _next_look: float = 0.0
var _last_position: float = 0.0
var _voice: AudioStreamPlayer3D = null
var _service_sign_nodes: Array[Node] = []


## Enables or disables a service on this rat at runtime (e.g. Blacksmith's Anvil once rescued).
func set_service_runtime(new_service: Service) -> void:
	if service == new_service and (new_service == Service.NONE or is_in_group(SERVICE_GROUP)):
		return
	service = new_service
	for n in _service_sign_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_service_sign_nodes.clear()
	if service != Service.NONE:
		if not is_in_group(SERVICE_GROUP):
			add_to_group(SERVICE_GROUP)
		if is_node_ready():
			_hang_sign()
	else:
		if is_in_group(SERVICE_GROUP):
			remove_from_group(SERVICE_GROUP)


func _ready() -> void:
	_apply()
	if Engine.is_editor_hint():
		set_physics_process(false)
		return
	if rescued_fact != &"" and not is_in_group(&"hub_rats") and StoryState.is_on() and StoryState.count(rescued_fact) == 0:
		visible = false
		process_mode = Node.PROCESS_MODE_DISABLED
		if _shape != null:
			_shape.disabled = true
		return
	_home_yaw = rat.rotation.y
	_next_look = randf_range(4.0, 9.0)
	rat.clip_finished.connect(_on_clip_finished)
	if service != Service.NONE:
		add_to_group(SERVICE_GROUP)
		_hang_sign()
	if outfit != null and outfit.work_sound != null:
		_voice = AudioStreamPlayer3D.new()
		_voice.stream = outfit.work_sound
		_voice.volume_db = -10.0
		_voice.max_distance = 16.0
		_voice.position.y = 0.7
		add_child(_voice)


func _apply() -> void:
	if outfit == null:
		return
	rat.outfit = outfit
	_shape.scale = Vector3.ONE
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28 * outfit.height
	capsule.height = 1.4 * outfit.height
	_shape.shape = capsule
	_shape.position.y = capsule.height * 0.5
	rest()


func _hang_sign() -> void:
	var info: Dictionary = SERVICE_SIGNS[service]
	var icon := WorldSign3D.make_icon(info["icon"], 0.55)
	icon.position.y = 2.75
	add_child(icon)
	var label := WorldSign3D.make_label(info["title"], UITokens.ACCENT_LANTERN_GLOW)
	label.position.y = 2.25
	add_child(label)
	_service_sign_nodes = [icon, label]
	var bob := create_tween().set_loops()
	bob.tween_property(icon, ^"position:y", 2.87, 0.9).set_trans(Tween.TRANS_SINE)
	bob.tween_property(icon, ^"position:y", 2.75, 0.9).set_trans(Tween.TRANS_SINE)


## After a good deal.
func thank() -> void:
	rat.play(outfit.greet_clip if outfit.greet_clip != &"" else &"Talk")


## Back to its habit.
func rest() -> void:
	rat.play(activity if activity != &"" else outfit.idle_clip, 0.25)


func _physics_process(delta: float) -> void:
	if outfit == null:
		return
	_watch_player()
	var wanted := _home_yaw
	if near_player != null and turns_to_player:
		var to_player := global_basis.inverse() * (near_player.global_position - global_position)
		wanted = atan2(-to_player.x, -to_player.z)
	rat.rotation.y = lerp_angle(rat.rotation.y, wanted, clampf(turn_speed * delta, 0.0, 1.0))
	if near_player == null and outfit.hands == RatOutfit.Hands.FREE and rat.get_clip() == &"Idle":
		_next_look -= delta
		if _next_look <= 0.0:
			_next_look = randf_range(5.0, 11.0)
			rat.play(LOOK_AROUND)
	_sound_work()


func _watch_player() -> void:
	var found: Node3D = null
	var reach := notice_distance + (1.0 if near_player != null else 0.0)
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		if player != null and player.global_position.distance_to(global_position) <= reach:
			found = player
			break
	if found == near_player:
		return
	var before := near_player
	near_player = found
	if found != null:
		if before == null and outfit.greet_clip != &"":
			rat.play(outfit.greet_clip)
		player_came_near.emit(found)
	else:
		rest()
		player_left.emit(before)


func _on_clip_finished(_clip: StringName) -> void:
	if near_player == null:
		rest()
	else:
		rat.play([&"Idle", &"Idle_Carry", &"Guard"][outfit.hands] if outfit.idle_clip.begins_with("Work_") else outfit.idle_clip, 0.25)


func _sound_work() -> void:
	if _voice == null or rat.get_clip() != outfit.idle_clip:
		return
	var at := rat.animation_player.current_animation_position
	if at >= outfit.work_sound_time and (_last_position < outfit.work_sound_time or _last_position > at):
		_voice.pitch_scale = randf_range(0.94, 1.08)
		_voice.play()
	_last_position = at
