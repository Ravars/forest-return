class_name CurrencyCounter
extends HBoxContainer
## Right-aligned tabular currency readout (Scrap / Seeds) with live cost delta preview.

@export var icon_texture: Texture2D:
	set(v):
		icon_texture = v
		_refresh()
@export var amount: int = 0:
	set(v):
		amount = max(v, 0)
		_refresh()
@export var accent_color: Color = UITokens.ACCENT_SCRAP:
	set(v):
		accent_color = v
		_refresh()
@export var currency_name: String = "SCRAP"

@onready var _delta_label: Label = $DeltaLabel
@onready var _amount_label: Label = $AmountLabel
@onready var _icon: TextureRect = $Icon

var _preview_cost: int = 0
var _has_preview: bool = false


func _ready() -> void:
	_refresh()


func set_preview_cost(cost: int) -> void:
	_has_preview = cost > 0
	_preview_cost = cost
	_refresh()


func clear_preview() -> void:
	_has_preview = false
	_preview_cost = 0
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return

	_icon.texture = icon_texture
	_amount_label.text = str(amount)
	_amount_label.add_theme_color_override("font_color", UITokens.TEXT_PRIMARY)

	if _has_preview:
		var remaining := amount - _preview_cost
		var affordable := remaining >= 0
		_delta_label.visible = true
		_delta_label.text = "→ %d" % remaining if affordable else "(-%d)" % abs(remaining)
		_delta_label.add_theme_color_override("font_color", accent_color if affordable else UITokens.ACCENT_DANGER_HP)
	else:
		_delta_label.visible = false
