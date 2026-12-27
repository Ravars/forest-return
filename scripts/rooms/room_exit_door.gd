class_name RoomExitDoor
extends Area3D
## Interactive exit trigger placed at each room's ExitDoor_*_Marker.
## Starts locked during combat and unlocks once all enemies are defeated.
## `reward_id` is what the room behind it holds (see RunRewards); it is shown above the open door.

enum DoorDestination {
	COMBAT_ROOM,
	RAT_HIDEOUT,
	BOSS_ARENA,
	NARROW_VENT,
	BLAST_BULKHEAD,
	FIELD_FORGE,
}

const COLOR_LOCKED := Color(1.0, 0.164706, 0.372549, 0.45) # Crimson
const COLOR_COMBAT_UNLOCKED := Color(0.301961, 1.0, 0.2, 0.72) # Living Emerald Green
const COLOR_HIDEOUT_UNLOCKED := Color(1.0, 0.78, 0.18, 0.88) # Warm Lantern Gold (Rat Hideout!)
const COLOR_BOSS_UNLOCKED := Color(1.0, 0.32, 0.08, 0.85) # Fiery Boss Orange-Crimson
const COLOR_NARROW_VENT_UNLOCKED := Color(1.0, 0.68, 0.22, 0.88)
const COLOR_BULKHEAD_UNLOCKED := Color(1.0, 0.45, 0.14, 0.90) # Ember Forge Orange (Blast Bulkhead!)
const COLOR_FORGE_UNLOCKED := Color(1.0, 0.54, 0.18, 0.90) # Warm Anvil Ember (Field Forge!)

const HIDEOUT_SIGN := {"title": "RATS", "color": Color("#FFD27D"), "icon": preload("res://assets/ui/icon_scrap.svg")}
const VENT_SIGN := {"title": "NARROW VENT", "color": Color("#FFC04D"), "icon": preload("res://assets/ui/icon_ui_door.svg")}
const BULKHEAD_SIGN := {"title": "BLAST BULKHEAD", "color": Color("#FF8A3D"), "icon": preload("res://assets/ui/icon_charm_whetstone.svg")}
const FORGE_SIGN := {"title": "FORGE", "color": Color("#FF9436"), "icon": preload("res://assets/ui/icon_charm_whetstone.svg")}
const GRATE_SCENE := preload("res://assets/environment/floor1/kit/F1H_Wall_RatCrawlGrate_2m.glb")
const BULKHEAD_SCENE := preload("res://assets/environment/floor1/kit/F1H_Cover_ScrapBarricade_3m.glb")

signal door_chosen(door: RoomExitDoor)
signal door_blocked(door: RoomExitDoor, player: PlayerBase)
## Lock state or destination changed; `color` is the beacon colour now shown.
signal look_changed(unlocked: bool, color: Color)

@export var door_id: StringName = &"ExitDoor_A"
@export var reward_id: StringName = &""
@export var destination: DoorDestination = DoorDestination.COMBAT_ROOM
@export var trigger_size: Vector3 = Vector3(2.8, 2.5, 2.0)
@export var required_form_id: StringName = &""

var is_unlocked: bool = false
var _chosen: bool = false
var _beacon_mesh: MeshInstance3D = null
var _beacon_material: StandardMaterial3D = null
var _reward_sign: Node3D = null
var _vent_visuals: Node3D = null
var _bulkhead_visuals: Node3D = null
var _blocked_bodies: Dictionary = {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player layer
	monitorable = false
	monitoring = true

	_ensure_trigger_shape()
	_ensure_beacon_visual()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_unlocked(false)


func configure_narrow_vent() -> void:
	destination = DoorDestination.NARROW_VENT
	required_form_id = PlayerForms.SPROUT
	if _vent_visuals == null:
		_vent_visuals = Node3D.new()
		_vent_visuals.name = "VentVisuals"
		add_child(_vent_visuals)
		var grate := GRATE_SCENE.instantiate() as Node3D
		if grate != null:
			grate.name = "RatCrawlGrate"
			grate.position = Vector3(0.0, 0.0, -0.7)
			_vent_visuals.add_child(grate)
		var light := OmniLight3D.new()
		light.name = "VentWarmLight"
		light.position = Vector3(0.0, 1.4, -0.3)
		light.light_color = Color("#FFA844")
		light.light_energy = 2.0
		light.omni_range = 5.5
		_vent_visuals.add_child(light)
	show_sign(VENT_SIGN)
	_refresh_beacon_color()


func configure_blast_bulkhead() -> void:
	destination = DoorDestination.BLAST_BULKHEAD
	required_form_id = PlayerForms.TANK
	if _bulkhead_visuals == null:
		_bulkhead_visuals = Node3D.new()
		_bulkhead_visuals.name = "BulkheadVisuals"
		add_child(_bulkhead_visuals)
		var plate := BULKHEAD_SCENE.instantiate() as Node3D
		if plate != null:
			plate.name = "BlastPlate"
			plate.position = Vector3(0.0, 0.0, -0.7)
			_bulkhead_visuals.add_child(plate)
		var light := OmniLight3D.new()
		light.name = "BulkheadEmberLight"
		light.position = Vector3(0.0, 1.5, -0.25)
		light.light_color = Color("#FF7A2E")
		light.light_energy = 2.2
		light.omni_range = 6.0
		_bulkhead_visuals.add_child(light)
	show_sign(BULKHEAD_SIGN)
	_refresh_beacon_color()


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
	_blocked_bodies.clear()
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
		DoorDestination.NARROW_VENT:
			_beacon_material.albedo_color = COLOR_NARROW_VENT_UNLOCKED
		DoorDestination.BLAST_BULKHEAD:
			_beacon_material.albedo_color = COLOR_BULKHEAD_UNLOCKED
		DoorDestination.FIELD_FORGE:
			_beacon_material.albedo_color = COLOR_FORGE_UNLOCKED
		_:
			_beacon_material.albedo_color = COLOR_COMBAT_UNLOCKED


func _on_body_entered(body: Node3D) -> void:
	_try_choose_for_body(body)


func _on_body_exited(body: Node3D) -> void:
	_blocked_bodies.erase(body)


func _try_choose_for_body(body: Node3D) -> void:
	if not is_unlocked or _chosen or body == null:
		return
	if not body.is_in_group(&"player"):
		return
	if required_form_id != &"":
		var p := body as PlayerBase
		if p == null or p.stats == null or p.stats.form_id != required_form_id:
			if not _blocked_bodies.has(body):
				_blocked_bodies[body] = true
				door_blocked.emit(self, p)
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
