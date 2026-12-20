class_name PrunerHitReactState
extends EnemyState
## 0.22s Whippy upper-torso recoil; both shears flare outward defensively.

var _elapsed: float = 0.0
var _duration: float = 0.22


func enter(context: Dictionary = {}) -> void:
	var pruner := enemy as PrunerEnemy
	_elapsed = 0.0
	var is_heavy: bool = bool(context.get("heavy", false))
	_duration = pruner.stats.stagger_duration if is_heavy else pruner.stats.hit_react_duration

	pruner.xslash_hitbox.deactivate()
	pruner.quick_snip_hitbox.deactivate()
	pruner.set_dash_lane_visible(false)

	var hit_data: HitData = context.get("hit_data") as HitData
	if hit_data != null:
		var kb_scale := pruner.stats.heavy_stagger_knockback_scale if is_heavy else pruner.stats.light_hit_knockback_scale
		pruner.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * kb_scale)

	pruner.anim_controller.play_scaled_to_duration(&"Hit_React", _duration, 0.03, true)
	pruner.emit_vfx_event(&"pruner_hit_react", {"heavy": is_heavy})


func physics_update(delta: float) -> void:
	var pruner := enemy as PrunerEnemy
	_elapsed += delta
	if _elapsed >= _duration:
		if pruner.ai.should_pursue():
			state_machine.transition_to(&"Move_Stalk")
		else:
			state_machine.transition_to(&"Idle")
