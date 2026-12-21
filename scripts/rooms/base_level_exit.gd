extends Area3D
## Transitions the player from the Mother Tree & Rat Village Base Hub into Floor 1.

@export_file("*.tscn") var next_scene_path: String = "res://scenes/rooms/floor1_run.tscn"
var _transitioning: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _transitioning:
		return
	if body.is_in_group("player") or body.name.contains("Player"):
		_transitioning = true
		if ResourceLoader.exists(next_scene_path):
			get_tree().change_scene_to_file(next_scene_path)
