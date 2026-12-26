class_name StoryScreen
extends CanvasLayer
## A conversation, one speech at a time. StoryDirector opens it and pauses the game behind it.

signal finished

## Presses are ignored for this long after opening, so a swing still being mashed skips nothing.
const INPUT_GUARD := 0.45
const LETTERS_PER_SECOND := 55.0

@onready var _box: Control = $Root/Box
@onready var _portrait: Control = $Root/Box/Row/Portrait
@onready var _picture: TextureRect = $Root/Box/Row/Portrait/Image
@onready var _name: Label = $Root/Box/Row/Words/Name
@onready var _line: Label = $Root/Box/Row/Words/Speech/Line
@onready var _next: Button = $Root/Next
@onready var _skip: Button = $Root/Skip
@onready var _hint: Label = $Root/Box/Row/Words/Hint

var _speeches: Array[Dictionary] = []
var _index: int = 0
var _guard: float = 0.0
var _letters: float = 0.0


func _ready() -> void:
	visible = false
	_next.pressed.connect(advance)
	_skip.pressed.connect(skip)


func present(speeches: Array[Dictionary]) -> void:
	_speeches = speeches
	_index = 0
	_guard = INPUT_GUARD
	_skip.visible = speeches.size() > 1
	visible = true
	_show_speech()
	_next.grab_focus()
	UIAudioHelper.play(self, UIAudioHelper.SFX_TAB, -4.0)
	_box.modulate.a = 0.0
	create_tween().tween_property(_box, ^"modulate:a", 1.0, 0.25)


## The first press finishes the sentence, the next one goes on.
func advance() -> void:
	if not visible or _guard > 0.0:
		return
	if _is_writing():
		_letters = _line.text.length()
		_line.visible_characters = -1
		return
	_index += 1
	if _index >= _speeches.size():
		_close()
		return
	UIAudioHelper.play(self, UIAudioHelper.SFX_HOVER, -6.0)
	_show_speech()


func skip() -> void:
	if visible and _guard <= 0.0:
		_close()


func _process(delta: float) -> void:
	if not visible:
		return
	_guard = maxf(_guard - delta, 0.0)
	if _is_writing():
		_letters += LETTERS_PER_SECOND * delta
		_line.visible_characters = int(_letters) if _is_writing() else -1
	_hint.modulate.a = 0.0 if _is_writing() else 1.0


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		skip()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"attack_light") or event.is_action_pressed(&"p1_attack_light") or event.is_action_pressed(&"p2_attack_light"):
		advance()
		get_viewport().set_input_as_handled()


func _is_writing() -> bool:
	return _letters < _line.text.length()


func _show_speech() -> void:
	var speech := _speeches[_index]
	var speaker: StringName = speech["speaker"]
	_picture.texture = StoryCast.picture_of(speaker)
	_portrait.visible = _picture.texture != null
	_name.text = StoryCast.name_of(speaker)
	_name.visible = _name.text != ""
	_line.text = speech["text"]
	_line.visible_characters = 0
	_letters = 0.0
	_hint.text = ("A  ·  " if PlayerInputController.shows_joypad_hints(self) else "") + ("CONTINUE" if _index < _speeches.size() - 1 else "CLOSE")


func _close() -> void:
	visible = false
	UIAudioHelper.play(self, UIAudioHelper.SFX_CONFIRM, -4.0)
	finished.emit()
