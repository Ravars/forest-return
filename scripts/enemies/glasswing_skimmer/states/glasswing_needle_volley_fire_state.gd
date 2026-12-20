class_name GlasswingNeedleVolleyFireState
extends EnemyState

var _elapsed: float = 0.0
var _fired_count: int = 0


func can_be_interrupted_by_light_hit() -> bool:
	return false


func can_be_interrupted_by_heavy_hit() -> bool:
	return true


func enter(_context: Dictionary = {}) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	_elapsed = 0.0
	_fired_count = 0
	sk.movement.halt_immediately()
	sk.anim_controller.play_scaled_to_duration(&"NeedleVolley_Fire", sk.combat_data.volley_fire_duration, 0.04, true)


func physics_update(delta: float) -> void:
	var sk := enemy as GlasswingSkimmerEnemy
	var data := sk.combat_data
	_elapsed += delta
	var total := maxi(data.volley_bolt_count, 1)
	var step := data.volley_fire_duration / float(total + 1)
	while _fired_count < total and _elapsed >= step * float(_fired_count + 1):
		sk.fire_needle_bolt()
		_fired_count += 1
	if _elapsed >= data.volley_fire_duration:
		state_machine.transition_to(&"StrafeDash_Burst")
