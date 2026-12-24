extends Node3D
## Dressing room: every rat side by side, then a crowd of random villagers. Left / Right change the clip.

const FOLDER := "res://resources/allies/rats/"
const PER_ROW := 8

var _rats: Array[RatCharacter] = []
var _clip: int = -1
@onready var _label: Label = $CanvasLayer/Label


func _ready() -> void:
	var outfits: Array[RatOutfit] = []
	for file in ResourceLoader.list_directory(FOLDER):
		outfits.append(load(FOLDER + file) as RatOutfit)
	while outfits.size() % PER_ROW != 0 or outfits.size() < PER_ROW * 3:
		outfits.append(RatOutfit.make_villager(outfits.size()))
	for i in outfits.size():
		var rat := RatCharacter.new()
		rat.outfit = outfits[i]
		add_child(rat)
		rat.position = Vector3((i % PER_ROW - (PER_ROW - 1) * 0.5) * 1.45, 0.0, (i / PER_ROW) * -1.9)
		rat.rotation.y = PI
		_rats.append(rat)
		var tag := Label3D.new()
		tag.text = outfits[i].display_name
		tag.font_size = 40
		tag.pixel_size = 0.004
		tag.position = rat.position + Vector3(0.0, 0.06, 0.62)
		tag.rotation.x = -PI * 0.5
		add_child(tag)
	_show()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_right"):
		change_clip(1)
	elif event.is_action_pressed(&"ui_left"):
		change_clip(-1)


func change_clip(by: int) -> void:
	var total := RatKit.get_clip_names().size()
	_clip = wrapi(_clip + by, -1, total)
	_show()


func _show() -> void:
	for rat in _rats:
		if _clip < 0:
			rat.play(rat.outfit.idle_clip)
		else:
			rat.play(RatKit.get_clip_names()[_clip])
	_label.text = "Clip: %s   (left / right)" % ("own habit" if _clip < 0 else String(RatKit.get_clip_names()[_clip]))
