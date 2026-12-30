class_name TankIdleState
extends PlayerState
## Grounded combat idle stance. Transitions immediately into Run, Dash, Combo, Heavy, or Special.
## After a quiet spell the Tank plants the maul and rests on it (Idle_Hub).

const REST_DELAY := 6.0
const REST_SAFE_DISTANCE := 13.0

var _elapsed: float = 0.0
var _recover_remaining: float = 0.0
var _resting: bool = false


func enter(context: Dictionary = {}) -> void:
	_elapsed = 0.0
	_resting = false
	_recover_remaining = 0.0
	player.movement.stop_horizontal()

	var recover_clip: StringName = context.get("recover_clip", &"")
	if recover_clip.is_empty():
		player.anim_controller.play(&"Idle_Combat", 0.16)
	else:
		_recover_remaining = player.anim_controller.get_clip_length(recover_clip)
		player.anim_controller.play(recover_clip, 0.05)


func physics_update(delta: float) -> void:
	if player.try_transition_to_action_from_neutral():
		return

	var move_dir := player.input_controller.get_move_direction()
	if move_dir.length_squared() > 0.001:
		state_machine.transition_to(&"Move_Run")
		return

	# When using Keyboard + Mouse in combat idle, smoothly face the mouse cursor so aim is always visible.
	if not _resting and player.input_controller.should_face_pointer():
		var ptr_dir := player.input_controller.get_pointer_direction()
		if ptr_dir.length_squared() > 0.001:
			player.movement.face_direction(ptr_dir, delta, 0.85)

	_elapsed += delta
	if _recover_remaining > 0.0:
		_recover_remaining -= delta
		if _recover_remaining <= 0.0:
			player.anim_controller.play(&"Idle_Combat", 0.12)
	elif not _resting and _elapsed >= REST_DELAY:
		_elapsed = 0.0
		if _is_area_quiet():
			_resting = true
			player.anim_controller.play(&"Idle_Hub", 0.45)
	elif _resting and _elapsed >= 0.5:
		_elapsed = 0.0
		if not _is_area_quiet():
			_resting = false
			player.anim_controller.play(&"Idle_Combat", 0.25)


func _is_area_quiet() -> bool:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.health == null or enemy.health.is_dead:
			continue
		if enemy.global_position.distance_to(player.global_position) < REST_SAFE_DISTANCE:
			return false
	return true
