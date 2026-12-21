class_name UIShowcase
extends Node
## Interactive preview harness for Forest Return's translated UI/HUD screens.
## Press 1–4 or click the top-left switcher bar to cycle between all 4 screens.

@onready var _hud: HudScreen = $HudScreen
@onready var _boon: BoonLiberationScreen = $BoonLiberationScreen
@onready var _trade: RatTradeScreen = $RatTradeScreen
@onready var _death: ReabsorbedSummaryScreen = $ReabsorbedSummaryScreen
@onready var _btn_hud: Button = $SwitcherLayer/Bar/BtnHUD
@onready var _btn_boon: Button = $SwitcherLayer/Bar/BtnBoon
@onready var _btn_trade: Button = $SwitcherLayer/Bar/BtnTrade
@onready var _btn_death: Button = $SwitcherLayer/Bar/BtnDeath

var _screens: Array[CanvasLayer] = []


func _ready() -> void:
	_screens = [_hud, _boon, _trade, _death]
	_btn_hud.pressed.connect(func() -> void: show_screen(0))
	_btn_boon.pressed.connect(func() -> void: show_screen(1))
	_btn_trade.pressed.connect(func() -> void: show_screen(2))
	_btn_death.pressed.connect(func() -> void: show_screen(3))
	show_screen(0)


func show_screen(index: int) -> void:
	for i in _screens.size():
		_screens[i].visible = (i == index)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match (event as InputEventKey).physical_keycode:
		KEY_1:
			show_screen(0)
		KEY_2:
			show_screen(1)
		KEY_3:
			show_screen(2)
		KEY_4:
			show_screen(3)
