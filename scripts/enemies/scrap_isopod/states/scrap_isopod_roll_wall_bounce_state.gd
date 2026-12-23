class_name ScrapIsopodRollWallBounceState
extends EnemyState
## 0.25s Wall Rebound.
## Rebounds along the new direction, whose lane is drawn on the floor meanwhile.
## Returns to Roll_AttackLoop until max_wall_bounces is reached, then crashes into Uncurl_DizzyLoop.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	var attack := isopod.roll_attack
	_elapsed = 0.0

	isopod.set_armored_curl(true)
	isopod.movement.face_direction(isopod.active_roll_direction, 1.0, 20.0)
	isopod.movement.apply_impulse(isopod.active_roll_direction * (attack.roll_speed * 0.65), 0.0, 10.0)

	var hit_data := attack.build_hit_data(isopod.active_roll_direction, isopod)
	isopod.roll_hitbox.activate(hit_data)

	isopod.anim_controller.play_scaled_to_duration(
		&"Roll_WallBounce",
		attack.wall_bounce_duration,
		0.03,
		true
	)
	isopod.emit_vfx_event(&"roll_wall_bounce", {
		"bounce_count": isopod.current_bounce_count,
		"screen_shake": true,
		"wall_normal": context.get("wall_normal", -isopod.active_roll_direction),
		"is_last": isopod.current_bounce_count >= attack.max_wall_bounces,
	})


func exit() -> void:
	var isopod := enemy as ScrapIsopodEnemy
	isopod.roll_hitbox.deactivate()


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	var attack := isopod.roll_attack
	_elapsed += delta
	if isopod.current_bounce_count < attack.max_wall_bounces:
		isopod.vfx.show_route(isopod.global_position, isopod.active_roll_direction, _elapsed / attack.wall_bounce_duration, false)
	if _elapsed >= attack.wall_bounce_duration:
		if isopod.current_bounce_count >= attack.max_wall_bounces:
			state_machine.transition_to(&"Uncurl_DizzyLoop")
		else:
			state_machine.transition_to(&"Roll_AttackLoop")
