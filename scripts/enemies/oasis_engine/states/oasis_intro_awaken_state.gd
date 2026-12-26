class_name OasisIntroAwakenState
extends OasisState
## Fight opener: the pump coughs, catches and slaps both leaves down. Untouchable until it stands.


func _begin(_context: Dictionary) -> void:
	boss.hurtbox.invulnerable = true
	boss.anim_controller.play_scaled_to_duration(&"Intro_Awaken", data.intro_duration, 0.0, true)


func exit() -> void:
	boss.hurtbox.invulnerable = false


func _tick(_delta: float) -> void:
	if elapsed >= data.intro_duration:
		boss.start_state_delay(0.6)
		state_machine.transition_to(&"Idle")
