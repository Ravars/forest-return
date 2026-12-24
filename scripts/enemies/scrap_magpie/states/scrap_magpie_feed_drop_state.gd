class_name ScrapMagpieFeedDropState
extends EnemyState
## Hangs over a Compactor and lets the scrap fall into its jaws.

## Part of the clip at which the beak opens.
const OPEN := 0.58

var _elapsed: float = 0.0
var _customer: CompactorEnemy = null


func enter(context: Dictionary = {}) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed = 0.0
	_customer = context.get("customer", null)
	magpie.anim_controller.play_scaled_to_duration(&"Feed_Drop", magpie.magpie_data.feed_duration, 0.08, true)


func physics_update(delta: float) -> void:
	var magpie := enemy as ScrapMagpieEnemy
	_elapsed += delta
	if is_instance_valid(_customer) and magpie.is_loaded:
		var to_customer := (_customer.global_position - magpie.global_position) * Vector3(1, 0, 1)
		magpie.movement.set_move_direction(to_customer, clampf(to_customer.length() * 2.5, 0.0, 1.6), 3.0)
	else:
		magpie.movement.stop_horizontal()
	if magpie.is_loaded and _elapsed >= magpie.magpie_data.feed_duration * OPEN:
		magpie.ai.note_fed()
		magpie.feed(_customer)
	if _elapsed >= magpie.magpie_data.feed_duration:
		state_machine.transition_to(&"Fly_Move")
