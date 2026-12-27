@tool
extends EditorExportPlugin
## Keeps interactive test arenas (Enemy Test Arena, Power Test Arena, Audio Test Lab)
## in Debug exports while automatically excluding them from Release and Web Demo exports.

const TEST_PREFIXES := [
	"res://scenes/test/",
	"res://scripts/test/",
	"res://resources/test/",
	"res://scripts/dev/",
]

var _include_test_arenas: bool = false


func _get_name() -> String:
	return "DebugTestArenas"


func _export_begin(features: PackedStringArray, is_debug: bool, _path: String, _flags: int) -> void:
	_include_test_arenas = is_debug and not ("web_demo" in features)


func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
	if _include_test_arenas:
		return
	for prefix: String in TEST_PREFIXES:
		if path.begins_with(prefix):
			skip()
			return
