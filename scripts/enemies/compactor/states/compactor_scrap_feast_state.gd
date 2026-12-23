class_name CompactorScrapFeastState
extends EnemyState
## Eats a fallen packmate's scrap, one chomp at a time. Any hit spoils the meal;
## finishing it leaves the Compactor crammed.

const CHOMP_INTERVAL := 0.27

var _elapsed: float = 0.0
var _next_chomp: float = 0.0
var _pile: CompactorScrapPile = null


func enter(context: Dictionary = {}) -> void:
	var compactor := enemy as CompactorEnemy
	_elapsed = 0.0
	_next_chomp = 0.0
	_pile = context.get("pile", null)
	if is_instance_valid(_pile):
		_pile.eater = compactor
	compactor.movement.halt_immediately()


func exit() -> void:
	if is_instance_valid(_pile) and not _pile.is_queued_for_deletion():
		_pile.eater = null
		_pile.show_eaten(0.0)
	_pile = null


func physics_update(delta: float) -> void:
	var compactor := enemy as CompactorEnemy
	if not is_instance_valid(_pile) or _pile.is_queued_for_deletion():
		state_machine.transition_to(&"Move_Roll")
		return
	_elapsed += delta
	compactor.movement.face_position(_pile.global_position, delta, 1.5)
	var progress := _elapsed / compactor.pack_data.feast_duration
	_pile.show_eaten(progress)
	if _elapsed >= _next_chomp:
		_next_chomp += CHOMP_INTERVAL
		compactor.anim_controller.play_scaled_to_duration(&"Attack_LeapBite", CHOMP_INTERVAL, 0.02, true)
		compactor.emit_vfx_event(&"feast_chomp", {"position": _pile.global_position})
	if progress >= 1.0:
		_pile.queue_free()
		compactor.cram()
		compactor.start_state_delay(0.4)
		state_machine.transition_to(&"Move_Roll")
