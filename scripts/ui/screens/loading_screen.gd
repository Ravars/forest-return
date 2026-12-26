class_name LoadingScreen
extends CanvasLayer
## Shown between scenes: where you are going, how far along it is, and a tip.

const PLACES := {
	"floor1_run": "The Trashbin", "floor1_boss_fight": "The Harvester", "floor2_run": "Hydroponics Labs",
	"floor2_boss_fight": "The Conduit-Centipede", "floor3_run": "The Conservatory",
	"floor3_boss_fight": "The Sovereign Glasshouse", "floor4_run": "The False Desert",
	"floor4_boss_fight": "The Oasis Engine", "base_level": "The Mother Tree",
}
const TIPS: Array[String] = [
	"The sign on a door shows the reward behind it.",
	"Robots grow plants in glass containers. Break one and it becomes seeds.",
	"Heavy attacks break armor and glass.",
	"Rats take scrap for goods. Their elder prefers seeds.",
	"A power you already own can come back stronger.",
	"Dash through an attack, not away from it.",
]

@onready var _place: Label = $Root/Column/Place
@onready var _message: Label = $Root/Column/Message
@onready var _bar: GlassGauge = $Root/Column/Bar
@onready var _tip: Label = $Root/Tip

## From 0 to 100.
var progress: float = 0.0:
	set(v):
		progress = v
		if is_node_ready():
			_bar.current_value = v
var message: String = "LOADING":
	set(v):
		message = v
		if is_node_ready():
			_message.text = v


func show_for(scene_path: String) -> void:
	var place: String = PLACES.get(scene_path.get_file().get_basename(), "Forest Return")
	# The same place twice in a row is one wait: the tip stays.
	if not visible or _place.text != place:
		_tip.text = TIPS.pick_random()
	_place.text = place
	message = "LOADING"
	progress = 5.0
	visible = true
