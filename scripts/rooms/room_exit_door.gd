class_name RoomExitDoor
extends Area3D
## Interactive exit trigger placed at each room's ExitDoor_*_Marker.
## Starts locked during combat and unlocks once all enemies are defeated.
## `reward_id` is what the room behind it holds (see RunRewards); it is shown above the open door.

enum DoorDestination {
	COMBAT_ROOM,
	RAT_HIDEOUT,
	BOSS_ARENA,
}

const COLOR_LOCKED := Color(1.0, 0.164706, 0.372549, 0.45) # Crimson
const COLOR_COMBAT_UNLOCKED := Color(0.301961, 1.0, 0.2, 0.72) # Living Emerald Green
const COLOR_HIDEOUT_UNLOCKED := Color(1.0, 0.78, 0.18, 0.88) # Warm Lantern Gold (Rat Hideout!)
const COLOR_BOSS_UNLOCKED := Color(1.0, 0.32, 0.08, 0.85) # Fiery Boss Orange-Crimson

const HIDEOUT_SIGN := {"title": "RATS", "color": Color("#FFD27D"), "icon": preload("res://assets/ui/icon_scrap.svg")}

signal door_chosen(door: RoomExitDoor)
## Lock state or destination changed; `color` is the beacon colour now shown.
signal look_changed(unlocked: bool, color: Color)

@export var door_id: StringName = &"ExitDoor_A"
@export var reward_id: StringName = &""
@export var destination: DoorDestination = DoorDestination.COMBAT_ROOM
@export var trigger_size: Vector3 = Vector3(2.8, 2.5, 2.0)

var is_unlocked: bool = false
var _chosen: bool = false
var _beacon_mesh: MeshInstance3D = null
var _beacon_material: StandardMaterial3D = null
var _reward_sign: Node3D = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player layer
	monitorable = false
	monitoring = true

	_ensure_trigger_shape()
	_ensure_beacon_visual()
	body_entered.connect(_on_body_entered)
	set_unlocked(false)


func set_destination(dest: DoorDestination) -> void:
	destination = dest
	_refresh_beacon_color()


func set_reward(id: StringName) -> void:
	reward_id = id
	show_sign(RunRewards.INFO[id] if id != &"" else {})


## `info` holds title, color and icon. Empty takes the sign down.
func show_sign(info: Dictionary) -> void:
	if _reward_sign != null:
		_reward_sign.queue_free()
		_reward_sign = null
	if info.is_empty():
		return
	_reward_sign = Node3D.new()
	_reward_sign.name = "RewardSign"
	_reward_sign.position = Vector3(0.0, 2.5, 0.0)
	var label := RewardPod.make_label(info["title"], info["color"])
	label.position.y = -0.85
	_reward_sign.add_child(label)
	_reward_sign.add_child(RewardPod.make_icon(info["icon"], 1.1))
	add_child(_reward_sign)
	_reward_sign.visible = is_unlocked


func set_unlocked(unlocked: bool) -> void:
	is_unlocked = unlocked
	if _reward_sign != null:
		_reward_sign.visible = unlocked
	_chosen = false
	_refresh_beacon_color()

	# If player is already standing in the trigger when the door unlocks, trigger cleanly.
	if is_unlocked and is_inside_tree():
		for body in get_overlapping_bodies():
			_try_choose_for_body(body)


func _refresh_beacon_color() -> void:
	if _beacon_material == null:
		return
	_pick_beacon_color()
	look_changed.emit(is_unlocked, Color(_beacon_material.albedo_color, 1.0))


func _pick_beacon_color() -> void:
	if not is_unlocked:
		_beacon_material.albedo_color = COLOR_LOCKED
		return
	match destination:
		DoorDestination.RAT_HIDEOUT:
			_beacon_material.albedo_color = COLOR_HIDEOUT_UNLOCKED
		DoorDestination.BOSS_ARENA:
			_beacon_material.albedo_color = COLOR_BOSS_UNLOCKED
		_:
			_beacon_material.albedo_color = COLOR_COMBAT_UNLOCKED


func _on_body_entered(body: Node3D) -> void:
	_try_choose_for_body(body)


func _try_choose_for_body(body: Node3D) -> void:
	if not is_unlocked or _chosen or body == null:
		return
	if not body.is_in_group(&"player"):
		return
	_chosen = true
	door_chosen.emit(self)


func _ensure_trigger_shape() -> void:
	if has_node("CollisionShape3D"):
		return
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var box := BoxShape3D.new()
	box.size = trigger_size
	col.shape = box
	col.position = Vector3(0.0, trigger_size.y * 0.5, 0.0)
	add_child(col)


func _ensure_beacon_visual() -> void:
	if has_node("DoorBeacon"):
		return
	_beacon_mesh = MeshInstance3D.new()
	_beacon_mesh.name = "DoorBeacon"
	_beacon_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.05
	mesh.bottom_radius = 1.05
	mesh.height = 0.06
	_beacon_material = StandardMaterial3D.new()
	_beacon_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = _beacon_material
	_beacon_mesh.mesh = mesh
	_beacon_mesh.position = Vector3(0.0, 0.05, 0.0)
	add_child(_beacon_mesh)
