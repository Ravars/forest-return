class_name CarePodSteamOutState
extends EnemyState
## Out of steam: too many hops in a row, or its own nova blew up under it. Sits open to attack.

var _elapsed: float = 0.0


func enter(_context: Dictionary = {}) -> void:
	var pod := enemy as CarePodEnemy
	_elapsed = 0.0
	pod.ai.reset_hop_chain()
	pod.movement.halt_immediately()
	pod.health.damage_multiplier = pod.nova_attack.steam_out_damage_multiplier
	pod.anim_controller.play_scaled_to_duration(&"Nova_Recovery", pod.nova_attack.steam_out_duration, 0.08, true)
	pod.emit_vfx_event(&"steam_out", {})


func exit() -> void:
	(enemy as CarePodEnemy).health.damage_multiplier = 1.0
	enemy.model_root.rotation.z = 0.0


## Hits rock it, but never shake it awake early.
func on_hit_received(hit_data: HitData) -> bool:
	enemy.movement.apply_knockback(hit_data.knockback_direction, hit_data.knockback_force * enemy.stats.light_hit_knockback_scale, 16.0)
	enemy.emit_vfx_event(&"care_pod_leaf_flakes", {})
	return true


func physics_update(delta: float) -> void:
	_elapsed += delta
	enemy.model_root.rotation.z = 0.10 * sin(_elapsed * 7.0)
	if _elapsed >= (enemy as CarePodEnemy).nova_attack.steam_out_duration:
		state_machine.transition_to(&"Idle")
