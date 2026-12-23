extends EnemyState
## Wall shattered: slumped and sparking until the generator reboots.

const ARC_INTERVAL := 0.28
const ARC_START := 0.3
const ARC_END := 1.5

var aegis: AegisCanisterEnemy
var _elapsed: float = 0.0
var _next_arc: float = 0.0


func enter(context: Dictionary = {}) -> void:
	aegis = enemy as AegisCanisterEnemy
	_elapsed = 0.0
	_next_arc = ARC_START
	aegis.drop_barrier()
	aegis.health.damage_multiplier = aegis.guard_data.break_damage_multiplier
	aegis.movement.stop_horizontal()
	aegis.anim_controller.play_scaled_to_duration(&"Shield_BreakStagger", aegis.guard_data.break_duration, 0.03, true)
	var hit := context.get("hit_data") as HitData
	if hit != null:
		aegis.movement.apply_knockback(hit.knockback_direction, hit.knockback_force * aegis.stats.heavy_stagger_knockback_scale)
	aegis.spawn_shield_break_vfx()


func exit() -> void:
	aegis.health.damage_multiplier = 1.0
	if not aegis.health.is_dead:
		aegis.raise_barrier()


func physics_update(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _next_arc and _elapsed <= ARC_END:
		_next_arc += ARC_INTERVAL
		aegis.spawn_short_circuit_vfx()
	if _elapsed >= aegis.guard_data.break_duration:
		aegis.start_state_delay()
		state_machine.transition_to(&"Idle")


func on_hit_received(_hit_data: HitData) -> bool:
	return true
