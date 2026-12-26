class_name PlayerSpawnMarker
extends Marker3D
## Authoring-time spawn point for playable forms. Replaces Tank placeholder instances in scenes
## by spawning the selected (or overridden) PlayerBase subclass directly without an intermediate swap.

@export var player_index: int = 0
@export var override_form_id: StringName = &""
@export var start_with_rebirth: bool = false
@export var auto_spawn: bool = true

var spawned_player: PlayerBase = null


func _ready() -> void:
	add_to_group(&"player_spawn_markers")
	if auto_spawn and spawned_player == null:
		call_deferred(&"_ensure_spawned")


func _ensure_spawned() -> void:
	if not is_inside_tree():
		return
	if spawned_player != null and is_instance_valid(spawned_player):
		return
	spawned_player = PlayerForms.spawn_at_marker(self, get_parent(), override_form_id, player_index, start_with_rebirth)
	if player_index == 0 and spawned_player != null:
		CoopPlayerSpawner.ensure_coop_players(get_parent(), spawned_player)
