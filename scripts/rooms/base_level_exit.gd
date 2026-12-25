class_name BaseLevelExit
extends Area3D
## Transitions the player from the Mother Tree & Rat Village Base Hub into Floor 1.

signal exit_triggered(target_scene_path: String)

@export_file("*.tscn") var next_scene_path: String = "res://scenes/rooms/floor1_run.tscn"
@export var auto_change_scene: bool = true

var _transitioning: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	if IntroState.needs_rescue():
		next_scene_path = IntroState.RESCUE
		var label := get_node_or_null(^"ExitLabel") as Label3D
		if label != null:
			label.text = "UPPER FLOOR · FREE THE CAPTIVE"
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _transitioning or body == null:
		return
	if body.is_in_group(&"player") or body.name.contains("Player"):
		_transitioning = true
		exit_triggered.emit(next_scene_path)
		if auto_change_scene:
			call_deferred(&"_change_to_next_scene")


func _change_to_next_scene() -> void:
	if get_tree() == null or not ResourceLoader.exists(next_scene_path):
		return
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call(&"change_scene", next_scene_path)
	else:
		get_tree().change_scene_to_file(next_scene_path)
