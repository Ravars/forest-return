class_name EnemyAnimationController
extends Node
## Wraps an imported glTF/Blend AnimationPlayer with prefix resolution,
## automatic loop mode setup, and clean playback signals.

signal animation_finished(logical_name: StringName)

@export var animation_player_path: NodePath
@export var clip_prefix: String = ""
@export var looping_clips: Array[StringName] = []
## When true, forced restarts still cross-fade if a different clip was playing.
@export var blend_forced_restarts: bool = false

## Comes after the prefix. A clip that has it stands in for the plain one: with "Whip_", Rose_Whip_Idle_Combat is played
## whenever Idle_Combat is asked for.
var stance: String = ""

var _player: AnimationPlayer = null
var _current_logical_name: StringName = &""


func setup(model_root: Node) -> void:
	if not animation_player_path.is_empty():
		_player = get_node_or_null(animation_player_path) as AnimationPlayer
	if _player == null and model_root != null:
		_player = _find_animation_player(model_root)

	if _player == null:
		push_warning("EnemyAnimationController: No AnimationPlayer found under %s" % str(model_root))
		return

	if not _player.animation_finished.is_connected(_on_player_animation_finished):
		_player.animation_finished.connect(_on_player_animation_finished)

	_configure_loop_modes()


func play(logical_name: StringName, custom_blend: float = 0.08, speed_scale: float = 1.0, force_restart: bool = false) -> bool:
	if _player == null:
		return false
	var resolved := resolve_clip_name(logical_name)
	if resolved.is_empty():
		push_warning("EnemyAnimationController: Clip '%s' (prefix '%s') not found." % [logical_name, clip_prefix])
		return false

	if not force_restart and _player.current_animation == resolved and _player.is_playing():
		_player.speed_scale = speed_scale
		return true

	_current_logical_name = logical_name
	_player.speed_scale = speed_scale
	if force_restart and not (blend_forced_restarts and _player.current_animation != resolved):
		_player.stop()
	_player.play(resolved, custom_blend)
	return true


func play_scaled_to_duration(logical_name: StringName, target_duration: float, custom_blend: float = 0.06, force_restart: bool = false) -> bool:
	var clip_len := get_clip_length(logical_name)
	var scale := 1.0
	if clip_len > 0.001 and target_duration > 0.001:
		scale = clip_len / target_duration
	return play(logical_name, custom_blend, scale, force_restart)


func get_clip_length(logical_name: StringName) -> float:
	if _player == null:
		return 0.0
	var resolved := resolve_clip_name(logical_name)
	if resolved.is_empty():
		return 0.0
	var anim := _player.get_animation(resolved)
	return anim.length if anim else 0.0


func has_clip(logical_name: StringName) -> bool:
	return not resolve_clip_name(logical_name).is_empty()


func get_current_logical_name() -> StringName:
	return _current_logical_name


func resolve_clip_name(logical_name: StringName) -> StringName:
	if _player == null:
		return &""
	if not stance.is_empty():
		var own := StringName(clip_prefix + stance + String(logical_name))
		if _player.has_animation(own):
			return own
	var direct := StringName(logical_name)
	if _player.has_animation(direct):
		return direct
	if not clip_prefix.is_empty():
		var prefixed := StringName(clip_prefix + String(logical_name))
		if _player.has_animation(prefixed):
			return prefixed
	# Godot's glTF importer strips trailing `_Loop` / `-loop` suffixes when enabling loop_mode.
	var raw := String(logical_name)
	if raw.ends_with("_Loop") or raw.ends_with("-loop"):
		var trimmed := raw.substr(0, raw.length() - 5)
		if _player.has_animation(StringName(trimmed)):
			return StringName(trimmed)
		if not clip_prefix.is_empty() and _player.has_animation(StringName(clip_prefix + trimmed)):
			return StringName(clip_prefix + trimmed)
	return &""


func _configure_loop_modes() -> void:
	for clip in looping_clips:
		var resolved := resolve_clip_name(clip)
		if not resolved.is_empty():
			var anim := _player.get_animation(resolved)
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR


func _on_player_animation_finished(anim_name: StringName) -> void:
	var logical := anim_name
	if not clip_prefix.is_empty() and String(anim_name).begins_with(clip_prefix):
		logical = StringName(String(anim_name).trim_prefix(clip_prefix))
	if not stance.is_empty() and String(logical).begins_with(stance) and resolve_clip_name(String(logical).trim_prefix(stance)) == anim_name:
		logical = _current_logical_name
	animation_finished.emit(logical)


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
