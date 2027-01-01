class_name DungeonPrompt
extends Area3D
## A spot where a player can press the interact button. Shows what the button does while somebody stands there.

signal used(player: PlayerBase)

@export var text: String = "LOOK"
@export var radius: float = 1.5
@export var label_height: float = 1.9

var enabled: bool = true:
	set(value):
		enabled = value
		_refresh()

var _standing: Array[PlayerBase] = []
var _label: Label3D = null
var _source_id: StringName = &""


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 # Player layer
	monitorable = false
	_source_id = StringName("dungeon_prompt_%d" % get_instance_id())
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = radius
	cylinder.height = 2.5
	shape.shape = cylinder
	shape.position.y = 1.25
	add_child(shape)
	_label = WorldSign3D.make_label("", Color("#FFD071"))
	_label.font_size = 38
	_label.position.y = label_height
	add_child(_label)
	body_entered.connect(func(body: Node3D) -> void:
		if body is PlayerBase and not _standing.has(body):
			_standing.append(body)
			_refresh())
	body_exited.connect(func(body: Node3D) -> void:
		if body is PlayerBase:
			_release(body)
			_standing.erase(body)
			_refresh())
	_refresh()


func _exit_tree() -> void:
	for player in _standing:
		_release(player)
	_standing.clear()


func _refresh() -> void:
	if _label == null:
		return
	for player in _standing:
		if not enabled:
			_release(player)
		elif is_instance_valid(player) and player.input_controller != null:
			player.input_controller.set_interact_source(_source_id, true)
			var press := _on_pressed.bind(player)
			if not player.input_controller.interact_pressed.is_connected(press):
				player.input_controller.interact_pressed.connect(press)
	_label.visible = enabled and not _standing.is_empty()
	if _label.visible:
		var pad := PlayerInputController.shows_joypad_hints(self, _standing[0].player_index)
		_label.text = "%s  %s" % ["[X / LB]" if pad else "[E / CLICK]", text]


func _release(player: PlayerBase) -> void:
	if not is_instance_valid(player) or player.input_controller == null:
		return
	player.input_controller.set_interact_source(_source_id, false)
	var press := _on_pressed.bind(player)
	if player.input_controller.interact_pressed.is_connected(press):
		player.input_controller.interact_pressed.disconnect(press)


func _on_pressed(player: PlayerBase) -> void:
	if enabled and _standing.has(player) and not player.health.is_dead:
		used.emit(player)
