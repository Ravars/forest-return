class_name SapSiphonDeathHealingMistState
extends EnemyState
## 0.75s Botanical Liberation Death:
## Shatters bell-jar tank and spawns a Bio-Mint (#2CF2B3) SapHealingMistZone that heals the player!

signal death_animation_completed

var _elapsed: float = 0.0
var _finished: bool = false


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return false


func enter(_context: Dictionary = {}) -> void:
	var siphon := enemy as SapSiphonEnemy
	_elapsed = 0.0
	_finished = false

	siphon.release_ally_tether(true)
	siphon.disable_combat_collisions()
	siphon.movement.halt_immediately()
	if siphon.floor_spotlight != null:
		siphon.floor_spotlight.visible = false

	siphon.anim_controller.play_scaled_to_duration(
		&"Death_HealingMist",
		siphon.stats.death_duration,
		0.05,
		true
	)
	siphon.spawn_healing_mist()
	siphon.emit_vfx_event(&"sap_siphon_death_healing_mist", {
		"mist_color": SapSiphonEnemy.COLOR_BIO_MINT,
	})


func physics_update(delta: float) -> void:
	if _finished:
		return
	var siphon := enemy as SapSiphonEnemy
	_elapsed += delta
	if _elapsed >= siphon.stats.death_duration:
		_finished = true
		death_animation_completed.emit()
		if siphon.free_on_death:
			siphon.queue_free()
