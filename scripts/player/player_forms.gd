class_name PlayerForms
extends RefCounted
## Registry of playable forms, who picked which, and swapping one body for another.
## Levels keep a Tank instance as the placeholder; the chosen form replaces it on load.

const TANK := &"tank_strong"
const ROSE := &"rose_fast"
const ORDER: Array[StringName] = [TANK, ROSE]
const INFO := {
	TANK: {"scene": "res://scenes/player/tank/player_tank.tscn", "title": "THE TANK", "role": "STRONG FORM", "color": Color("#62E882"),
		"controls": "• [W A S D] or [Arrow Keys]  —  Move\n• [Left Click] or [J]  —  3-Hit Maul Combo (Cleave → Reverse → Earthshatter)\n• [Hold Right Click] or [K]  —  Charged Heavy: Timber-Breaker (Super Armor & Armor/Glass Break)\n• [Space] or [Shift]  —  Root-Step Dash (i-frames; press LMB during dash for Uppercut)\n• [Q] or [E]  —  Seismic Root-Slam (360° AoE Special with Super Armor)"},
	ROSE: {"scene": "res://scenes/player/rose/player_rose.tscn", "title": "THE BRIAR ROSE", "role": "FAST FORM", "color": Color("#FF9FBE"),
		"controls": "• [W A S D] or [Arrow Keys]  —  Move\n• [Left Click] or [J]  —  4-Step Rapier Combo (Thrust → Cut → Flurry → Pirouette). Every hit plants a rosebud, up to 5\n• [Hold Right Click] or [K]  —  Rose Lance: fly through enemies and make their buds bloom. Release as the ring flashes for a PERFECT\n• [Space] or [Shift]  —  Petal-Step: 2 charges, passes through enemies (press LMB during dash for the Flèche). A perfect dodge returns a charge\n• [Q] or [E]  —  Petal Tempest: whirl while moving, throw projectiles back, then bloom every bud nearby"},
}

## Choice per player slot. Lives as long as the game runs.
static var _selected: Array[StringName] = [TANK, TANK]


static func get_selected(player_index: int) -> StringName:
	return _selected[clampi(player_index, 0, _selected.size() - 1)]


static func select(player_index: int, form_id: StringName) -> void:
	if INFO.has(form_id):
		_selected[clampi(player_index, 0, _selected.size() - 1)] = form_id


static func select_next(player_index: int) -> StringName:
	var next := ORDER[(ORDER.find(get_selected(player_index)) + 1) % ORDER.size()]
	select(player_index, next)
	return next


static func get_title(form_id: StringName) -> String:
	return "%s · %s" % [INFO[form_id]["title"], INFO[form_id]["role"]]


static func get_scene(form_id: StringName) -> PackedScene:
	return load(INFO[form_id]["scene"]) as PackedScene


## Only the Tank acts as a placeholder: a form that was placed on purpose is left alone.
static func replace_placeholder(player: PlayerTank) -> void:
	if player.stats == null or player.stats.form_id != TANK or get_selected(player.player_index) == TANK:
		return
	_replace_later.call_deferred(player)


static func _replace_later(player: PlayerTank) -> void:
	if is_instance_valid(player) and player.is_inside_tree():
		swap(player, get_selected(player.player_index))


## Puts `form_id` where `old` stands, under the same name, and rebinds everything that watched it.
static func swap(old: PlayerTank, form_id: StringName) -> PlayerTank:
	if old.stats.form_id == form_id:
		return old
	var fresh := get_scene(form_id).instantiate() as PlayerTank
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
	fresh.hurtbox.invulnerable = fresh.hurtbox.invulnerable or (old.hurtbox.invulnerable and old.state_machine.get_current_state_name() == &"Idle_Combat")

	var tree := fresh.get_tree()
	for camera in tree.get_nodes_in_group(&"main_camera"):
		if camera is IsometricFollowCamera and (camera as IsometricFollowCamera)._target == old:
			(camera as IsometricFollowCamera).set_target(fresh)
	for enemy in tree.get_nodes_in_group(&"enemies"):
		if enemy is EnemyBase and (enemy as EnemyBase).sensor != null and (enemy as EnemyBase).sensor.target == old:
			(enemy as EnemyBase).sensor.set_target(fresh, true)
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
