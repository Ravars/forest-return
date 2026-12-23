class_name HarvesterIntroAwakenState
extends HarvesterState
## Dormant wreck ignites, pounds the floor and roars. Invulnerable until combat starts.


func _begin(_context: Dictionary) -> void:
	boss.hurtbox.invulnerable = true
	boss.anim_controller.play_scaled_to_duration(&"Intro_Awaken", data.intro_duration, 0.0, true)


func exit() -> void:
	if not boss.health.is_dead:
		boss.hurtbox.invulnerable = false


func _tick(_delta: float) -> void:
	if elapsed >= data.intro_duration:
		state_machine.transition_to(&"Idle")
