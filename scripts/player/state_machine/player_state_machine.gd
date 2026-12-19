class_name PlayerStateMachine
extends Node
## Manages Player state lifecycle and transitions.

signal state_changed(from_state: StringName, to_state: StringName)

@export var initial_state_path: NodePath

var current_state: PlayerState = null
var _states: Dictionary = {}
var _player: PlayerTank = null


func setup(p_player: PlayerTank) -> void:
	_player = p_player
	_states.clear()

	for child in get_children():
		if child is PlayerState:
			var st := child as PlayerState
			_states[st.name] = st
			st.state_machine = self
			st.player = _player

	var initial: PlayerState = null
	if not initial_state_path.is_empty():
		initial = get_node_or_null(initial_state_path) as PlayerState
	if initial == null and not _states.is_empty():
		initial = _states.values()[0] as PlayerState

	if initial != null:
		transition_to(initial.name)


func update(delta: float) -> void:
	if current_state != null:
		current_state.update(delta)


func physics_update(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)


func transition_to(state_name: StringName, context: Dictionary = {}, allow_reenter: bool = false) -> bool:
	if not _states.has(state_name):
		push_error("PlayerStateMachine: State '%s' not found under %s" % [state_name, get_path()])
		return false

	var next_state := _states[state_name] as PlayerState
	if next_state == current_state and not allow_reenter:
		return false

	var previous_name := current_state.name if current_state != null else &""
	if current_state != null:
		current_state.exit()

	current_state = next_state
	current_state.enter(context)
	state_changed.emit(previous_name, current_state.name)
	return true


func get_current_state_name() -> StringName:
	return current_state.name if current_state != null else &""


func has_state(state_name: StringName) -> bool:
	return _states.has(state_name)
