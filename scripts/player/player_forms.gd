class_name PlayerForms
extends RefCounted
## Registry of playable forms, who picked which, spawning at markers, and swapping one body for another.

const TANK := &"tank_strong"
const STALKER := &"stalker_mid"
const ROSE := &"rose_fast"
## The player before the first real form. Only the intro uses it, so it is not in ORDER and nobody can pick it.
const SPROUT := &"sprout"
const ORDER: Array[StringName] = [TANK, STALKER, ROSE]
const PORTRAITS := {TANK: "tank", STALKER: "stalker", ROSE: "rose", SPROUT: "sprout"}


static func portrait_id(form: StringName) -> String:
	return String(PORTRAITS.get(form, "tank"))
const INFO := {
	TANK: {"scene": "res://scenes/player/tank/player_tank.tscn", "title": "THE TANK", "role": "STRONG FORM", "color": Color("#62E882"),
		"controls": "• [W A S D] or [Arrow Keys]  —  Move\n• [Left Click] or [J]  —  Hammer: three swings, the last one shakes the ground\n• [Right Click] or [K]  —  Hold to charge a blow that breaks armor and glass. Nothing staggers you while you charge\n• [Space] or [Shift]  —  Dash through danger. Attack while dashing for an uppercut\n• [Q] or [E]  —  Root Slam: spikes hit everything around you"},
	STALKER: {"scene": "res://scenes/player/stalker/player_stalker.tscn", "title": "THE BAMBOO STALKER", "role": "BALANCED FORM", "color": Color("#FFD071"),
		"controls": "• [W A S D] or [Arrow Keys]  —  Move\n• [Left Click] or [J]  —  Spear: thrust, sweep, whirl and a leaping chop. Hit with the tip for more damage: every tip hit lights a joint, up to three\n• [Right Click] or [K]  —  Hold, then vault over enemies and stab down. Uses up the lit joints; with all three, bamboo bursts out of the ground\n• [Space] or [Shift]  —  Dash through danger. Attack while dashing to reap their legs\n• [Q] or [E]  —  Grove Burst: the twirling spear throws shots back, then a ring of bamboo grows that pushes enemies away"},
	ROSE: {"scene": "res://scenes/player/rose/player_rose.tscn", "title": "THE BRIAR ROSE", "role": "FAST FORM", "color": Color("#FF9FBE"),
		"controls": "• [W A S D] or [Arrow Keys]  —  Move\n• [Left Click] or [J]  —  Rapier: four quick steps. Every hit plants a rosebud on the enemy, up to five\n• [Right Click] or [K]  —  Hold, then fly through enemies and make their buds bloom. Let go as the ring flashes for a perfect strike\n• [Space] or [Shift]  —  Two dashes that pass through enemies. A perfect dodge gives one back\n• [Q] or [E]  —  Petal Tempest: whirl while moving, throw shots back, then bloom every bud nearby"},
	SPROUT: {"scene": "res://scenes/player/sprout/player_sprout.tscn", "title": "THE SPROUT", "role": "FIRST BODY", "color": Color("#B7E85C"),
		"controls": "• [W A S D] or [Arrow Keys]  —  Move\n• [Left Click] or [J]  —  Three small punches\n• [Space] or [Shift]  —  Tumble through danger"},
}

## The order in which the Mother Tree learns to grow them, and what has to be done first. The Bamboo Stalker comes
## out of the rescue (Run 2 of the intro), and until then there are no forms at all, whatever else was done.
const UNLOCKS := {STALKER: &"", TANK: &"harvester", ROSE: &"conduit_centipede"}
const HINTS := {TANK: "BEAT THE HARVESTER", ROSE: "BEAT THE CONDUIT-CENTIPEDE", SPROUT: "FACE THE HARVESTER"}

## Whether forms have to be earned. The main menu and the intro turn it on; the Playtest drawer, the F2 panel and
## scenes started from the editor leave everything open. Co-op is always open, because the intro has one hero.
static var story_locks: bool = false

## Choice per player slot; empty until somebody chooses. Lives as long as the game runs.
static var _selected: Array[StringName] = [&"", &""]


static func has_locks() -> bool:
	if not story_locks or not StoryState.is_on():
		return false
	var coop := (Engine.get_main_loop() as SceneTree).root.get_node_or_null(^"CoopSessionManager")
	return coop == null or not coop.call(&"is_coop_enabled")


static func is_unlocked(form_id: StringName) -> bool:
	if not has_locks():
		return true
	if form_id == SPROUT:
		return StoryState.count(StoryState.RAT_PUP_QUEST_ACTIVE) > 0 or StoryState.count(StoryState.RAT_PUP_RESCUED) > 0
	if not UNLOCKS.has(form_id) or not IntroState.is_rescued():
		return false
	return UNLOCKS[form_id] == &"" or StoryState.count(StoryState.BOSS_BEATEN, UNLOCKS[form_id]) > 0


static func get_unlocked() -> Array[StringName]:
	return ORDER.filter(is_unlocked)


static func get_selected(player_index: int) -> StringName:
	var picked := _selected[clampi(player_index, 0, _selected.size() - 1)]
	if picked != &"" and is_unlocked(picked):
		return picked
	if not has_locks():
		return TANK
	for form: StringName in UNLOCKS:
		if is_unlocked(form):
			return form
	return SPROUT


static func select(player_index: int, form_id: StringName) -> void:
	if INFO.has(form_id):
		_selected[clampi(player_index, 0, _selected.size() - 1)] = form_id


static func select_next(player_index: int) -> StringName:
	var open := get_unlocked()
	if open.is_empty():
		return get_selected(player_index)
	var next := open[(open.find(get_selected(player_index)) + 1) % open.size()]
	select(player_index, next)
	return next


static func get_title(form_id: StringName) -> String:
	return "%s · %s" % [INFO[form_id]["title"], INFO[form_id]["role"]]


static func get_scene(form_id: StringName) -> PackedScene:
	return load(INFO[form_id]["scene"]) as PackedScene


## Spawns the selected (or overridden) PlayerBase subclass at `marker` without a placeholder swap.
static func spawn_at_marker(
	marker: Marker3D,
	host: Node = null,
	form_override: StringName = &"",
	p_player_index: int = 0,
	p_start_with_rebirth: bool = false
) -> PlayerBase:
	if marker == null:
		return null
	var psm := marker as PlayerSpawnMarker
	if psm != null and psm.spawned_player != null and is_instance_valid(psm.spawned_player):
		return psm.spawned_player

	var resolved_index := p_player_index if p_player_index != 0 else (psm.player_index if psm != null else 0)
	var resolved_rebirth := p_start_with_rebirth or (psm.start_with_rebirth if psm != null else false)
	var resolved_form := form_override
	if resolved_form == &"" and psm != null:
		resolved_form = psm.override_form_id
	if resolved_form == &"":
		resolved_form = get_selected(resolved_index)

	var target_host := host if host != null else marker.get_parent()
	if target_host == null:
		return null

	var scene := get_scene(resolved_form)
	if scene == null:
		return null
	var fresh := scene.instantiate() as PlayerBase
	if fresh == null:
		return null

	fresh.name = &"Player" if resolved_index == 0 else StringName("PlayerP%d" % (resolved_index + 1))
	fresh.player_index = resolved_index
	fresh.start_with_rebirth = resolved_rebirth
	fresh.transform = marker.transform

	target_host.add_child(fresh)
	if target_host == marker.get_parent():
		target_host.move_child(fresh, marker.get_index() + 1)
	elif marker.is_inside_tree() and fresh.is_inside_tree():
		fresh.global_transform = marker.global_transform

	if psm != null:
		psm.spawned_player = fresh

	var tree := fresh.get_tree()
	if tree != null:
		for camera in tree.get_nodes_in_group(&"main_camera"):
			if camera is IsometricFollowCamera and (camera as IsometricFollowCamera)._target == marker:
				(camera as IsometricFollowCamera).set_target(fresh)

	return fresh


## Resolves an existing PlayerBase or spawns one from a PlayerSpawnMarker / Marker3D in `context`.
static func resolve_spawn(context: Node, player_path: NodePath = NodePath()) -> PlayerBase:
	if context == null:
		return null
	if not player_path.is_empty():
		var target := context.get_node_or_null(player_path)
		if target is PlayerBase:
			return target as PlayerBase
		if target is PlayerSpawnMarker:
			var m := target as PlayerSpawnMarker
			return spawn_at_marker(m, m.get_parent(), m.override_form_id, m.player_index, m.start_with_rebirth)
		if target is Marker3D:
			return spawn_at_marker(target as Marker3D, target.get_parent())

	var default_spawn := context.get_node_or_null(^"PlayerSpawn")
	if default_spawn is PlayerSpawnMarker:
		var m := default_spawn as PlayerSpawnMarker
		return spawn_at_marker(m, m.get_parent(), m.override_form_id, m.player_index, m.start_with_rebirth)
	if default_spawn is Marker3D:
		return spawn_at_marker(default_spawn as Marker3D, default_spawn.get_parent())

	if context.get_tree() != null:
		return context.get_tree().get_first_node_in_group(&"player") as PlayerBase
	return null


## Puts `form_id` where `old` stands, under the same name, and rebinds everything that watched it.
static func swap(old: PlayerBase, form_id: StringName) -> PlayerBase:
	if old == null or (old.stats != null and old.stats.form_id == form_id):
		return old
	var fresh := get_scene(form_id).instantiate() as PlayerBase
	var parent := old.get_parent()
	var index := old.get_index()
	var ratio := old.health.current_health / maxf(old.health.max_health, 1.0)
	fresh.name = old.name
	fresh.player_index = old.player_index
	fresh.start_with_rebirth = old.start_with_rebirth
	fresh.transform = old.transform
	parent.remove_child(old)
	parent.add_child(fresh)
	parent.move_child(fresh, index)
	fresh.health.current_health = clampf(fresh.health.max_health * ratio, 1.0, fresh.health.max_health)
	fresh.hurtbox.ignores_hits = old.hurtbox.ignores_hits
	fresh.hurtbox.invulnerable = fresh.hurtbox.invulnerable or (old.hurtbox.invulnerable and old.state_machine.get_current_state_name() == &"Idle_Combat")

	var tree := fresh.get_tree()
	if tree != null:
		for marker in tree.get_nodes_in_group(&"player_spawn_markers"):
			if marker is PlayerSpawnMarker and (marker as PlayerSpawnMarker).spawned_player == old:
				(marker as PlayerSpawnMarker).spawned_player = fresh
		for camera in tree.get_nodes_in_group(&"main_camera"):
			if camera is IsometricFollowCamera and (camera as IsometricFollowCamera)._target == old:
				(camera as IsometricFollowCamera).set_target(fresh)
		for enemy in tree.get_nodes_in_group(&"enemies"):
			if enemy is EnemyBase and (enemy as EnemyBase).sensor != null and (enemy as EnemyBase).sensor.target == old:
				(enemy as EnemyBase).sensor.set_target(fresh, true)
	for sibling in parent.get_children():
		if sibling is PlayerSpawnMarker and (sibling as PlayerSpawnMarker).spawned_player == old:
			(sibling as PlayerSpawnMarker).spawned_player = fresh
	# Room and arena controllers cache the player in a `player` property.
	var holder := parent
	while holder != null:
		if &"player" in holder and holder.get(&"player") == old:
			holder.set(&"player", fresh)
		for ui in holder.get_children():
			if ui is GameUIController:
				(ui as GameUIController).rebind_player(old, fresh)
		holder = holder.get_parent()
	old.queue_free()
	return fresh
