class_name PrismScarabEnemy
extends EnemyBase
## 15 — The Prism-Scarab (Floor 3 — Living Prism).
## Marches up behind a shell that shrugs off light hits, opens it and turns a cross of light.
## Hits on the open prism turn the light gold and send it the other way: then it burns the scarab's friends.
## Any beam that crosses it is split in three, and those pieces follow whoever turned it last.

signal turned
signal shell_flipped

const SPLITTER_GROUP := &"light_splitters"
const PRISM_HEIGHT := 0.95

@export var scarab_data: PrismScarabData
@export var free_on_death: bool = false

var vfx: PrismScarabVfx = null
var is_turned: bool = false
var is_open: bool = false
## Angle of the first beam (radians, world) and the way the cross spins.
var cross_yaw: float = 0.0
var spin_side: float = 1.0
var _turned_left: float = 0.0
var _open_hits: int = 0
var _poise: float = 0.0


func _on_enemy_ready() -> void:
	if scarab_data == null:
		scarab_data = PrismScarabData.new()
	add_to_group(SPLITTER_GROUP)
	vfx = PrismScarabVfx.new()
	vfx.name = "PrismScarabVfx"
	add_child(vfx)
	vfx.setup(self)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_turned and not is_open:
		_turned_left -= delta
		if _turned_left <= 0.0:
			is_turned = false


func is_engaged() -> bool:
	return sensor.is_aggroed and sensor.has_valid_target()


func open_prism() -> void:
	is_open = true
	is_turned = false
	_open_hits = 0
	spin_side = 1.0 if randf() < 0.5 else -1.0
	# The player always starts between two arms of the cross.
	var to_player := sensor.get_direction_to_target() if sensor.has_valid_target() else movement.get_forward()
	cross_yaw = atan2(-to_player.x, -to_player.z) + PI * 0.25


func close_prism() -> void:
	is_open = false
	is_turned = false


func get_cross() -> Array[GlassLight.Stretch]:
	var arms: Array[GlassLight.Stretch] = []
	var heart := global_position + Vector3(0.0, PRISM_HEIGHT, 0.0)
	for i in 4:
		var arm := GlassLight.Stretch.new()
		arm.from = heart
		arm.direction = Vector3.FORWARD.rotated(Vector3.UP, cross_yaw + PI * 0.5 * float(i))
		arm.length = GlassLight.get_free_length(self, heart, arm.direction, scarab_data.beam_length)
		arm.is_players = is_turned
		arms.append(arm)
	return arms


func spin(delta: float, share: float = 1.0) -> void:
	cross_yaw = wrapf(cross_yaw + deg_to_rad(scarab_data.spin_degrees_per_second) * spin_side * share * delta, -PI, PI)


func is_exposed() -> bool:
	return state_machine.get_current_state_name() == &"Stagger_Exposed"


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	if health.is_dead:
		return
	if is_exposed():
		health.damage_multiplier = scarab_data.exposed_damage_multiplier
	elif is_open:
		health.damage_multiplier = scarab_data.open_damage_multiplier
	else:
		health.damage_multiplier = scarab_data.shell_heavy_multiplier if hit_data.is_heavy() else scarab_data.shell_light_multiplier
	super._on_hurtbox_hit_received(hit_data)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if is_exposed():
		return
	var by := hit_data.source as Node if is_instance_valid(hit_data.source) else null
	var from_player := by != null and by.is_in_group(&"player")
	if is_open:
		if from_player and not is_turned:
			_open_hits += scarab_data.hits_to_turn if hit_data.is_heavy() else 1
			if _open_hits >= scarab_data.hits_to_turn:
				_turn()
				spin_side = -spin_side
		return
	if from_player:
		if not is_turned:
			_turn()
		_turned_left = scarab_data.turned_duration
	_poise += hit_data.poise_damage * (1.0 if hit_data.is_heavy() else 0.34)
	if _poise >= scarab_data.flip_poise:
		_poise = 0.0
		shell_flipped.emit()
		state_machine.transition_to(&"Stagger_Exposed", {}, true)
		return
	emit_vfx_event(&"deflect", {"direction": -hit_data.knockback_direction, "heavy": hit_data.is_heavy()})
	if state_machine.get_current_state_name() in [&"Idle", &"Move_March"]:
		state_machine.transition_to(&"Shell_Brace", {"heavy": hit_data.is_heavy()}, true)


func _turn() -> void:
	is_turned = true
	turned.emit()
	emit_vfx_event(&"turned")
