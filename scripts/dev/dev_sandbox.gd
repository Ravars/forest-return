extends RefCounted
## Manages sandboxed saves (user://dev/story.cfg and user://dev/garden.cfg),
## named snapshots, undo history, and real-save mutation guards for the Dev Console.

signal sandbox_changed(active: bool, point_name: StringName)

const DEV_DIR := "user://dev"
const SANDBOX_STORY := "user://dev/story.cfg"
const SANDBOX_GARDEN := "user://dev/garden.cfg"
const SNAPSHOTS_DIR := "user://dev/snapshots"
const MAX_UNDO := 20

var is_active: bool = false
var active_point: StringName = &""

var _real_story_path: String = StoryState.DEFAULT_PATH
var _real_garden_path: String = HubGarden.DEFAULT_PATH
var _undo_stack: Array[Dictionary] = []


func enable(copy_real: bool = true) -> void:
	if not is_active:
		StoryState.save()
		HubGarden.save()
		_real_story_path = StoryState.path
		_real_garden_path = HubGarden.path
	_ensure_dir(DEV_DIR)
	if copy_real:
		_copy_or_remove(_real_story_path, SANDBOX_STORY)
		_copy_or_remove(_real_garden_path, SANDBOX_GARDEN)
	else:
		_remove_if_exists(SANDBOX_STORY)
		_remove_if_exists(SANDBOX_GARDEN)
	StoryState.path = SANDBOX_STORY
	HubGarden.path = SANDBOX_GARDEN
	StoryState.load_save()
	HubGarden.load_save()
	is_active = true
	if copy_real:
		active_point = &""
	_undo_stack.clear()
	sandbox_changed.emit(true, active_point)


func disable() -> void:
	if not is_active:
		return
	StoryState.path = _real_story_path
	HubGarden.path = _real_garden_path
	StoryState.load_save()
	HubGarden.load_save()
	is_active = false
	active_point = &""
	_undo_stack.clear()
	sandbox_changed.emit(false, &"")


func set_active_point(point_id: StringName) -> void:
	active_point = point_id
	sandbox_changed.emit(is_active, active_point)


## Returns an error message if mutating the real save without `!`, or empty when allowed.
func guard_mutation(force: bool) -> String:
	if is_active or force:
		return ""
	return "This changes your real save. Use 'sandbox on', or add '!' to do it anyway."


func push_undo() -> void:
	StoryState.save()
	HubGarden.save()
	var entry := {
		"story": _read_bytes(StoryState.path),
		"garden": _read_bytes(HubGarden.path),
		"point": active_point,
	}
	_undo_stack.append(entry)
	if _undo_stack.size() > MAX_UNDO:
		_undo_stack.pop_front()


func undo() -> Dictionary:
	if _undo_stack.is_empty():
		return {"ok": false, "text": "Nothing to undo."}
	var entry: Dictionary = _undo_stack.pop_back()
	_write_or_remove(StoryState.path, entry["story"] as PackedByteArray)
	_write_or_remove(HubGarden.path, entry["garden"] as PackedByteArray)
	StoryState.load_save()
	HubGarden.load_save()
	active_point = entry["point"]
	sandbox_changed.emit(is_active, active_point)
	return {"ok": true, "text": "Undid last story/base change."}


func save_snapshot(snap_name: String) -> Dictionary:
	var clean := _clean_name(snap_name)
	if clean.is_empty():
		return {"ok": false, "text": "Provide a snapshot name, e.g. 'save before_bug'."}
	if not is_active:
		enable(true)
	StoryState.save()
	HubGarden.save()
	var dir := SNAPSHOTS_DIR.path_join(clean)
	_ensure_dir(dir)
	_copy_or_remove(StoryState.path, dir.path_join("story.cfg"))
	_copy_or_remove(HubGarden.path, dir.path_join("garden.cfg"))
	return {"ok": true, "text": "Saved sandbox snapshot '%s'." % clean}


func load_snapshot(snap_name: String) -> Dictionary:
	var clean := _clean_name(snap_name)
	if clean.is_empty():
		return {"ok": false, "text": "Provide a snapshot name, e.g. 'load before_bug'."}
	var dir := SNAPSHOTS_DIR.path_join(clean)
	var s_path := dir.path_join("story.cfg")
	var g_path := dir.path_join("garden.cfg")
	if not FileAccess.file_exists(s_path) and not FileAccess.file_exists(g_path):
		return {"ok": false, "text": "No snapshot named '%s'." % clean}
	if not is_active:
		enable(false)
	push_undo()
	_copy_or_remove(s_path, StoryState.path)
	_copy_or_remove(g_path, HubGarden.path)
	StoryState.load_save()
	HubGarden.load_save()
	active_point = StringName("snap:" + clean)
	sandbox_changed.emit(true, active_point)
	return {"ok": true, "text": "Loaded sandbox snapshot '%s'." % clean}


func list_snapshots() -> Array[String]:
	var names: Array[String] = []
	var abs_dir := ProjectSettings.globalize_path(SNAPSHOTS_DIR)
	if not DirAccess.dir_exists_absolute(abs_dir):
		return names
	var d := DirAccess.open(SNAPSHOTS_DIR)
	if d == null:
		return names
	d.list_dir_begin()
	var entry := d.get_next()
	while entry != "":
		if d.current_is_dir() and not entry.begins_with("."):
			names.append(entry)
		entry = d.get_next()
	d.list_dir_end()
	names.sort()
	return names


static func _clean_name(raw: String) -> String:
	var out := ""
	for i in raw.length():
		var c := raw[i]
		if c.is_valid_identifier() or c == "-" or c.is_valid_int():
			out += c
	return out.to_lower()


static func _ensure_dir(user_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(user_path))


static func _remove_if_exists(user_path: String) -> void:
	if FileAccess.file_exists(user_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(user_path))


static func _read_bytes(user_path: String) -> PackedByteArray:
	if not FileAccess.file_exists(user_path):
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(user_path)


static func _write_or_remove(user_path: String, data: PackedByteArray) -> void:
	if data.is_empty():
		_remove_if_exists(user_path)
		return
	var f := FileAccess.open(user_path, FileAccess.WRITE)
	if f != null:
		f.store_buffer(data)
		f.close()


static func _copy_or_remove(src: String, dst: String) -> void:
	var data := _read_bytes(src)
	_write_or_remove(dst, data)
