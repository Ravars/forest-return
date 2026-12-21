class_name BoonChoiceCard
extends Button
## Hades-style horizontal upgrade choice card for Plant Liberation / Mask Boon modals.

signal boon_selected(card: BoonChoiceCard)
signal boon_hovered(card: BoonChoiceCard)

@export var boon_title: String = "SAP-SURGE SLAM"
@export var rarity: int = UITokens.Rarity.CANOPY
@export var description_text: String = "Root-Slam leaves glowing moss."
@export var stat_line: String = "▸ +35% Armor / Glass Break"
@export var icon_texture: Texture2D
@export var keywords: Array[Dictionary] = []
@export var is_highlighted: bool = false:
	set(v):
		is_highlighted = v
		_refresh_style()

@onready var _icon_frame: Panel = $Row/IconFrame
@onready var _icon: TextureRect = $Row/IconFrame/Icon
@onready var _title_label: Label = $Row/TextCol/TopRow/TitleLabel
@onready var _rarity_label: Label = $Row/TextCol/TopRow/RarityLabel
@onready var _desc_label: Label = $Row/TextCol/DescLabel
@onready var _stat_label: Label = $Row/TextCol/StatLabel


func _ready() -> void:
	text = ""
	mouse_entered.connect(_on_hover)
	focus_entered.connect(_on_hover)
	pressed.connect(_on_pressed)
	_refresh()


func configure(data: Dictionary) -> void:
	boon_title = String(data.get("title", boon_title))
	rarity = int(data.get("rarity", rarity))
	description_text = String(data.get("description", description_text))
	stat_line = String(data.get("stat", stat_line))
	if data.has("icon") and data["icon"] is Texture2D:
		icon_texture = data["icon"]
	if data.has("keywords") and data["keywords"] is Array:
		keywords.assign(data["keywords"])
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	var r_color := UITokens.get_rarity_color(rarity)
	_title_label.text = boon_title
	_title_label.add_theme_color_override("font_color", r_color)
	_rarity_label.text = UITokens.get_rarity_label(rarity)
	_rarity_label.add_theme_color_override("font_color", r_color)
	_desc_label.text = description_text
	_stat_label.text = stat_line
	_icon.texture = icon_texture
	_icon_frame.add_theme_stylebox_override("panel", UITokens.make_panel_style(UITokens.SURFACE_OBSIDIAN, r_color, 3, 4, 8, 8))
	_refresh_style()


func _refresh_style() -> void:
	if not is_node_ready():
		return
	var border := UITokens.ACCENT_LANTERN if is_highlighted else UITokens.INK_OUTLINE
	var bg := UITokens.SURFACE_ENAMEL if is_highlighted else UITokens.SURFACE_IRON
	var sb := UITokens.make_panel_style(bg, border, 3 if is_highlighted else 2, 4, 16, 12)
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", UITokens.make_panel_style(UITokens.SURFACE_ENAMEL, UITokens.ACCENT_LANTERN_GLOW, 3, 4, 16, 12))
	add_theme_stylebox_override("focus", UITokens.make_panel_style(UITokens.SURFACE_ENAMEL, UITokens.ACCENT_LANTERN, 3, 4, 16, 12))
	add_theme_stylebox_override("pressed", UITokens.make_panel_style(UITokens.SURFACE_OBSIDIAN, UITokens.ACCENT_LANTERN_GLOW, 3, 4, 16, 12))


func _on_hover() -> void:
	boon_hovered.emit(self)


func _on_pressed() -> void:
	boon_selected.emit(self)
