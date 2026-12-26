class_name PlayerTank
extends PlayerBase
## Playable Form #1: The Tank ("Strong Form" — Rootbound Maul Bruiser).

## Enemies at or below this much max health are popped off the ground by the dash uppercut.
const LAUNCH_MAX_HEALTH := 90.0


func _supports_shockwave() -> bool:
	return true


func _apply_hit_rewards(target_hurtbox: Hurtbox3D) -> void:
	var enemy := target_hurtbox.owner_entity as EnemyBase if target_hurtbox != null else null
	if state_machine.get_current_state_name() == &"Special_RootSlam":
		RootBindEffect.apply(enemy, stats.root_bind_duration)
		return
	super(target_hurtbox)

	var combo_state := state_machine.current_state as TankComboAttackState
	if combo_state == null or not combo_state.is_dash_attack() or enemy == null or enemy.health.is_dead:
		return
	if enemy.stats.max_health <= LAUNCH_MAX_HEALTH and enemy.is_on_floor():
		enemy.movement.apply_impulse(movement.get_forward() * 3.0, 6.0, 9.0)
