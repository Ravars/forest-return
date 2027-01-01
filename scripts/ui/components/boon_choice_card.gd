class_name BoonChoiceCard
extends Button
## One power to choose: a tall leaf with its picture, what it does, and what its keyword means.

signal boon_selected(card: BoonChoiceCard)
signal boon_hovered(card: BoonChoiceCard)

@export var boon_title: String = ""
@export var rarity: int = UITokens.Rarity.SPROUT
@export var description_text: String = ""
@export var stat_line: String = ""
@export var icon_texture: Texture2D
@export var level: int = 1
@export var accent: Color = UITokens.ACCENT_SEED
@export var keywords: Array[Dictionary] = []
@export var is_highlighted: bool = false:
	set(v):
		if is_highlighted == v:
			return
		is_highlighted = v
		_animate()

@onready var _art: Panel = $Column/Art
@onready var _icon: TextureRect = $Column/Art/Icon
@onready var _glow: TextureRect = $Column/Art/Glow
@onready var _title_label: Label = $Column/Title
@onready var _rarity_label: Label = $Column/Rarity
@onready var _desc_label: Label = $Column/Description
@onready var _stat_label: Label = $Column/Stat
@onready var _keyword: PanelContainer = $Column/Keyword
@onready var _keyword_label: RichTextLabel = $Column/Keyword/Text

var _tween: Tween = null


func _ready() -> void:
	mouse_entered.connect(func() -> void: boon_hovered.emit(self))
	focus_entered.connect(func() -> void: boon_hovered.emit(self))
	pressed.connect(func() -> void: boon_selected.emit(self))
	_refresh()


func configure(data: Dictionary) -> void:
	boon_title = data["title"]
	rarity = data["rarity"]
	description_text = data["description"]
	stat_line = data["stat"]
	icon_texture = data["icon"]
	level = data["level"]
	accent = data["accent"]
	keywords.assign(data["keywords"])
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	var strength := UITokens.get_rarity_color(rarity)
	_title_label.text = UITokens.as_name(boon_title)
	_rarity_label.text = UITokens.get_rarity_label(rarity)
	if rarity != UITokens.Rarity.GRAFT:
		_rarity_label.text += " · LEVEL %d" % level
	_rarity_label.add_theme_color_override(&"font_color", strength)
	_desc_label.text = description_text
	_stat_label.text = stat_line
	_stat_label.visible = stat_line != ""
	_stat_label.add_theme_color_override(&"font_color", accent)
	_icon.texture = icon_texture
	_glow.modulate = Color(accent, 0.55)
	var plate := UITokens.make_panel_style(accent.darkened(0.72), Color(accent, 0.45), 2, 8, 0, 0)
	plate.fill_bottom = accent.darkened(0.88)
	plate.shadow = 0.0
	plate.veins = 0.06
	_art.add_theme_stylebox_override(&"panel", plate)
	_keyword.visible = not keywords.is_empty()
	if not keywords.is_empty():
		_keyword_label.text = "[color=#%s][b]%s[/b][/color]  %s" % [accent.to_html(false), UITokens.as_name(keywords[0]["title"]), keywords[0]["body"]]


## The chosen one steps forward; the others wait in the shade.
func _animate() -> void:
	if not is_inside_tree():
		return
	pivot_offset = size * 0.5
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, ^"scale", Vector2.ONE * (1.04 if is_highlighted else 0.97), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, ^"modulate", Color.WHITE if is_highlighted else Color(0.78, 0.78, 0.76), 0.16)
	z_index = 1 if is_highlighted else 0
