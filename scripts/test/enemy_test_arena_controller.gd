class_name EnemyTestArenaController
extends Node3D
## Controller for the interactive Enemy Test Arena.
## Manages spawning/cycling all 16 implemented enemies & bosses, multi-spawning,
## healing player & enemies, resetting the arena, and triggering enemy skills on demand.

signal selection_changed(index: int, entry: EnemyTestEntry)
signal enemies_changed(active_count: int)

const MAIN_MENU_SCENE := "res://scenes/temp_playtest/playtest_main_menu.tscn"
const PLAYER_SPAWN_POS := Vector3(0.0, 0.25, 0.0)

@export var catalog: EnemyTestCatalog
@export var auto_spawn_first_enemy: bool = true

@onready var player: PlayerTank = $PlayerTank
@onready var enemy_container: Node3D = $EnemyContainer
@onready var game_ui: GameUIController = $GameUI
@onready var arena_ui: EnemyTestArenaUI = $EnemyTestArenaUI

var selected_index: int = 0
var spawned_enemies: Array[EnemyBase] = []
var player_god_mode: bool = false

var _ring_slot_index: int = 0


func _ready() -> void:
	if player != null:
		player.global_position = PLAYER_SPAWN_POS

	if arena_ui != null:
		arena_ui.bind_controller(self)

	if auto_spawn_first_enemy and catalog != null and not catalog.entries.is_empty():
		call_deferred(&"spawn_selected_replace")


func get_entry_count() -> int:
	return catalog.entries.size() if catalog != null else 0


func get_selected_entry() -> EnemyTestEntry:
	if catalog == null or catalog.entries.is_empty():
		return null
	var idx := clampi(selected_index, 0, catalog.entries.size() - 1)
	return catalog.entries[idx]


func select_enemy(index: int, auto_replace: bool = true) -> void:
	var count := get_entry_count()
	if count <= 0:
		return
	selected_index = posmod(index, count)
	selection_changed.emit(selected_index, get_selected_entry())
	if auto_replace:
		spawn_selected_replace()


func select_next_enemy(auto_replace: bool = true) -> void:
	select_enemy(selected_index + 1, auto_replace)


func select_prev_enemy(auto_replace: bool = true) -> void:
	select_enemy(selected_index - 1, auto_replace)


func spawn_selected_replace() -> EnemyBase:
	clear_all_enemies()
	var spawned := spawn_more_same()
	return spawned


func spawn_more_same() -> EnemyBase:
	var entry := get_selected_entry()
	if entry == null or entry.enemy_scene == null or enemy_container == null:
		return null

	var inst := entry.enemy_scene.instantiate() as EnemyBase
	if inst == null:
		return null

	if inst is HarvesterBoss:
		(inst as HarvesterBoss).skip_intro = true

	var spawn_pos := _compute_ring_spawn_position(entry.spawn_distance)
	inst.position = spawn_pos
	enemy_container.add_child(inst)
	inst.global_position = spawn_pos

	if player != null and is_instance_valid(player) and inst.sensor != null:
		inst.sensor.set_target(player, true)

	spawned_enemies.append(inst)
	_sync_boss_hud(entry, inst)
	enemies_changed.emit(get_living_enemy_count())
	return inst


func clear_all_enemies() -> void:
	spawned_enemies.clear()
	_ring_slot_index = 0
	if enemy_container != null:
		for child in enemy_container.get_children():
			child.queue_free()
	if game_ui != null and game_ui.hud != null:
		game_ui.hud.hide_boss()
	enemies_changed.emit(0)


func get_living_enemy_count() -> int:
	var count := 0
	for e in spawned_enemies:
		if is_instance_valid(e) and e.health != null and not e.health.is_dead:
			count += 1
	return count


func get_primary_enemy() -> EnemyBase:
	for e in spawned_enemies:
		if is_instance_valid(e) and e.health != null and not e.health.is_dead:
			return e
	for e in spawned_enemies:
		if is_instance_valid(e):
			return e
	return null


func get_available_skill_states() -> Array[StringName]:
	var primary := get_primary_enemy()
	if primary == null or primary.state_machine == null:
		return []
	var all_states := primary.state_machine.get_state_names()
	var filtered: Array[StringName] = []
	for s in all_states:
		if s == &"Death" or s == &"Death_Liberation":
			continue
		filtered.append(s)
	return filtered


func trigger_skill_on_enemies(state_name: StringName) -> int:
	var triggered := 0
	for e in spawned_enemies:
		if not is_instance_valid(e) or e.health == null or e.health.is_dead:
			continue
		if e.state_machine == null or not e.state_machine.has_state(state_name):
			continue
		if player != null and is_instance_valid(player) and e.sensor != null:
			e.sensor.set_target(player, true)
		if e.has_method(&"clear_all_cooldowns"):
			e.call(&"clear_all_cooldowns")
		else:
			e._attack_cooldown_remaining = 0.0
			e._state_delay_remaining = 0.0
		if e.state_machine.transition_to(state_name, {}, true):
			triggered += 1
	return triggered


func heal_all_enemies() -> int:
	var healed := 0
	for e in spawned_enemies:
		if not is_instance_valid(e) or e.health == null or e.health.is_dead:
			continue
		e.health.current_health = e.health.max_health
		e.health.health_changed.emit(e.health.current_health, e.health.max_health)
		healed += 1
	return healed


func heal_player() -> void:
	if player == null or not is_instance_valid(player) or player.health == null:
		return
	if player.health.is_dead:
		player.health.is_dead = false
		player.collision_layer = 2
		player.collision_mask = 5
		if player.hurtbox != null:
			player.hurtbox.set_active(true)
			player.hurtbox.invulnerable = player_god_mode
		if player.state_machine != null and player.state_machine.has_state(&"Idle_Combat"):
			player.state_machine.transition_to(&"Idle_Combat", {}, true)
		if game_ui != null:
			if game_ui.death_screen != null:
				game_ui.death_screen.visible = false
			if game_ui.mobile_controls != null:
				game_ui.mobile_controls.set_suppressed(false)
	player.health.current_health = player.health.max_health
	player.health.health_changed.emit(player.health.current_health, player.health.max_health)


func set_player_invulnerable(enabled: bool) -> void:
	player_god_mode = enabled
	if player != null and is_instance_valid(player) and player.hurtbox != null:
		player.hurtbox.invulnerable = enabled


func reset_everything() -> void:
	heal_player()
	if player != null and is_instance_valid(player):
		player.global_position = PLAYER_SPAWN_POS
		player.velocity = Vector3.ZERO
	spawn_selected_replace()


func return_to_main_menu() -> void:
	if get_tree() == null:
		return
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call(&"change_scene", MAIN_MENU_SCENE)
	else:
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _compute_ring_spawn_position(radius: float) -> Vector3:
	# Slot 0 is straight north (-Z) in front of the center player; additional copies fan around in a ring.
	var angle := -PI * 0.5 + float(_ring_slot_index) * (TAU / 8.0)
	_ring_slot_index += 1
	var r := clampf(radius, 4.5, 13.5)
	return Vector3(cos(angle) * r, 0.1, sin(angle) * r)


func _sync_boss_hud(entry: EnemyTestEntry, inst: EnemyBase) -> void:
	if game_ui == null or game_ui.hud == null:
		return
	if entry.is_boss and inst != null and inst.health != null:
		if inst is HarvesterBoss:
			game_ui.hud.bind_boss("THE HARVESTER · FURNACE-MECH", inst.health, [0.5], ["VACUUM"])
		elif inst is ConduitCentipedeBoss:
			game_ui.hud.bind_boss("THE CONDUIT-CENTIPEDE · HYDROPONICS SPINE", inst.health, [0.5], ["PIPE AMBUSH"])
		else:
			game_ui.hud.bind_boss(entry.display_name.to_upper(), inst.health, [0.5], ["P2"])
	else:
		game_ui.hud.hide_boss()
