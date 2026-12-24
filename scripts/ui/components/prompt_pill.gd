class_name PromptPill
extends PanelContainer
## Key caps and what they do: [E] [Attack] Shop. "MOVE" is an arrow instead of a key.

const CAP := preload("res://scenes/ui/components/key_cap.tscn")

@export var key_text: String = "E":
	set(v):
		if key_text != v:
			key_text = v
			_refresh()
@export var action_text: String = "FREE PLANT":
	set(v):
		if action_text != v:
			action_text = v
			_refresh()

@onready var _keys: HBoxContainer = $Row/Keys
@onready var _action: Label = $Row/Action


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	for child in _keys.get_children():
		_keys.remove_child(child)
		child.queue_free()
	if key_text == "MOVE":
		var arrow := Label.new()
		arrow.text = "→"
		arrow.theme_type_variation = &"NumberLabel"
		arrow.add_theme_color_override(&"font_color", UITokens.ACCENT_LANTERN_GLOW)
		_keys.add_child(arrow)
	elif key_text != "":
		for key in key_text.split(" / "):
			var cap := CAP.instantiate()
			(cap.get_node(^"Label") as Label).text = key
			_keys.add_child(cap)
	_action.text = action_text
