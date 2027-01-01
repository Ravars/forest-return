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
	BROKEN_SLUICE,
	OVERGROWN_GARDEN,
	DUNGEON_CHAMBER,
}

const COLOR_LOCKED := Color(1.0, 0.164706, 0.372549, 0.45) # Crimson
const COLOR_COMBAT_UNLOCKED := Color(0.52, 0.86, 0.46, 0.72) # Soft leaf green
const COLOR_HIDEOUT_UNLOCKED := Color(1.0, 0.78, 0.18, 0.88) # Warm Lantern Gold (Rat Hideout!)
const COLOR_BOSS_UNLOCKED := Color(1.0, 0.32, 0.08, 0.85) # Fiery Boss Orange-Crimson
const COLOR_NARROW_VENT_UNLOCKED := Color(1.0, 0.68, 0.22, 0.88)
const COLOR_BULKHEAD_UNLOCKED := Color(1.0, 0.45, 0.14, 0.90) # Ember Forge Orange (Blast Bulkhead!)
const COLOR_FORGE_UNLOCKED := Color(1.0, 0.54, 0.18, 0.90) # Warm Anvil Ember (Field Forge!)
const COLOR_SLUICE_UNLOCKED := Color(0.26, 0.92, 0.68, 0.90) # Hydroponics Emerald-Cyan (Broken Sluice!)
const COLOR_GARDEN_UNLOCKED := Color(0.32, 0.96, 0.52, 0.90) # Lush Greenhouse Emerald (Overgrown Garden!)
const COLOR_CHAMBER_UNLOCKED := Color(0.72, 0.52, 1.0, 0.92) # Violet: a big room to explore

const COLOR_DANGER_UNLOCKED := Color(1.0, 0.35, 0.24, 0.92) # Danger door: harder room, better reward

const HIDEOUT_SIGN := {"title": "RATS", "color": Color("#FFD27D"), "icon": preload("res://assets/ui/icon_scrap.svg")}
const VENT_SIGN := {"title": "NARROW VENT", "color": Color("#FFC04D"), "icon": preload("res://assets/ui/icon_ui_door.svg")}
const BULKHEAD_SIGN := {"title": "BLAST BULKHEAD", "color": Color("#FF8A3D"), "icon": preload("res://assets/ui/icon_charm_whetstone.svg")}
const BULKHEAD_OPEN_SIGN := {"title": "SEALED FOUNDRY", "color": Color("#FF8A3D"), "icon": preload("res://assets/ui/icon_ui_door.svg")}
const FORGE_SIGN := {"title": "FORGE", "color": Color("#FF9436"), "icon": preload("res://assets/ui/icon_charm_whetstone.svg")}
const SLUICE_SIGN := {"title": "BROKEN SLUICE", "color": Color("#5CF2A0"), "icon": preload("res://assets/ui/icon_power_sap.svg")}
const GARDEN_SIGN := {"title": "GARDEN", "color": Color("#5CF288"), "icon": preload("res://assets/ui/icon_power_sap.svg")}
const GRATE_SCENE := preload("res://assets/environment/floor1/kit/F1H_Wall_RatCrawlGrate_2m.glb")
const BULKHEAD_SCENE := preload("res://assets/environment/floor1/kit/F1H_Cover_ScrapBarricade_3m.glb")
const SLUICE_SCENE := preload("res://assets/environment/floor2/kit/F2P_AirlockGate.glb")

signal door_chosen(door: RoomExitDoor)
signal door_blocked(door: RoomExitDoor, player: PlayerBase)
signal bulkhead_shattered(door: RoomExitDoor)
## Lock state or destination changed; `color` is the beacon colour now shown.
signal look_changed(unlocked: bool, color: Color)

@export var door_id: StringName = &"ExitDoor_A"
@export var reward_id: StringName = &""
## A RoomDanger rule that waits in the room behind, or empty.
var danger_id: StringName = &""

@export var destination: DoorDestination = DoorDestination.COMBAT_ROOM
@export var trigger_size: Vector3 = Vector3(2.8, 2.5, 2.0)
@export var required_form_id: StringName = &""
@export var require_interact: bool = true

const UNLOCK_GRACE := 0.45

var is_unlocked: bool = false
var requires_charged_heavy_break: bool = false
var is_plate_broken: bool = false
var bulkhead_dents: int = 0
var _chosen: bool = false
var _unlock_grace: float = 0.0
var _beacon_mesh: MeshInstance3D = null
var _beacon_material: StandardMaterial3D = null
var _lamp: OmniLight3D = null
var _reward_sign: Node3D = null
var _interact_label: Label3D = null
var _vent_visuals: Node3D = null
var _bulkhead_visuals: Node3D = null
var _bulkhead_plate: Node3D = null
var _bulkhead_hurtbox: Hurtbox3D = null
var _sluice_visuals: Node3D = null
var _blocked_bodies: Dictionary = {}
var _standing_players: Array[PlayerBase] = []
var _interact_source_id: StringName = &""


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player layer
	monitorable = false
	monitoring = true
	_interact_source_id = StringName("exit_door_%d" % get_instance_id())

	_ensure_trigger_shape()
	_ensure_beacon_visual()
	_ensure_interact_prompt()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_unlocked(false)


func _exit_tree() -> void:
	_clear_all_standing_players()


func _physics_process(delta: float) -> void:
	if _unlock_grace > 0.0:
		_unlock_grace = maxf(_unlock_grace - delta, 0.0)
	if not _standing_players.is_empty():
		var still_valid: Array[PlayerBase] = []
		for p in _standing_players:
			if is_instance_valid(p) and p.is_inside_tree() and (p.health == null or not p.health.is_dead):
				still_valid.append(p)
			elif is_instance_valid(p):
				_unbind_standing_player(p)
		_standing_players = still_valid
		_refresh_interact_prompt()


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
	requires_charged_heavy_break = true
	is_plate_broken = false
	bulkhead_dents = 0
	if _bulkhead_visuals == null:
		_bulkhead_visuals = Node3D.new()
		_bulkhead_visuals.name = "BulkheadVisuals"
		add_child(_bulkhead_visuals)
		var plate := BULKHEAD_SCENE.instantiate() as Node3D
		if plate != null:
			plate.name = "BlastPlate"
			plate.position = Vector3(0.0, 0.0, -0.7)
			_bulkhead_visuals.add_child(plate)
			_bulkhead_plate = plate
		var light := OmniLight3D.new()
		light.name = "BulkheadEmberLight"
		light.position = Vector3(0.0, 1.5, -0.25)
		light.light_color = Color("#FF7A2E")
		light.light_energy = 2.2
		light.omni_range = 6.0
		_bulkhead_visuals.add_child(light)
		var hurtbox := Hurtbox3D.new()
		hurtbox.name = "BulkheadHurtbox"
		hurtbox.collision_layer = 64
		hurtbox.collision_mask = 0
		hurtbox.owner_entity = self
		var hcol := CollisionShape3D.new()
		var hbox := BoxShape3D.new()
		hbox.size = Vector3(3.0, 2.0, 1.8)
		hcol.shape = hbox
		hcol.position = Vector3(0.0, 1.0, -0.2)
		hurtbox.add_child(hcol)
		hurtbox.hit_received.connect(_on_bulkhead_hit)
		add_child(hurtbox)
		_bulkhead_hurtbox = hurtbox
	show_sign(BULKHEAD_SIGN)
	_refresh_beacon_color()


## Called when a player strikes the Blast Bulkhead plate. Only Tank's fully charged heavy breaks it.
func _on_bulkhead_hit(hit: HitData) -> void:
	if not requires_charged_heavy_break or is_plate_broken or hit == null or not (hit.source is PlayerBase):
		return
	var p := hit.source as PlayerBase
	if not is_unlocked:
		if is_inside_tree():
			FloatingDamageNumber3D.spawn_text(get_parent(), global_position + Vector3.UP * 1.9, "CLEAR ROOM FIRST", Color("#FF9E2C"), 0.9)
		return
	if p.stats != null and p.stats.form_id == PlayerForms.TANK and hit.is_fully_charged:
		shatter_bulkhead()
		return
	# Lighter hits ring and leave a dent without opening the door.
	bulkhead_dents += 1
	_shake_bulkhead()
	if is_inside_tree():
		var host := get_parent() if get_parent() != null else self
		SharedFx.burst(host, global_position + Vector3(0.0, 1.1, 0.2), SharedFx.SPARK, Color("#FFD071"), 8, 5.2, 0.35, 0.16, 10.0, Vector3(0.0, 0.4, 0.8), 65.0)
		var msg := "RING! CHARGE HEAVY BLOW" if (p.stats != null and p.stats.form_id == PlayerForms.TANK) else "CLANG! TOO THICK"
		FloatingDamageNumber3D.spawn_text(host, global_position + Vector3.UP * 2.0, msg, Color("#FF9E2C"), 0.95)
	if p.stats == null or p.stats.form_id != PlayerForms.TANK:
		door_blocked.emit(self, p)


func shatter_bulkhead() -> void:
	if is_plate_broken:
		return
	is_plate_broken = true
	if _bulkhead_hurtbox != null:
		_bulkhead_hurtbox.set_active(false)
	if _bulkhead_plate != null:
		_bulkhead_plate.visible = false
	if is_inside_tree():
		var host := get_parent() if get_parent() != null else self
		var at := global_position + Vector3(0.0, 1.0, 0.1)
		SharedFx.burst(host, at, SharedFx.SHARD, Color("#D8A86E"), 24, 6.8, 0.75, 0.24, 14.0, Vector3(0.0, 0.45, 0.85), 75.0)
		SharedFx.burst(host, at, SharedFx.SPARK, Color("#FF9436"), 14, 6.2, 0.45, 0.18, 9.0, Vector3(0.0, 0.5, 0.6), 70.0)
		SharedFx.dust_ring(host, global_position + Vector3(0.0, 0.08, 0.2), 1.8, Color(0.55, 0.48, 0.40, 0.65), 12, 2.4, 0.75, 0.55)
	_blocked_bodies.clear()
	show_sign(BULKHEAD_OPEN_SIGN)
	bulkhead_shattered.emit(self)
	if is_unlocked and is_inside_tree():
		for body in get_overlapping_bodies():
			_on_body_entered(body)


func _shake_bulkhead() -> void:
	if _bulkhead_plate == null:
		return
	var tw := create_tween()
	for x: float in [0.07, -0.06, 0.04, 0.0]:
		tw.tween_property(_bulkhead_plate, ^"position:x", x, 0.03)


func configure_broken_sluice() -> void:
	destination = DoorDestination.BROKEN_SLUICE
	required_form_id = PlayerForms.STALKER
	if _sluice_visuals == null:
		_sluice_visuals = Node3D.new()
		_sluice_visuals.name = "SluiceVisuals"
		add_child(_sluice_visuals)
		var gate := SLUICE_SCENE.instantiate() as Node3D
		if gate != null:
			gate.name = "SluiceAirlock"
			gate.position = Vector3(0.0, 0.0, -0.7)
			_sluice_visuals.add_child(gate)
		var light := OmniLight3D.new()
		light.name = "SluiceHydroLight"
		light.position = Vector3(0.0, 1.5, -0.25)
		light.light_color = Color("#48F0A8")
		light.light_energy = 2.2
		light.omni_range = 6.0
		_sluice_visuals.add_child(light)
	show_sign(SLUICE_SIGN)
	_refresh_beacon_color()


func set_destination(dest: DoorDestination) -> void:
	destination = dest
	_refresh_beacon_color()


func set_reward(id: StringName) -> void:
	reward_id = id
	danger_id = &""
	show_sign(RunRewards.INFO[id] if id != &"" else {})
	_refresh_beacon_color()


## Call after set_reward(): adds the rule and what it pays to the sign, and turns the door red.
func set_danger(id: StringName) -> void:
	danger_id = id
	_refresh_beacon_color()
	if id == &"" or _reward_sign == null:
		return
	_add_note("DANGER: %s\nPOWER OF LEVEL %d OR MORE\n+%d RUST" % [RoomDanger.INFO[id]["title"], RoomDanger.REWARD_LEVEL, RunRust.DANGER_DOOR], RoomDanger.COLOR)


## The door to the floor's big room: what it gives, and that it is a longer way.
func set_chamber(reward: StringName, title: String) -> void:
	set_reward(reward)
	_add_note("%s\nBIG ROOM TO EXPLORE\nPOWER OF LEVEL %d OR MORE" % [title, RoomDanger.REWARD_LEVEL], Color(COLOR_CHAMBER_UNLOCKED, 1.0))


func _add_note(text: String, color: Color) -> void:
	var label := RewardPod.make_label(text, color)
	label.font_size = 56
	label.position.y = 1.3
	_reward_sign.add_child(label)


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
	_unlock_grace = UNLOCK_GRACE if unlocked else 0.0
	if not unlocked:
		_clear_all_standing_players()
	_refresh_beacon_color()

	# If player is already standing in the trigger when the door unlocks, show the interact prompt
	# (never auto-enter, so players don't accidentally leave before looting!).
	if is_unlocked and is_inside_tree():
		for body in get_overlapping_bodies():
			_on_body_entered(body)
	_refresh_interact_prompt()


func _refresh_beacon_color() -> void:
	if _beacon_material == null:
		return
	_pick_beacon_color()
	_lamp.light_color = Color(_beacon_material.albedo_color, 1.0)
	_lamp.visible = is_unlocked
	if is_unlocked and is_inside_tree():
		create_tween().tween_property(_lamp, ^"light_energy", 1.1, 0.5)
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
		DoorDestination.BROKEN_SLUICE:
			_beacon_material.albedo_color = COLOR_SLUICE_UNLOCKED
		DoorDestination.OVERGROWN_GARDEN:
			_beacon_material.albedo_color = COLOR_GARDEN_UNLOCKED
		DoorDestination.DUNGEON_CHAMBER:
			_beacon_material.albedo_color = COLOR_CHAMBER_UNLOCKED
		_:
			_beacon_material.albedo_color = COLOR_COMBAT_UNLOCKED if danger_id == &"" else COLOR_DANGER_UNLOCKED


func _on_body_entered(body: Node3D) -> void:
	if not is_unlocked or _chosen or body == null or not body.is_in_group(&"player"):
		return
	var p := body as PlayerBase
	if p == null:
		return
	if not require_interact:
		_try_choose_for_body(p)
		return
	if _is_blocked_for_player(p):
		if not _blocked_bodies.has(p):
			_blocked_bodies[p] = true
			door_blocked.emit(self, p)
		return
	_bind_standing_player(p)
	_refresh_interact_prompt()


func _on_body_exited(body: Node3D) -> void:
	_blocked_bodies.erase(body)
	if body is PlayerBase:
		_unbind_standing_player(body as PlayerBase)
		_refresh_interact_prompt()


func interact(player: PlayerBase) -> bool:
	if not is_unlocked or _chosen or player == null:
		return false
	if _is_blocked_for_player(player):
		if not _blocked_bodies.has(player):
			_blocked_bodies[player] = true
			door_blocked.emit(self, player)
		return false
	_try_choose_for_body(player)
	return _chosen


func _on_player_interact(player: PlayerBase) -> void:
	if _unlock_grace > 0.0 or not is_unlocked or _chosen:
		return
	if not _standing_players.has(player):
		return
	interact(player)


func _is_blocked_for_player(p: PlayerBase) -> bool:
	if required_form_id != &"":
		if p == null or p.stats == null or p.stats.form_id != required_form_id:
			return true
	if requires_charged_heavy_break and not is_plate_broken:
		return true
	return false


func _bind_standing_player(p: PlayerBase) -> void:
	if _standing_players.has(p) or p.input_controller == null:
		return
	_standing_players.append(p)
	p.input_controller.set_interact_source(_interact_source_id, true)
	var cb := _on_player_interact.bind(p)
	if not p.input_controller.interact_pressed.is_connected(cb):
		p.input_controller.interact_pressed.connect(cb)


func _unbind_standing_player(p: PlayerBase) -> void:
	_standing_players.erase(p)
	if not is_instance_valid(p) or p.input_controller == null:
		return
	p.input_controller.set_interact_source(_interact_source_id, false)
	var cb := _on_player_interact.bind(p)
	if p.input_controller.interact_pressed.is_connected(cb):
		p.input_controller.interact_pressed.disconnect(cb)


func _clear_all_standing_players() -> void:
	for p in _standing_players.duplicate():
		_unbind_standing_player(p)
	_standing_players.clear()
	_refresh_interact_prompt()


func _refresh_interact_prompt() -> void:
	if _interact_label == null:
		return
	var show := is_unlocked and not _chosen and require_interact and not _standing_players.is_empty()
	_interact_label.visible = show
	if not show:
		return
	var p := _standing_players[0]
	var key_hint := "[E / CLICK]"
	if is_instance_valid(p) and PlayerInputController.shows_joypad_hints(self, p.player_index):
		key_hint = "[X / LB]"
	_interact_label.text = "%s  ENTER" % key_hint


func _ensure_interact_prompt() -> void:
	if _interact_label != null:
		return
	_interact_label = WorldSign3D.make_label("[E / CLICK]  ENTER", Color("#FFD071"))
	_interact_label.position = Vector3(0.0, 1.35, 0.35)
	_interact_label.font_size = 38
	_interact_label.visible = false
	add_child(_interact_label)


func _try_choose_for_body(body: Node3D) -> void:
	if not is_unlocked or _chosen or body == null:
		return
	if not body.is_in_group(&"player"):
		return
	var p := body as PlayerBase
	if _is_blocked_for_player(p):
		if not _blocked_bodies.has(body):
			_blocked_bodies[body] = true
			door_blocked.emit(self, p)
		return
	_chosen = true
	_clear_all_standing_players()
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
	# A thin lit sill: the gate, its lamps and the sign say the rest.
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.3, 0.03, 0.07)
	_beacon_material = StandardMaterial3D.new()
	_beacon_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beacon_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = _beacon_material
	_beacon_mesh.mesh = mesh
	_beacon_mesh.position = Vector3(0.0, 0.03, 0.0)
	add_child(_beacon_mesh)
	_lamp = OmniLight3D.new()
	_lamp.name = "DoorLamp"
	_lamp.position = Vector3(0.0, 1.9, 0.35)
	_lamp.omni_range = 3.6
	_lamp.light_energy = 0.0
	add_child(_lamp)
