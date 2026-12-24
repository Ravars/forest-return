class_name TendrilSnapState
extends EnemyState
## Rears back over a marked lane, slams its trap down on it and is stuck there for a while.


enum Step { WINDUP, STRIKE, STUCK, FREE }

const HIT_AT := 0.10
const STRIKE_TIME := 0.35
const FREE_TIME := 0.45
## The lane stops following the player this long before the bite.
const LOCK_TIME := 0.3
const STUCK_DAMAGE_MULTIPLIER := 1.5

var _step: Step = Step.WINDUP
var _time: float = 0.0
var _bitten: bool = false
var _lane: Node3D = null


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var tendril := enemy as SovereignTendril
	_go(Step.WINDUP)
	_bitten = false
	tendril.anim_controller.play_scaled_to_duration(&"Snap_Windup", tendril.boss_data.tendril_snap_windup, 0.08, true)
	var ahead := Vector3(0.0, 0.08, -tendril.boss_data.tendril_reach)
	_lane = CentipedeFx.lane(tendril, PackedVector3Array([Vector3(0.0, 0.08, -0.3), ahead * 0.5, ahead]), tendril.boss_data.tendril_snap_width, tendril.boss_data.tendril_snap_windup, LightPainter.COLOR_HOT)
	# The lane was laid out along -Z; hang it on the tendril so it turns with it.
	_lane.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, -0.3))


func exit() -> void:
	enemy.health.damage_multiplier = 1.0
	if is_instance_valid(_lane):
		_lane.queue_free()


func physics_update(delta: float) -> void:
	var tendril := enemy as SovereignTendril
	var data := tendril.boss_data
	_time += delta
	tendril.movement.stop_horizontal()
	match _step:
		Step.WINDUP:
			if _time < data.tendril_snap_windup - LOCK_TIME and tendril.sensor.has_valid_target():
				tendril.movement.face_direction(tendril.sensor.get_direction_to_target(), delta)
			if _time >= data.tendril_snap_windup:
				_go(Step.STRIKE)
				tendril.anim_controller.play(&"Snap_Strike", 0.02, 1.0, true)
		Step.STRIKE:
			if not _bitten and _time >= HIT_AT:
				_bitten = true
				_bite(tendril)
			if _time >= STRIKE_TIME:
				_go(Step.STUCK)
				tendril.health.damage_multiplier = STUCK_DAMAGE_MULTIPLIER
				tendril.anim_controller.play(&"Stuck_Loop", 0.05, 1.0, true)
		Step.STUCK:
			if _time >= data.tendril_stuck_time:
				_go(Step.FREE)
				tendril.anim_controller.play(&"Pull_Free", 0.05, 1.0, true)
		Step.FREE:
			if _time >= FREE_TIME:
				tendril.start_attack_cooldown(data.tendril_rest_time)
				state_machine.transition_to(&"Idle_Sway")


func _go(step: Step) -> void:
	_step = step
	_time = 0.0


func _bite(tendril: SovereignTendril) -> void:
	var data := tendril.boss_data
	var forward := tendril.movement.get_forward()
	SovereignVfxController.bite(tendril, tendril.global_position + forward * (data.tendril_reach - 0.8))
	for player in tendril.get_players():
		var offset := player.global_position - tendril.global_position
		offset.y = 0.0
		var along := offset.dot(forward)
		if along > -0.2 and along <= data.tendril_reach and (offset - forward * along).length() <= data.tendril_snap_width * 0.5 + 0.1:
			tendril.hit_player(player, data.tendril_snap_damage, 7.0)
