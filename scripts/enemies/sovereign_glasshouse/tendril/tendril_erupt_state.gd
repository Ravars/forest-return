class_name TendrilEruptState
extends EnemyState
## Crimson cracks glow on the hatch, then the tendril bursts through it.


const RISE_TIME := 0.7

var _elapsed: float = 0.0
var _out: bool = false


func enter(_context: Dictionary = {}) -> void:
	var tendril := enemy as SovereignTendril
	_elapsed = 0.0
	_out = false
	tendril.hurtbox.invulnerable = true
	tendril.model_root.visible = false
	tendril.body_collision.set_deferred(&"disabled", true)
	SovereignVfxController.crack_hatch(tendril, tendril.boss_data.tendril_erupt_radius, tendril.boss_data.tendril_warning)


func physics_update(delta: float) -> void:
	var tendril := enemy as SovereignTendril
	var data := tendril.boss_data
	_elapsed += delta
	if not _out:
		if _elapsed < data.tendril_warning:
			return
		_out = true
		tendril.model_root.visible = true
		tendril.hurtbox.invulnerable = false
		tendril.body_collision.set_deferred(&"disabled", false)
		tendril.anim_controller.play(&"Erupt", 0.0, 1.0, true)
		tendril.emit_vfx_event(&"erupt")
		SovereignVfxController.burst_hatch(tendril)
		for player in tendril.get_players():
			if Vector2(player.global_position.x - tendril.global_position.x, player.global_position.z - tendril.global_position.z).length() <= data.tendril_erupt_radius:
				tendril.hit_player(player, data.tendril_erupt_damage, 9.0)
	elif _elapsed >= data.tendril_warning + RISE_TIME:
		tendril.start_attack_cooldown(0.5)
		state_machine.transition_to(&"Idle_Sway")
