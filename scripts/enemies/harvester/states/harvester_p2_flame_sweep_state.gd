class_name HarvesterP2FlameSweepState
extends HarvesterState
## Flamethrower dragged across a marked fan. Stay ahead of it, get behind the boss, or take
## cover behind a pillar.

const WINDUP_CLIP := &"P2_FlameSweep_Windup"
const WINDUP_CLIP_LENGTH := 0.90
const RECOVERY := 0.35

var _center_yaw: float = 0.0
var _side: float = 1.0
var _angle: float = 0.0
var _passes_left: int = 0
var _burn_ended_at: float = -1.0
var _next_burn: Dictionary = {}


func _begin(_context: Dictionary) -> void:
	_burn_ended_at = -1.0
	_next_burn.clear()
	_passes_left = phase_value(data.flame_passes)
	_side = 1.0 if randf() < 0.5 else -1.0
	var aim := aim_direction()
	_center_yaw = atan2(-aim.x, -aim.z)
	_angle = -_side * data.flame_sweep_degrees * 0.5
	boss.ai.begin_attack(&"P2_FlameSweep", data.flame_cooldown)
	boss.play_windup(WINDUP_CLIP, WINDUP_CLIP_LENGTH, data.flame_windup)
	boss.flame_center_yaw = _center_yaw


func exit() -> void:
	boss.flame_burning = false


func _tick(delta: float) -> void:
	if elapsed < data.flame_windup:
		boss.rotation.y = lerp_angle(boss.rotation.y, _center_yaw + deg_to_rad(_angle), clampf(9.0 * delta, 0.0, 1.0))
		return
	if _burn_ended_at >= 0.0:
		if elapsed >= _burn_ended_at + RECOVERY:
			boss.finish_attack()
		return
	if not boss.flame_burning:
		boss.flame_burning = true
		boss.anim_controller.play(&"P2_FlameSweep", 0.0, 1.0, true)

	_angle += _side * data.flame_sweep_speed * delta
	boss.rotation.y = _center_yaw + deg_to_rad(_angle)
	_burn_players()
	if _side * _angle >= data.flame_sweep_degrees * 0.5:
		_passes_left -= 1
		_side = -_side
		if _passes_left <= 0:
			boss.flame_burning = false
			_burn_ended_at = elapsed
			boss.anim_controller.play(&"Idle", 0.3)


func _burn_players() -> void:
	var forward := boss.movement.get_forward()
	for player in boss.get_living_players():
		if elapsed < float(_next_burn.get(player, 0.0)):
			continue
		var offset := player.global_position - boss.global_position
		offset.y = 0.0
		if offset.length() > data.flame_range or offset.length() < 0.6:
			continue
		if rad_to_deg(forward.angle_to(offset)) > data.flame_half_angle or not boss.has_line_of_fire(player.global_position):
			continue
		var target_hurtbox := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D
		if target_hurtbox == null:
			continue
		_next_burn[player] = elapsed + data.flame_tick_interval
		target_hurtbox.receive_hit(HitData.create(data.flame_tick_damage, HitData.HitStrength.LIGHT, 4.0, offset.normalized(), boss))
