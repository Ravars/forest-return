extends Node
## Debug-only autoload that boots the unified Dev Console in every scene.
## In release or web_demo builds, does nothing and never references res://scripts/dev/ statically.

const CONSOLE_SCRIPT_PATH := "res://scripts/dev/dev_console.gd"

var console: Node = null


func _ready() -> void:
	if not OS.is_debug_build() or OS.has_feature("web_demo"):
		return
	if not ResourceLoader.exists(CONSOLE_SCRIPT_PATH):
		return
	var script := load(CONSOLE_SCRIPT_PATH) as Script
	if script == null:
		return
	console = script.new() as Node
	if console != null:
		console.name = "DevConsole"
		add_child(console)


func run(line: String) -> Dictionary:
	if console != null and console.has_method(&"run_line"):
		return console.call(&"run_line", line)
	return {"ok": false, "text": "DevConsole is not available."}
