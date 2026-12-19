class_name ScrapIsopodHitReactState
extends EnemyState
## 0.22s Uncurled Defensive Bunch Flinch.

var _elapsed: float = 0.0


func enter(context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed = 0.0
	isopod.set_armored_curl(false)
	isopod.movement.stop_horizontal()

	var hit_data: HitData = context.get("hit_data", null)
	if hit_data != null:
		isopod.movement.apply_knockback(
			hit_data.knockback_direction,
			hit_data.knockback_force * isopod.stats.light_hit_knockback_scale,
			18.0
		)

	isopod.anim_controller.play_scaled_to_duration(
		&"Hit_React",
		isopod.stats.hit_react_duration,
		0.03,
		true
	)


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed += delta
	if _elapsed >= isopod.stats.hit_react_duration:
		if isopod.ai.should_pursue():
			state_machine.transition_to(&"Move_Skitter")
		else:
			state_machine.transition_to(&"Idle")
