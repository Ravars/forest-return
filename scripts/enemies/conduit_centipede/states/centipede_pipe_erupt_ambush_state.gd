class_name CentipedePipeEruptAmbushState
extends CentipedeState
## Bursts out on the marker. Later phases also throw expanding shock rings to dash through.

const RING_INTERVAL := 0.45

var _hitbox_on: bool = false
var _rings_left: int = 0
var _next_ring: float = 0.0


func _begin(_context: Dictionary) -> void:
	_hitbox_on = false
	_rings_left = phase_value(data.erupt_shock_rings)
	_next_ring = data.pipe_erupt_hitbox_end
	# Surface exactly on the telegraph: without this the player capsule standing on it shoves the boss aside.
	boss.set_player_body_passthrough(true)
	if boss.ambush_target_pos != Vector3.ZERO:
		boss.global_position = boss.ambush_target_pos
	boss.clear_ambush_marker()
	boss.anim_controller.play_scaled_to_duration(&"PipeErupt_Ambush", data.pipe_erupt_duration, 0.0, true)


func exit() -> void:
	boss.erupt_hitbox.deactivate()
	boss.set_player_body_passthrough(false)


func _tick(_delta: float) -> void:
	if not _hitbox_on and elapsed >= data.pipe_erupt_hitbox_start and elapsed < data.pipe_erupt_hitbox_end:
		_hitbox_on = true
		boss.erupt_hitbox.activate(HitData.create(data.pipe_erupt_damage, HitData.HitStrength.HEAVY, 11.0, Vector3.ZERO, boss))
		boss.vfx.play_erupt_shockwave()
	elif _hitbox_on and elapsed >= data.pipe_erupt_hitbox_end:
		_hitbox_on = false
		boss.erupt_hitbox.deactivate()
	if _rings_left > 0 and elapsed >= _next_ring:
		_rings_left -= 1
		_next_ring += RING_INTERVAL
		boss.release_shock_ring()
	if elapsed >= data.pipe_erupt_duration:
		boss.finish_attack()
