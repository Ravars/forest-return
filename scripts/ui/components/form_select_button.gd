class_name FormSelectButton
extends Button
## The hero a player will be, with a picture. Pressing it switches to the next one.

signal form_changed(form_id: StringName)

const PORTRAITS := {PlayerForms.TANK: "tank", PlayerForms.STALKER: "stalker", PlayerForms.ROSE: "rose", PlayerForms.SPROUT: "sprout"}

@export_range(0, 1, 1) var player_index: int = 0

@onready var _portrait: TextureRect = $Row/Portrait
@onready var _title: Label = $Row/Text/Title
@onready var _role: Label = $Row/Text/Role


func _ready() -> void:
	pressed.connect(_on_pressed)
	_refresh()


func _on_pressed() -> void:
	PlayerForms.select_next(player_index)
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -3.5)
	_refresh()
	_portrait.pivot_offset = _portrait.size * Vector2(0.5, 1.0)
	_portrait.scale = Vector2(0.8, 0.8)
	create_tween().tween_property(_portrait, ^"scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	form_changed.emit(PlayerForms.get_selected(player_index))


func _refresh() -> void:
	var form := PlayerForms.get_selected(player_index)
	_portrait.texture = UITokens.portrait(PORTRAITS[form])
	_title.text = UITokens.as_name(PlayerForms.INFO[form]["title"])
	_title.add_theme_color_override(&"font_color", PlayerForms.INFO[form]["color"])
	var role := UITokens.as_name(PlayerForms.INFO[form]["role"])
	disabled = PlayerForms.get_unlocked().size() < 2
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	_role.text = role if disabled else "%s · press to switch" % role
