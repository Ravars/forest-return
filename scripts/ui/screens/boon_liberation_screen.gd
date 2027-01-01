class_name BoonLiberationScreen
extends CanvasLayer
## Three powers, choose one. RunRewardFlow opens it for each player in turn.

signal boon_chosen(boon_title: String)
## The card taken, or LOOK_AGAIN for new ones.
signal offer_chosen(index: int)

## Cards ignore presses for this long, so a swing still being mashed does not pick one.
const INPUT_GUARD := 0.45
const LOOK_AGAIN := -1
const SOCKET := preload("res://scenes/ui/components/boon_socket.tscn")

@onready var _header_icon: TextureRect = $Root/Column/Header/Icon
@onready var _header_label: Label = $Root/Column/Header/Title
@onready var _sub_label: Label = $Root/Column/Sub
@onready var _cards_container: HBoxContainer = $Root/Column/Cards
@onready var _look: Button = $Root/Column/Look
@onready var _owned_row: HBoxContainer = $Root/Column/Owned/Sockets
@onready var _owned_label: Label = $Root/Column/Owned/Label

var _guard: float = 0.0
var _answered: bool = false


func _ready() -> void:
	for card: BoonChoiceCard in _cards_container.get_children():
		card.boon_hovered.connect(_on_card_hovered)
		card.boon_selected.connect(_on_card_selected)
	_look.pressed.connect(_on_look_again)
	visibility_changed.connect(func() -> void:
		if visible:
			UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_OPEN, -2.5))


## `reward` is a RunRewards.INFO entry; offers and owned are {"power", "level"}.
func present(reward: Dictionary, offers: Array[Dictionary], owned: Array[Dictionary], player_label: String = "", looks: int = 0) -> void:
	_look.visible = looks > 0
	_look.text = "New cards  ·  %d left" % looks
	_header_icon.texture = reward["icon"]
	_header_label.text = UITokens.as_name(reward["title"])
	_header_label.add_theme_color_override(&"font_color", reward["color"])
	_sub_label.text = "CHOOSE ONE" if player_label.is_empty() else "%s  ·  CHOOSE ONE" % player_label

	for child in _owned_row.get_children():
		child.queue_free()
	_owned_label.text = "YOUR POWERS" if not owned.is_empty() else "THIS IS YOUR FIRST POWER"
	for entry in owned:
		var socket := SOCKET.instantiate() as BoonSocket
		_owned_row.add_child(socket)
		var power: PowerData = entry["power"]
		socket.configure(power.icon, power.rarity(entry["level"]), entry["level"])

	var cards := _cards_container.get_children()
	for i in cards.size():
		var card := cards[i] as BoonChoiceCard
		card.visible = i < offers.size()
		if card.visible:
			card.configure(_card_data(offers[i]["power"], offers[i]["level"], owned))
	var shown := cards.filter(func(c: Node) -> bool: return (c as Control).visible)
	for i in shown.size():
		var card := shown[i] as Control
		card.focus_neighbor_left = card.get_path_to(shown[posmod(i - 1, shown.size())])
		card.focus_neighbor_right = card.get_path_to(shown[(i + 1) % shown.size()])
		if _look.visible:
			card.focus_neighbor_bottom = card.get_path_to(_look)
	_guard = INPUT_GUARD
	_answered = false
	(cards[0] as Control).grab_focus()
	_on_card_hovered(cards[0], false)
	_deal()


## The cards rise into place.
func _deal() -> void:
	var column := $Root/Column as Control
	column.pivot_offset = column.size * Vector2(0.5, 1.0)
	column.modulate.a = 0.0
	column.scale = Vector2.ONE * 0.93
	var tween := create_tween().set_parallel()
	tween.tween_property(column, ^"modulate:a", 1.0, 0.2)
	tween.tween_property(column, ^"scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _card_data(power: PowerData, level: int, owned: Array[Dictionary]) -> Dictionary:
	var was := 0
	for entry in owned:
		if entry["power"] == power:
			was = entry["level"]
	var stat := ""
	if was > 0:
		stat = "Grows from level %d to %d" % [was, level]
	elif power.is_combined():
		stat = "%s and %s together" % [power.family.capitalize(), power.second_family.capitalize()]
	elif power.needs_tree != &"":
		stat = "From the %s at home" % UITokens.as_name(Grove.INFO[power.needs_tree]["title"])
	elif power.is_graft():
		stat = "Changes your weapon until the run ends"
	var keywords: Array[Dictionary] = []
	if power.keyword_title != "":
		keywords.append({"title": power.keyword_title, "body": power.keyword_text})
	return {
		"title": power.title,
		"rarity": power.rarity(level),
		"description": power.describe(level),
		"stat": stat,
		"icon": power.icon,
		"level": level,
		"accent": RunRewards.info_of(power)["color"],
		"keywords": keywords,
	}


func _process(delta: float) -> void:
	_guard = maxf(_guard - delta, 0.0)


## 1, 2 and 3 pick a card too.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not visible or not key.pressed or key.echo:
		return
	var index := key.physical_keycode - KEY_1
	if index >= 0 and index < _cards_container.get_child_count() and (_cards_container.get_child(index) as Control).visible:
		get_viewport().set_input_as_handled()
		_on_card_selected(_cards_container.get_child(index))


func _on_card_hovered(card: BoonChoiceCard, audible: bool = true) -> void:
	if card.is_highlighted and audible:
		return
	if audible:
		UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -5.0)
	for child: BoonChoiceCard in _cards_container.get_children():
		child.is_highlighted = child == card


func _on_look_again() -> void:
	if _guard > 0.0 or _answered:
		return
	_answered = true
	UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_OPEN, -3.0)
	offer_chosen.emit(LOOK_AGAIN)


func _on_card_selected(card: BoonChoiceCard) -> void:
	if _guard > 0.0 or _answered:
		return
	_answered = true
	UIAudioHelper.play(self, UIAudioHelper.SFX_BOON_CHOOSE, -1.5)
	offer_chosen.emit(card.get_index())
	boon_chosen.emit(card.boon_title)
