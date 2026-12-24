class_name SovereignDomeCrackState
extends SovereignState
## Phase 2 begins: the glass cracks and the first tendrils come up.


const CLIP_CRACK := 1.35

var _cracked: bool = false


func _begin(_context: Dictionary) -> void:
	_cracked = false
	boss.hurtbox.invulnerable = true
	boss.anim_controller.play_scaled_to_duration(&"Dome_Crack", data.dome_crack_duration, 0.05, true)


func exit() -> void:
	boss.hurtbox.invulnerable = boss.health.is_dead


func _tick(_delta: float) -> void:
	if not _cracked and elapsed >= CLIP_CRACK:
		_cracked = true
		boss.vfx.crack_dome()
		boss.call_tendrils()
	if elapsed >= data.dome_crack_duration:
		boss.start_state_delay(0.6)
		state_machine.transition_to(&"Idle")
