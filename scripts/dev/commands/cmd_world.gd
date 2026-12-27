extends RefCounted
## Places, Room, Player, Combat, Purse, and Console utility commands for DevConsole.

const DevPoints := preload("res://scripts/dev/dev_points.gd")

const PLACES := {
	"menu": "res://scenes/temp_playtest/playtest_main_menu.tscn",
	"hub": "res://scenes/rooms/base_level.tscn",
	"f1": "res://scenes/rooms/floor1_run.tscn",
	"f2": "res://scenes/rooms/floor2_run.tscn",
	"f3": "res://scenes/rooms/floor3_run.tscn",
	"f4": "res://scenes/rooms/floor4_run.tscn",
	"b1": "res://scenes/rooms/floor1_boss_fight.tscn",
	"b2": "res://scenes/rooms/floor2_boss_fight.tscn",
	"b3": "res://scenes/rooms/floor3_boss_fight.tscn",
	"b4": "res://scenes/rooms/floor4_boss_fight.tscn",
	"intro": "res://scenes/intro/intro_run.tscn",
	"rescue": "res://scenes/intro/rescue_run.tscn",
	"lobby": "res://scenes/ui/screens/coop_lobby_screen.tscn",
	"quest.pup": "res://scenes/rooms/floor1_pup_rescue.tscn",
	"quest.blacksmith": "res://scenes/rooms/floor1_blacksmith_rescue.tscn",
	"quest.gardener": "res://scenes/rooms/floor2_gardener_rescue.tscn",
	"arena.enemy": "res://scenes/test/enemy_test_arena.tscn",
	"arena.power": "res://scenes/test/power_test_arena.tscn",
	"lab.audio": "res://scenes/test/audio_test_lab.tscn",
}


static func register_all(commands: Variant, console: Node) -> void:
	commands.register(
		"goto",
		"goto <place>",
		"Load a floor, boss, hub, quest room, or test arena.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty():
				return {"ok": false, "text": "Usage: goto <place>. Places: %s" % ", ".join(PLACES.keys())}
			var place := String(args[0]).to_lower()
			if not PLACES.has(place):
				return {"ok": false, "text": "Unknown place '%s'. Try: %s" % [place, ", ".join(PLACES.keys())]}
			console.close_console()
			console.goto_place(place, true)
			return {"ok": true, "text": "Loading %s." % place},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return PLACES.keys() if idx == 0 else []
	)

	commands.register(
		"win",
		"win",
		"Clear the current combat room or boss immediately.",
		func(_ctx: Dictionary) -> Dictionary: return _cmd_win(console)
	)

	commands.register(
		"form",
		"form <sprout|tank|stalker|rose>",
		"Switch the active hero's form.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_form(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["sprout", "tank", "stalker", "rose"] if idx == 0 else []
	)

	commands.register(
		"god",
		"god [on|off]",
		"Toggle invincibility (persists across dashes and rooms).",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			var next_state: bool = not console.god_mode
			if not args.is_empty():
				var tok := String(args[0]).to_lower()
				if tok == "on":
					next_state = true
				elif tok == "off":
					next_state = false
				else:
					return {"ok": false, "text": "Usage: god [on|off]"}
			console.set_god_mode(next_state)
			return {"ok": true, "text": "God mode is %s." % ("on" if next_state else "off")},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["on", "off"] if idx == 0 else []
	)

	commands.register(
		"heal",
		"heal [@1|@2|@all]",
		"Restore player(s) to full health.",
		func(ctx: Dictionary) -> Dictionary:
			var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
			if targets.is_empty():
				return {"ok": false, "text": "No player in this scene."}
			for p in targets:
				p.health.heal(p.health.max_health)
			return {"ok": true, "text": "Healed %d player(s)." % targets.size()}
	)

	commands.register(
		"kill",
		"kill [all|boss]",
		"Kill all active enemies or the current boss.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_kill(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["all", "boss"] if idx == 0 else []
	)

	commands.register(
		"scrap",
		"scrap <number>",
		"Add scrap to the active purse (Hub in base, Run in a run).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_currency(ctx, console, true)
	)

	commands.register(
		"seeds",
		"seeds <number>",
		"Add seeds to the active purse (Hub in base, Run in a run).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_currency(ctx, console, false)
	)

	commands.register(
		"help",
		"help [command]",
		"List commands or show help for one command.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if not args.is_empty():
				var info: Dictionary = commands.get_command(String(args[0]))
				if info.is_empty():
					return {"ok": false, "text": "No command named '%s'." % args[0]}
				return {"ok": true, "text": "%s  —  %s" % [info["usage"], info["help"]]}
			var lines: Array[String] = []
			for name: String in commands.all_names():
				var info: Dictionary = commands.get_command(name)
				lines.append("  %-28s %s" % [info["usage"], info["help"]])
			return {"ok": true, "text": "\n".join(lines)},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return commands.all_names() if idx == 0 else []
	)

	commands.register(
		"clear",
		"clear",
		"Clear the console output log.",
		func(_ctx: Dictionary) -> Dictionary:
			console.clear_log()
			return {"ok": true, "text": ""}
	)


static func _cmd_win(console: Node) -> Dictionary:
	var mgr: RoomRunManager = console.find_room_manager()
	if mgr != null:
		mgr.force_win_current_room()
		return {"ok": true, "text": "Room cleared."}
	var scene := console.get_tree().current_scene
	if scene != null and scene.has_method(&"force_clear_enemies"):
		scene.call(&"force_clear_enemies")
		return {"ok": true, "text": "Encounter cleared."}
	var killed := _kill_enemies(console, true)
	if killed > 0:
		return {"ok": true, "text": "Cleared %d boss/enemy." % killed}
	return {"ok": false, "text": "Nothing to win in this scene."}


static func _cmd_form(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: form <sprout|tank|stalker|rose>"}
	var alias := String(args[0]).to_lower()
	if not DevPoints.FORM_ALIASES.has(alias):
		return {"ok": false, "text": "Unknown form '%s'. Use sprout, tank, stalker, or rose." % args[0]}
	var form_id: StringName = DevPoints.FORM_ALIASES[alias]
	var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
	if targets.is_empty():
		PlayerForms.select(0, form_id)
		return {"ok": true, "text": "Selected form: %s." % alias}
	for p in targets:
		PlayerForms.select(p.player_index, form_id)
		var swapped := PlayerForms.swap(p, form_id)
		if swapped != null and console.god_mode:
			swapped.hurtbox.ignores_hits = true
	return {"ok": true, "text": "Switched %d player(s) to %s." % [targets.size(), alias]}


static func _cmd_kill(ctx: Dictionary, console: Node) -> Dictionary:
	var mode := String(ctx["args"][0]).to_lower() if not ctx["args"].is_empty() else "all"
	if not mode in ["all", "boss"]:
		return {"ok": false, "text": "Usage: kill [all|boss]"}
	var count := _kill_enemies(console, mode == "boss")
	return {"ok": true, "text": "Killed %d %s." % [count, "boss(es)" if mode == "boss" else "enemy(ies)"]}


static func _kill_enemies(console: Node, boss_only: bool) -> int:
	var tree := console.get_tree()
	if tree == null:
		return 0
	var count := 0
	for node in tree.get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.health == null or enemy.health.is_dead:
			continue
		if boss_only and not enemy.is_in_group(&"boss"):
			continue
		enemy.health.take_damage(enemy.health.max_health * 10.0)
		count += 1
	return count


static func _cmd_currency(ctx: Dictionary, console: Node, is_scrap: bool) -> Dictionary:
	var args: Array = ctx["args"]
	var label := "scrap" if is_scrap else "seeds"
	if args.is_empty() or not String(args[0]).is_valid_int():
		return {"ok": false, "text": "Usage: %s <number>" % label}
	var delta := int(args[0])
	var in_hub: bool = console.is_in_hub()
	if in_hub:
		var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
		if not err.is_empty():
			return {"ok": false, "text": err}
		console.sandbox.push_undo()
		HubGarden.load_once()
		if is_scrap:
			HubGarden.scrap = maxi(0, HubGarden.scrap + delta)
		else:
			HubGarden.seeds = maxi(0, HubGarden.seeds + delta)
		HubGarden.save()
		console.refresh_hub_if_open()
		var now := HubGarden.scrap if is_scrap else HubGarden.seeds
		return {"ok": true, "text": "Home %s: %d." % [label, now]}
	if is_scrap:
		RunPowers.scrap = maxi(0, RunPowers.scrap + delta)
	else:
		RunPowers.seeds = maxi(0, RunPowers.seeds + delta)
	var run_now := RunPowers.scrap if is_scrap else RunPowers.seeds
	return {"ok": true, "text": "Run %s: %d." % [label, run_now]}
