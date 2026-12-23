class_name CentipedeCoilShieldGuardState
extends CentipedeState
## Pressure-cooker stance: the shield soaks light hits while a nova charges underneath.
## Break it with a heavy hit (see the AI controller) or get out of the crimson disc.

const NOVA_ACTIVE_TIME := 0.16
const RECOVERY := 0.45

var _burst: bool = false


func _begin(_context: Dictionary) -> void:
	_burst = false
	boss.ai.begin_attack(name, data.coil_shield_cooldown)
	boss.attack_windup = data.coil_shield_duration
	boss.set_damage_override(data.coil_shield_damage_multiplier)
	boss.anim_controller.play(&"CoilShield_Guard", 0.08, true)


func exit() -> void:
	boss.set_damage_override(0.0)
	boss.erupt_hitbox.deactivate()


func _tick(_delta: float) -> void:
	if elapsed < boss.attack_windup:
		return
	if not _burst:
		_burst = true
		boss.erupt_hitbox.activate(HitData.create(data.coil_nova_damage, HitData.HitStrength.HEAVY, 11.0, Vector3.ZERO, boss))
		boss.vfx.play_coil_nova()
	if elapsed >= boss.attack_windup + NOVA_ACTIVE_TIME:
		boss.erupt_hitbox.deactivate()
	if elapsed >= boss.attack_windup + RECOVERY:
		boss.finish_attack()
