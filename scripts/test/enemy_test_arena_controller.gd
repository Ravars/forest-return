class_name EnemyTestArenaController
extends Node3D
## Controller for the interactive Enemy Test Arena.
## Manages spawning/cycling all 16 implemented enemies & bosses, multi-spawning,
## healing player & enemies, resetting the arena, and triggering enemy skills on demand.

signal selection_changed(index: int, entry: EnemyTestEntry)
signal enemies_changed(active_count: int)
signal encounter_selection_changed(index: int, label: String)
signal encounter_state_changed(summary: String)
signal wave_queue_changed()
signal queued_wave_started(wave_index: int, total_waves: int)
signal queued_wave_cleared(wave_index: int, total_waves: int)
signal wave_queue_completed(total_waves: int)

const MAIN_MENU_SCENE := "res://scenes/temp_playtest/playtest_main_menu.tscn"
const PLAYER_SPAWN_POS := Vector3(0.0, 0.25, 0.0)

@export var catalog: EnemyTestCatalog
@export var floor_pools: Array[FloorRoomPool] = []
@export var auto_spawn_first_enemy: bool = true

var player: PlayerBase = null
@onready var enemy_container: Node3D = $EnemyContainer
@onready var game_ui: GameUIController = $GameUI
@onready var arena_ui: EnemyTestArenaUI = $EnemyTestArenaUI

var selected_index: int = 0
var selected_encounter_index: int = 0
var spawned_enemies: Array[EnemyBase] = []
var player_god_mode: bool = false
var wave_director: RoomWaveDirector = null

var _ring_slot_index: int = 0
var _encounter_entries: Array[Dictionary] = []
var _active_encounter_config: RoomEncounterConfig = null
## Challenge Wave Queue: each item is an Array of EnemyTestEntry (or PackedScene dicts) spawned together.
var draft_wave: Array[Dictionary] = []
var wave_queue: Array[Array] = []
var queue_cursor: int = -1
var queue_wave_cleared: bool = false


func _ready() -> void:
	player = PlayerForms.resolve_spawn(self, ^"PlayerSpawn")
	if player != null:
		player.global_position = PLAYER_SPAWN_POS
		CoopPlayerSpawner.ensure_coop_players(self, player)
		CoopPlayerSpawner.place_players_at(self, PLAYER_SPAWN_POS, Vector3.FORWARD)

	_build_encounter_entries()
	_setup_wave_director()

	if arena_ui != null:
		arena_ui.bind_controller(self)

	if auto_spawn_first_enemy and catalog != null and not catalog.entries.is_empty():
		call_deferred(&"spawn_selected_replace")


func _build_encounter_entries() -> void:
	_encounter_entries.clear()
	for pool in floor_pools:
		if pool == null:
			continue
		for enc in pool.encounter_pool:
			if enc == null:
				continue
			var label := "[%s] %s (%dW)" % [pool.floor_code, enc.encounter_name, enc.waves.size()]
			_encounter_entries.append({
				"floor_code": pool.floor_code,
				"config": enc,
				"label": label,
			})


func _setup_wave_director() -> void:
	wave_director = RoomWaveDirector.new()
	wave_director.name = "RoomWaveDirector"
	add_child(wave_director)
	wave_director.enemy_spawned.connect(_on_encounter_enemy_spawned)
	wave_director.wave_started.connect(_on_encounter_wave_started)
	wave_director.wave_cleared.connect(_on_encounter_wave_cleared)
	wave_director.all_waves_cleared.connect(_on_encounter_all_waves_cleared)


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
	if entry == null:
		return null
	return _spawn_entry(entry)


func _spawn_entry(entry: EnemyTestEntry) -> EnemyBase:
	if entry == null or entry.enemy_scene == null or enemy_container == null:
		return null
	return _spawn_enemy_scene(entry.enemy_scene, entry.spawn_distance, entry)


func _spawn_enemy_scene(scene: PackedScene, spawn_distance: float = 8.0, entry: EnemyTestEntry = null) -> EnemyBase:
	if scene == null or enemy_container == null:
		return null

	var inst := scene.instantiate() as EnemyBase
	if inst == null:
		return null

	if inst is HarvesterBoss:
		(inst as HarvesterBoss).skip_intro = true

	var spawn_pos := _compute_ring_spawn_position(spawn_distance)
	inst.position = spawn_pos
	enemy_container.add_child(inst)
	inst.global_position = spawn_pos

	if player != null and is_instance_valid(player) and inst.sensor != null:
		inst.sensor.set_target(player, true)

	if not inst.died.is_connected(_on_spawned_enemy_died):
		inst.died.connect(_on_spawned_enemy_died)

	spawned_enemies.append(inst)
	if entry != null:
		_sync_boss_hud(entry, inst)
	enemies_changed.emit(get_living_enemy_count())
	return inst


# ── Challenge Wave Queue (God of War style wave-by-wave trials) ─────────────

func add_selected_to_draft_wave() -> int:
	var entry := get_selected_entry()
	if entry == null or entry.enemy_scene == null:
		return draft_wave.size()
	draft_wave.append({
		"label": entry.display_name,
		"scene": entry.enemy_scene,
		"distance": entry.spawn_distance,
		"entry": entry,
	})
	wave_queue_changed.emit()
	return draft_wave.size()


func commit_draft_wave() -> int:
	if draft_wave.is_empty():
		return wave_queue.size()
	wave_queue.append(draft_wave.duplicate())
	draft_wave.clear()
	wave_queue_changed.emit()
	return wave_queue.size()


func queue_selected_encounter() -> int:
	var cfg := get_selected_encounter()
	if cfg == null:
		return wave_queue.size()
	if not draft_wave.is_empty():
		commit_draft_wave()
	for w in cfg.waves:
		if w == null:
			continue
		var wave_items: Array[Dictionary] = []
		for e in w.entries:
			if e == null or e.enemy_scene == null:
				continue
			var label := e.enemy_scene.resource_path.get_file().trim_suffix(".tscn").capitalize()
			for _i in range(maxi(e.roll_count(), 1)):
				wave_items.append({
					"label": label,
					"scene": e.enemy_scene,
					"distance": 9.0,
					"entry": null,
				})
		if not wave_items.is_empty():
			wave_queue.append(wave_items)
	wave_queue_changed.emit()
	return wave_queue.size()


func has_next_queued_wave() -> bool:
	var total := wave_queue.size() + (1 if not draft_wave.is_empty() else 0)
	return (queue_cursor + 1) < total


func next_queued_wave() -> bool:
	if not draft_wave.is_empty() and (queue_cursor + 1) >= wave_queue.size():
		commit_draft_wave()
	if wave_queue.is_empty() or (queue_cursor + 1) >= wave_queue.size():
		return false

	queue_cursor += 1
	queue_wave_cleared = false
	clear_all_enemies()

	var wave_items: Array = wave_queue[queue_cursor]
	for item in wave_items:
		var d := item as Dictionary
		if d.is_empty():
			continue
		_spawn_enemy_scene(
			d.get("scene") as PackedScene,
			float(d.get("distance", 8.5)),
			d.get("entry") as EnemyTestEntry
		)

	queued_wave_started.emit(queue_cursor + 1, wave_queue.size())
	wave_queue_changed.emit()
	return true


func restart_wave_queue() -> bool:
	if not draft_wave.is_empty() and wave_queue.is_empty():
		commit_draft_wave()
	if wave_queue.is_empty():
		return false
	queue_cursor = -1
	queue_wave_cleared = false
	return next_queued_wave()


func clear_wave_queue() -> void:
	draft_wave.clear()
	wave_queue.clear()
	queue_cursor = -1
	queue_wave_cleared = false
	wave_queue_changed.emit()


func get_wave_queue_status_text() -> String:
	if wave_queue.is_empty() and draft_wave.is_empty():
		return ""
	if queue_cursor < 0:
		var total := wave_queue.size() + (1 if not draft_wave.is_empty() else 0)
		return "Queue Ready (%d wave%s) — press Next Wave [N]" % [total, "" if total == 1 else "s"]
	var current := queue_cursor + 1
	var total := wave_queue.size()
	if queue_wave_cleared:
		if has_next_queued_wave():
			return "Wave %d/%d CLEARED — press Next Wave [N]" % [current, total]
		return "CHALLENGE COMPLETE (%d/%d waves cleared!)" % [total, total]
	return "Challenge Wave %d/%d" % [current, total]


func get_wave_queue_preview_lines() -> String:
	var parts: Array[String] = []
	for i in range(wave_queue.size()):
		var prefix := "▶ " if i == queue_cursor else ("✓ " if i < queue_cursor else "")
		parts.append("%sW%d: %s" % [prefix, i + 1, _summarize_wave_items(wave_queue[i])])
	if not draft_wave.is_empty():
		parts.append("Draft: %s" % _summarize_wave_items(draft_wave))
	return "\n".join(parts) if not parts.is_empty() else "(Queue empty — Add enemies or Queue Encounter)"


func _summarize_wave_items(items: Array) -> String:
	var counts: Dictionary = {}
	var order: Array[String] = []
	for item in items:
		var lbl := String((item as Dictionary).get("label", "Enemy"))
		if not counts.has(lbl):
			counts[lbl] = 0
			order.append(lbl)
		counts[lbl] = int(counts[lbl]) + 1
	var out: Array[String] = []
	for lbl in order:
		var c := int(counts[lbl])
		out.append("%dx %s" % [c, lbl] if c > 1 else lbl)
	return ", ".join(out)


func get_encounter_count() -> int:
	return _encounter_entries.size()


func get_encounter_labels() -> Array[String]:
	var labels: Array[String] = []
	for item in _encounter_entries:
		labels.append(String(item.get("label", "")))
	return labels


func get_selected_encounter() -> RoomEncounterConfig:
	if _encounter_entries.is_empty():
		return null
	var idx := clampi(selected_encounter_index, 0, _encounter_entries.size() - 1)
	return _encounter_entries[idx].get("config") as RoomEncounterConfig


func select_encounter(index: int, auto_spawn: bool = false) -> void:
	var count := get_encounter_count()
	if count <= 0:
		return
	selected_encounter_index = posmod(index, count)
	var label := String(_encounter_entries[selected_encounter_index].get("label", ""))
	encounter_selection_changed.emit(selected_encounter_index, label)
	if auto_spawn:
		spawn_selected_encounter()


func select_next_encounter(auto_spawn: bool = false) -> void:
	select_encounter(selected_encounter_index + 1, auto_spawn)


func select_prev_encounter(auto_spawn: bool = false) -> void:
	select_encounter(selected_encounter_index - 1, auto_spawn)


func is_encounter_active() -> bool:
	return _active_encounter_config != null and wave_director != null and wave_director.state != RoomWaveDirector.DirectorState.IDLE


func spawn_selected_encounter() -> bool:
	var cfg := get_selected_encounter()
	if cfg == null or wave_director == null or enemy_container == null:
		return false

	clear_all_enemies()
	_active_encounter_config = cfg
	wave_director.configure_room(self, player, cfg, null, enemy_container)
	wave_director.trigger_encounter_now()
	encounter_state_changed.emit(get_encounter_status_text())
	return true


func clear_current_wave() -> int:
	if wave_director == null or wave_director.state != RoomWaveDirector.DirectorState.WAVE_ACTIVE:
		return 0
	var defeated := 0
	for e in spawned_enemies.duplicate():
		if not is_instance_valid(e) or e.health == null or e.health.is_dead:
			continue
		if e.hurtbox != null:
			e.hurtbox.invulnerable = false
			e.hurtbox.deflects_light_frontal = false
			e.hurtbox.receive_hit(HitData.create(99999.0, HitData.HitStrength.HEAVY, 4.0, Vector3.FORWARD, player))
			defeated += 1
	return defeated


func get_encounter_status_text() -> String:
	if _active_encounter_config == null or wave_director == null:
		return ""
	match wave_director.state:
		RoomWaveDirector.DirectorState.WAVE_ACTIVE:
			var dropping := wave_director.spawner.get_active_drop_count() if wave_director.spawner != null else 0
			if dropping > 0:
				return "Wave %d/%d (Dropping: %d)" % [wave_director.current_wave_index, wave_director.total_waves, dropping]
			return "Wave %d/%d" % [wave_director.current_wave_index, wave_director.total_waves]
		RoomWaveDirector.DirectorState.BETWEEN_WAVES:
			return "Next Wave (%d/%d)..." % [wave_director.current_wave_index + 1, wave_director.total_waves]
		RoomWaveDirector.DirectorState.ENCOUNTER_CLEARED:
			return "Encounter Cleared!"
		_:
			return ""


func clear_all_enemies() -> void:
	if wave_director != null:
		wave_director.reset()
	_active_encounter_config = null
	spawned_enemies.clear()
	_ring_slot_index = 0
	if enemy_container != null:
		for child in enemy_container.get_children():
			child.queue_free()
	if game_ui != null and game_ui.hud != null:
		game_ui.hud.hide_boss()
	enemies_changed.emit(0)
	encounter_state_changed.emit("")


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
	var players := CoopPlayerSpawner.get_all_players(self)
	if players.is_empty() and player != null and is_instance_valid(player):
		players.append(player)
	for pt in players:
		if pt == null or not is_instance_valid(pt) or pt.health == null:
			continue
		if pt.health.is_dead:
			pt.revive_at(pt.global_position, 1.0)
			if pt.hurtbox != null:
				pt.hurtbox.invulnerable = false
				pt.hurtbox.ignores_hits = player_god_mode
		else:
			pt.health.current_health = pt.health.max_health
			pt.health.health_changed.emit(pt.health.current_health, pt.health.max_health)
	if game_ui != null:
		if game_ui.death_screen != null:
			game_ui.death_screen.visible = false
		if game_ui.mobile_controls != null:
			game_ui.mobile_controls.set_suppressed(false)


func set_player_invulnerable(enabled: bool) -> void:
	player_god_mode = enabled
	for pt in CoopPlayerSpawner.get_all_players(self):
		if pt != null and is_instance_valid(pt) and pt.hurtbox != null:
			pt.hurtbox.ignores_hits = enabled


func reset_everything() -> void:
	var was_encounter := _active_encounter_config != null
	heal_player()
	CoopPlayerSpawner.place_players_at(self, PLAYER_SPAWN_POS, Vector3.FORWARD)
	if was_encounter:
		spawn_selected_encounter()
	else:
		spawn_selected_replace()


func return_to_main_menu() -> void:
	if get_tree() == null:
		return
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call(&"change_scene", MAIN_MENU_SCENE)
	else:
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _on_encounter_enemy_spawned(enemy: EnemyBase) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	if not spawned_enemies.has(enemy):
		spawned_enemies.append(enemy)
	if not enemy.died.is_connected(_on_spawned_enemy_died):
		enemy.died.connect(_on_spawned_enemy_died)
	enemies_changed.emit(get_living_enemy_count())
	encounter_state_changed.emit(get_encounter_status_text())


func _on_spawned_enemy_died(_enemy: EnemyBase) -> void:
	var living := get_living_enemy_count()
	enemies_changed.emit(living)
	encounter_state_changed.emit(get_encounter_status_text())
	if queue_cursor >= 0 and not queue_wave_cleared and living == 0:
		queue_wave_cleared = true
		queued_wave_cleared.emit(queue_cursor + 1, wave_queue.size())
		if not has_next_queued_wave():
			wave_queue_completed.emit(wave_queue.size())
		wave_queue_changed.emit()


func _on_encounter_wave_started(_wave_index: int, _total_waves: int) -> void:
	encounter_state_changed.emit(get_encounter_status_text())


func _on_encounter_wave_cleared(_wave_index: int, _total_waves: int) -> void:
	encounter_state_changed.emit(get_encounter_status_text())


func _on_encounter_all_waves_cleared() -> void:
	encounter_state_changed.emit(get_encounter_status_text())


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
			var centipede := inst as ConduitCentipedeBoss
			game_ui.hud.bind_boss("The Conduit-Centipede", centipede.health, [centipede.boss_data.phase2_hp_ratio, centipede.boss_data.frenzy_hp_ratio], ["Pipe ambush", "Frenzy"], "conduit_centipede")
			game_ui.hud.bind_boss_guard(centipede, centipede.segment_broken, "ARMOUR %d/%d", centipede.get_intact_plate_count, ConduitCentipedeBoss.PLATES.size())
		elif inst is SovereignGlasshouseBoss:
			var sovereign := inst as SovereignGlasshouseBoss
			game_ui.hud.bind_boss("The Sovereign Glasshouse", sovereign.health, [sovereign.boss_data.phase2_hp_ratio, sovereign.boss_data.phase3_hp_ratio], ["Dome cracks", "Overgrown"], "sovereign_glasshouse")
			game_ui.hud.bind_boss_guard(sovereign, sovereign.shield_broken, "SHIELDS %d/%d", sovereign.get_intact_shield_count, SovereignGlasshouseBoss.SHIELD_COUNT)
		else:
			game_ui.hud.bind_boss(entry.display_name.to_upper(), inst.health, [0.5], ["P2"])
	else:
		game_ui.hud.hide_boss()
