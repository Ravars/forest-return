class_name MulchSpitterPanicSplashState
extends EnemyState
## Broken dome, player close: flings a fan of small globs just in front of itself, then gasps.
## The gasp at the end is the opening.

var _elapsed: float = 0.0
var _thrown: bool = false
var _spots: Array[Vector3] = []


func can_be_interrupted_by_light_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var spitter := enemy as MulchSpitterEnemy
	var attack := spitter.lob_attack
	_elapsed = 0.0
	_thrown = false
	_spots.clear()
	spitter.movement.stop_horizontal()
	var forward := spitter.sensor.get_direction_to_target()
	if forward.length_squared() < 0.0001:
		forward = spitter.movement.get_forward()
	spitter.movement.face_direction(forward, 1.0, 20.0)
	var reach := clampf(spitter.sensor.get_distance_to_target(), attack.panic_min_distance, attack.panic_range)
	for i in range(attack.panic_globs):
		var turn := (float(i) - float(attack.panic_globs - 1) * 0.5) * deg_to_rad(attack.panic_spread_degrees)
		_spots.append(spitter.global_position + forward.rotated(Vector3.UP, turn) * reach)
	spitter.anim_controller.play_scaled_to_duration(&"Attack_Windup", attack.panic_windup, 0.05, true)
	spitter.emit_vfx_event(&"panic_windup", {"spots": _spots})


func exit() -> void:
	if not _thrown:
		enemy.emit_vfx_event(&"panic_cancelled", {})


func physics_update(delta: float) -> void:
	var spitter := enemy as MulchSpitterEnemy
	var attack := spitter.lob_attack
	_elapsed += delta
	if not _thrown and _elapsed >= attack.panic_windup:
		_thrown = true
		spitter.start_attack_cooldown(attack.panic_cooldown)
		spitter.anim_controller.play_scaled_to_duration(&"Attack_Lob", attack.active_duration, 0.03, true)
		spitter.emit_vfx_event(&"panic_thrown", {})
		for spot in _spots:
			spitter.spawn_sludge_projectile(spot, true)
	if _elapsed >= attack.panic_windup + attack.panic_recovery:
		state_machine.transition_to(spitter.ai.get_locomotion_state_name())
