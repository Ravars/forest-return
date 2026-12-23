class_name FormSelectButton
extends Button
## Cycles a player's form. Drop it in any menu and set `player_index`.

signal form_changed(form_id: StringName)

@export_range(0, 1, 1) var player_index: int = 0


func _ready() -> void:
	custom_minimum_size = Vector2(0.0, 44.0)
	pressed.connect(_on_pressed)
	_refresh()


func _on_pressed() -> void:
	PlayerForms.select_next(player_index)
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -3.5)
	_refresh()
	form_changed.emit(PlayerForms.get_selected(player_index))


func _refresh() -> void:
	var form := PlayerForms.get_selected(player_index)
	text = "FORM  ◂ %s ▸" % PlayerForms.get_title(form)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		add_theme_color_override(state, PlayerForms.INFO[form]["color"])
