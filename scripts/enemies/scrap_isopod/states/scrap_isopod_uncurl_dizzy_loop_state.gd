class_name ScrapIsopodUncurlDizzyLoopState
extends EnemyState
## 1.50s Exposed Punish Window.
## Armor off, soft olive underbelly exposed (bonus damage multiplier), death-only interruptible.

var _elapsed: float = 0.0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(context: Dictionary = {}) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed = 0.0
	isopod.set_armored_curl(false)
	isopod.movement.halt_immediately()
	isopod.is_batted = false
	var hit_data: HitData = context.get("hit_data", null)
	if hit_data != null:
		# Cracked open: the shell skids away from the blow.
		isopod.movement.apply_impulse(Vector3(hit_data.knockback_direction.x, 0.0, hit_data.knockback_direction.z).normalized() * 6.0, 0.0, 14.0)
	isopod.health.damage_multiplier = isopod.roll_attack.dizzy_damage_multiplier
	isopod.anim_controller.play(&"Uncurl_DizzyLoop", 0.06, 1.0, true)
	isopod.emit_vfx_event(&"uncurl_dizzy_sparks", {"color": Color.html("#FFE14D")})


func exit() -> void:
	var isopod := enemy as ScrapIsopodEnemy
	isopod.health.damage_multiplier = 1.0
	isopod.start_attack_cooldown(isopod.roll_attack.cooldown)


func physics_update(delta: float) -> void:
	var isopod := enemy as ScrapIsopodEnemy
	_elapsed += delta
	if _elapsed >= isopod.roll_attack.uncurl_dizzy_duration:
		if isopod.ai.should_pursue():
			state_machine.transition_to(&"Move_Skitter")
		else:
			state_machine.transition_to(&"Idle")
