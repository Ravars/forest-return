@tool
extends EditorPlugin

const Exporter := preload("res://addons/debug_test_arenas/test_arena_exporter.gd")

var _exporter: EditorExportPlugin


func _enter_tree() -> void:
	_exporter = Exporter.new()
	add_export_plugin(_exporter)


func _exit_tree() -> void:
	remove_export_plugin(_exporter)
