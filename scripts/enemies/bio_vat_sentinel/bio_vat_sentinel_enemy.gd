class_name BioVatSentinelEnemy
extends EnemyBase
## 14 — The Bio-Vat Sentinel (Floor 3 — Beam Turret).
## Draws a fan on the floor, then swings a beam across it. The beam cuts its own friends too, and a
## Prism-Scarab in the way splits it. Breaking the vat floods and shocks everything round it, and stuns it.

signal vat_broken
signal beam_started(side: float)

const EYE_HEIGHT := 0.92
const EYE_FORWARD := 0.8

@export var sentinel_data: BioVatSentinelData
@export var free_on_death: bool = false

var vfx: BioVatSentinelVfx = null
var is_broken: bool = false
## +1: the beam starts on the sentinel's left and swings right. -1: the other way.
var sweep_side: float = 1.0

static var _last_charge_frame: int = -100000


func _on_enemy_ready() -> void:
	if sentinel_data == null:
		sentinel_data = BioVatSentinelData.new()
	health.threshold_ratios = [0.5]
	health.threshold_crossed.connect(func(_ratio: float) -> void: break_vat.call_deferred())
	vfx = BioVatSentinelVfx.new()
	vfx.name = "BioVatSentinelVfx"
	add_child(vfx)
	vfx.setup(self)


func is_engaged() -> bool:
	return sensor.is_aggroed and sensor.has_valid_target()


func get_eye_position(yaw: float = 0.0) -> Vector3:
	return global_position + Vector3(0.0, EYE_HEIGHT, 0.0) + get_beam_direction(yaw) * EYE_FORWARD


func get_beam_direction(yaw: float) -> Vector3:
	return movement.get_forward().rotated(Vector3.UP, yaw)


## Where the beam points `t` (0 to 1) of the way through its swing.
func get_sweep_yaw(t: float) -> float:
	var half := deg_to_rad(sentinel_data.sweep_arc_degrees * 0.5)
	return lerpf(half, -half, t) * sweep_side


func trace_beam(yaw: float) -> Array[GlassLight.Stretch]:
	# Traced from the middle of the body, so cover right against the lens still stops it.
	return GlassLight.trace(self, global_position + Vector3(0.0, EYE_HEIGHT, 0.0), get_beam_direction(yaw), sentinel_data.beam_range)


func can_see_target() -> bool:
	if not sensor.has_valid_target():
		return false
	var eye := global_position + Vector3(0.0, EYE_HEIGHT, 0.0)
	return MirrorPath.is_clear(self, eye, sensor.target.global_position + Vector3(0.0, EYE_HEIGHT, 0.0))


func can_charge() -> bool:
	var since := float(Engine.get_physics_frames() - _last_charge_frame) / float(Engine.physics_ticks_per_second)
	return is_engaged() and is_attack_ready() and since >= sentinel_data.shared_gap and sensor.get_distance_to_target() <= sentinel_data.fire_distance and can_see_target()


func note_charge() -> void:
	_last_charge_frame = Engine.get_physics_frames()


func turn_towards(direction: Vector3, max_radians: float) -> void:
	if direction.length_squared() > 0.0001:
		rotation.y = rotate_toward(rotation.y, atan2(-direction.x, -direction.z), max_radians)


func get_rest_scale() -> float:
	return sentinel_data.broken_rest_scale if is_broken else 1.0


func break_vat() -> void:
	if is_broken or health.is_dead:
		return
	is_broken = true
	vfx.show_broken()
	var flood := VatFlood.new()
	flood.setup(sentinel_data)
	flood.position = position
	get_parent().add_child(flood)
	flood.shock(self)
	vat_broken.emit()
	state_machine.transition_to(&"Vat_Break", {}, true)


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	var state := state_machine.get_current_state_name()
	# The lid stands open while it vents: one heavy hit goes straight through the glass.
	if state == &"Laser_Cooldown" and hit_data.is_heavy() and not is_broken:
		break_vat()
		return
	if state in [&"Laser_Sweep", &"Laser_Cooldown", &"Vat_Break", &"Hit_React"]:
		return
	if hit_data.is_heavy() or state in [&"Idle", &"Aim_Track", &"Tripod_Walk"]:
		state_machine.transition_to(&"Hit_React", {"heavy": hit_data.is_heavy(), "direction": hit_data.knockback_direction, "force": hit_data.knockback_force}, true)
