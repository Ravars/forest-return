class_name SafeConfig
extends RefCounted
## Shared atomic ConfigFile persistence helper with corruption quarantine (.broken)
## and headless-script test isolation. Used by HubGarden and StoryState.


## False in tests and tools started with `godot -s` unless they redirect `path` away from `default_path`.
static func is_persistent(path: String, default_path: String) -> bool:
	return path != default_path or Engine.get_main_loop().get_script() == null


## Loads `path` into a ConfigFile. Returns null if missing or corrupt (quarantining corrupt files as `.broken`).
static func load_or_quarantine(path: String, owner_label: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var file := ConfigFile.new()
	if file.load(path) != OK:
		push_warning("%s: %s cannot be read. It was kept as .broken and starts over." % [owner_label, path])
		DirAccess.rename_absolute(path, path + ".broken")
		return null
	return file


## Writes to `<path>.tmp` first and atomically renames into place so a mid-write crash never corrupts saves.
static func save_atomic(file: ConfigFile, path: String, owner_label: String) -> Error:
	var err := file.save(path + ".tmp")
	if err == OK:
		err = DirAccess.rename_absolute(path + ".tmp", path)
	if err != OK:
		push_warning("%s: could not save %s (%s)" % [owner_label, path, error_string(err)])
	return err
