class_name CurrencyCounter
extends HBoxContainer
## Scrap or seeds: how much there is, and what would be left after the trade being looked at.

@export var icon_texture: Texture2D:
	set(v):
		icon_texture = v
		_refresh()
@export var amount: int = 0:
	set(v):
		if v > amount:
			_pop()
		amount = maxi(v, 0)
		_refresh()
@export var accent_color: Color = UITokens.ACCENT_SCRAP:
	set(v):
		accent_color = v
		_refresh()

@onready var _delta_label: Label = $DeltaLabel
@onready var _amount_label: Label = $AmountLabel
@onready var _icon: TextureRect = $Icon

var _preview_cost: int = 0
var _pop_tween: Tween = null


func _ready() -> void:
	_refresh()


func set_preview_cost(cost: int) -> void:
	_preview_cost = cost
	_refresh()


func clear_preview() -> void:
	set_preview_cost(0)


func _pop() -> void:
	if not is_node_ready() or not is_inside_tree() or (_pop_tween != null and _pop_tween.is_running()):
		return
	_icon.pivot_offset = _icon.size * 0.5
	_pop_tween = create_tween()
	_pop_tween.tween_property(_icon, ^"scale", Vector2.ONE * 1.3, 0.07)
	_pop_tween.tween_property(_icon, ^"scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh() -> void:
	if not is_node_ready():
		return
	_icon.texture = icon_texture
	_amount_label.text = str(amount)
	var left := amount - _preview_cost
	_delta_label.visible = _preview_cost > 0
	_delta_label.text = "%d →" % left if left >= 0 else "%d short" % -left
	_delta_label.add_theme_color_override(&"font_color", accent_color if left >= 0 else UITokens.ACCENT_DANGER_GLOW)
