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
			if DemoMode.is_web_demo() and place in ["f2", "f3", "f4", "b2", "b3", "b4"]:
				return {"ok": false, "text": "Floor 2-4 locked in Web Demo."}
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
		"restart",
		"restart",
		"Reload the current scene.",
		func(_ctx: Dictionary) -> Dictionary:
			console.close_console()
			if console.auto_change_scene and console.get_tree() != null:
				console.get_tree().call_deferred(&"reload_current_scene")
			return {"ok": true, "text": "Restarting scene."}
	)

	commands.register(
		"next",
		"next",
		"Advance to the next combat room or boss arena.",
		func(_ctx: Dictionary) -> Dictionary:
			var mgr: RoomRunManager = console.find_room_manager()
			if mgr == null:
				return {"ok": false, "text": "No RoomRunManager in this scene."}
			console.close_console()
			mgr.advance_room_or_boss()
			return {"ok": true, "text": "Advancing to next room."}
	)

	commands.register(
		"reroll",
		"reroll",
		"Reroll the current room layout without advancing room index.",
		func(_ctx: Dictionary) -> Dictionary:
			var mgr: RoomRunManager = console.find_room_manager()
			if mgr == null:
				return {"ok": false, "text": "No RoomRunManager in this scene."}
			mgr.reroll_current_room()
			return {"ok": true, "text": "Rerolled room %d." % mgr.current_room_index}
	)

	commands.register(
		"room",
		"room <1-5 | scene_name> [safe]",
		"Jump to room N on the current floor, or load a specific room .tscn (add 'safe' to skip enemies).",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty():
				return {"ok": false, "text": "Usage: room <1-5 | scene_name> [safe]"}
			var mgr: RoomRunManager = console.find_room_manager()
			if mgr == null:
				return {"ok": false, "text": "No RoomRunManager in this scene (go to f1-f4 first)."}
			var first := String(args[0])
			if first.is_valid_int():
				var target_rm := clampi(int(first), 1, mgr.get_rooms_before_boss())
				mgr.current_room_index = target_rm - 1
				mgr.load_next_random_room()
				return {"ok": true, "text": "Loaded room %d." % mgr.current_room_index}
			var scene_path := _resolve_room_scene_path(first)
			if scene_path.is_empty():
				return {"ok": false, "text": "Room scene not found: '%s'." % first}
			var packed := load(scene_path) as PackedScene
			if packed == null:
				return {"ok": false, "text": "Failed to load room scene: %s" % scene_path}
			var safe_mode := args.size() >= 2 and String(args[1]).to_lower() in ["safe", "ground", "preview", "noenemies"]
			console.close_console()
			mgr.load_preview_room(packed, not safe_mode)
			return {"ok": true, "text": "Loaded %s%s." % [scene_path.get_file(), " (safe preview)" if safe_mode else ""]},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				var out: Array = ["1", "2", "3", "4", "5"]
				out.append_array(_list_room_scene_names())
				return out
			if idx == 1:
				return ["safe"]
			return []
	)

	commands.register(
		"door",
		"door <hideout|garden|annex>",
		"Enter a Rat Hideout, the Overgrown Greenhouse or the floor's big room immediately.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty():
				return {"ok": false, "text": "Usage: door <hideout|garden|annex>"}
			var mgr: RoomRunManager = console.find_room_manager()
			if mgr == null:
				return {"ok": false, "text": "No RoomRunManager in this scene."}
			var kind := String(args[0]).to_lower()
			if kind == "hideout":
				console.close_console()
				mgr.load_hideout_room()
				return {"ok": true, "text": "Entered Rat Hideout."}
			if kind == "garden":
				console.close_console()
				mgr.load_overgrown_garden_room()
				return {"ok": true, "text": "Entered Overgrown Greenhouse."}
			if kind == "annex":
				if mgr.room_pool == null or mgr.room_pool.chamber_scene_path.is_empty():
					return {"ok": false, "text": "This floor has no big room."}
				console.close_console()
				mgr.load_chamber_room()
				return {"ok": true, "text": "Entered the big room of this floor."}
			return {"ok": false, "text": "Usage: door <hideout|garden|annex>"},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["hideout", "garden", "annex"] if idx == 0 else []
	)

	commands.register(
		"danger",
		"danger <%s|off>" % "|".join(RoomDanger.INFO.keys()),
		"Start the current room again with a danger rule.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			var mgr: RoomRunManager = console.find_room_manager()
			if mgr == null or mgr.current_room_scene == null:
				return {"ok": false, "text": "No RoomRunManager in this scene."}
			var id := StringName(String(args[0]).to_lower()) if not args.is_empty() else &""
			if id != &"off" and not RoomDanger.INFO.has(id):
				return {"ok": false, "text": "Usage: danger <%s|off>" % "|".join(RoomDanger.INFO.keys())}
			console.close_console()
			mgr.room_danger = id if id != &"off" else &""
			mgr.load_room(mgr.current_room_scene, false)
			return {"ok": true, "text": "Room danger: %s." % id},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return RoomDanger.INFO.keys().map(func(k: StringName) -> String: return String(k)) + ["off"] if idx == 0 else []
	)

	commands.register(
		"rust",
		"rust <amount|clean|off|%s>" % "|".join(RunRust.INFO.keys()),
		"Add rust, clean it like a boss does, remove all of it, or switch one Fault on or off.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			var what := String(args[0]).to_lower() if not args.is_empty() else ""
			if what == "off":
				RunRust.clear()
			elif what == "clean":
				RunRust.clean()
			elif RunRust.INFO.has(StringName(what)):
				if RunRust.has(StringName(what)):
					RunRust.faults.erase(StringName(what))
				else:
					RunRust.faults.append(StringName(what))
				RunPowers.revision += 1
			elif what.is_valid_int() and what.to_int() > 0:
				RunRust.add(what.to_int())
			else:
				return {"ok": false, "text": "Usage: rust <amount|clean|off|%s>" % "|".join(RunRust.INFO.keys())}
			return {"ok": true, "text": "Rust %d, faults: %s." % [RunRust.level, ", ".join(RunRust.faults) if not RunRust.faults.is_empty() else "none"]},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return RunRust.INFO.keys().map(func(k: StringName) -> String: return String(k)) + ["35", "clean", "off"] if idx == 0 else []
	)

	commands.register(
		"cage",
		"cage",
		"Clear the room and raise a sealed cage in it.",
		func(_ctx: Dictionary) -> Dictionary:
			var mgr: RoomRunManager = console.find_room_manager()
			if mgr == null:
				return {"ok": false, "text": "No RoomRunManager in this scene."}
			if not mgr.is_room_cleared():
				mgr.force_win_current_room()
			if mgr.place_cage() == null:
				return {"ok": false, "text": "No free spot for a cage here, or there is one already."}
			console.close_console()
			return {"ok": true, "text": "A sealed cage rises."}
	)

	commands.register(
		"collector",
		"collector [meeting 1-4]",
		"Bring the Collector into this room, at its next meeting or at the one you name.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			var mgr: RoomRunManager = console.find_room_manager()
			if mgr == null:
				return {"ok": false, "text": "No RoomRunManager in this scene."}
			if mgr.is_room_cleared() or mgr.chamber != null:
				return {"ok": false, "text": "Use it in a room whose fight is not over yet."}
			var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
			if not err.is_empty():
				return {"ok": false, "text": err}
			console.sandbox.push_undo()
			if not args.is_empty() or CollectorHunt.is_finished():
				var meeting := clampi(String(args[0]).to_int() if not args.is_empty() else 1, 1, CollectorHunt.LAST + 1)
				StoryState.set_count(CollectorHunt.STAGE, meeting - 1)
				StoryState.set_count(CollectorHunt.HURT, 0)
			mgr.skip_to_hunt()
			console.close_console()
			return {"ok": true, "text": "Meeting %d with the Collector." % (CollectorHunt.stage() + 1)},
		func(idx: int, _p: String, _prev: Array[String]) -> Array: return ["1", "2", "3", "4"] if idx == 0 else []
	)

	commands.register(
		"die",
		"die [@1|@2|@all]",
		"Defeat targeted player(s) immediately.",
		func(ctx: Dictionary) -> Dictionary:
			var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
			if targets.is_empty():
				return {"ok": false, "text": "No player in this scene."}
			for p in targets:
				p.hurtbox.ignores_hits = false
				p.hurtbox.invulnerable = false
				p.health.apply_damage(HitData.create(p.health.max_health * 10.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, null))
			return {"ok": true, "text": "Defeated %d player(s)." % targets.size()}
	)

	commands.register(
		"hurt",
		"hurt <amount|%> [@1|@2|@all]",
		"Reduce player health by an amount or percentage (leaves at least 1 HP).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_hurt(ctx, console)
	)

	commands.register(
		"spawn",
		"spawn <enemy> [count]",
		"Spawn 1-10 enemies around the player.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_spawn(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return _enemy_names() if idx == 0 else []
	)

	commands.register(
		"calm",
		"calm [on|off]",
		"Toggle whether enemies stop attacking.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			var next_state: bool = not console.tryout.hold_attacks
			if not args.is_empty():
				var tok := String(args[0]).to_lower()
				if tok == "on":
					next_state = true
				elif tok == "off":
					next_state = false
				else:
					return {"ok": false, "text": "Usage: calm [on|off]"}
			console.tryout.hold_attacks = next_state
			return {"ok": true, "text": "Calm enemies: %s." % ("on" if next_state else "off")},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["on", "off"] if idx == 0 else []
	)

	commands.register(
		"speed",
		"speed <number>",
		"Set game time scale via TimeScaleCoordinator (1 resets).",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty() or not String(args[0]).is_valid_float():
				return {"ok": false, "text": "Usage: speed <number> (e.g. 0.25, 1, 2)"}
			var sc := clampf(float(args[0]), 0.05, 4.0)
			if is_equal_approx(sc, 1.0):
				TimeScaleCoordinator.release(&"dev_console_speed")
				return {"ok": true, "text": "Game speed reset to 1.0."}
			TimeScaleCoordinator.request(&"dev_console_speed", sc, 50)
			return {"ok": true, "text": "Game speed set to %.2fx." % sc}
	)

	commands.register(
		"form",
		"form <sprout|tank|artist|stalker|rose>",
		"Switch the active hero's form. `artist` is the Tank with the 3D artist's test model.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_form(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["sprout", "tank", "artist", "stalker", "rose"] if idx == 0 else []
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
		return {"ok": false, "text": "Usage: form <sprout|tank|artist|stalker|rose>"}
	var alias := String(args[0]).to_lower()
	if not DevPoints.FORM_ALIASES.has(alias):
		return {"ok": false, "text": "Unknown form '%s'. Use sprout, tank, artist, stalker, or rose." % args[0]}
	var form_id: StringName = DevPoints.FORM_ALIASES[alias]
	var other_model := false
	if form_id == PlayerForms.TANK:
		other_model = PlayerTank.use_artist_model != (alias == "artist")
		PlayerTank.use_artist_model = alias == "artist"
	var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
	if targets.is_empty():
		PlayerForms.select(0, form_id)
		return {"ok": true, "text": "Selected form: %s." % alias}
	for p in targets:
		PlayerForms.select(p.player_index, form_id)
		var swapped := PlayerForms.swap(p, form_id, other_model)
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
	var scene := tree.current_scene
	var arena_boss: Node = scene.get(&"boss") if (scene != null and &"boss" in scene) else null
	for node in tree.get_nodes_in_group(&"enemies"):
		var enemy := node as EnemyBase
		if enemy == null or enemy.health == null or enemy.health.is_dead:
			continue
		if boss_only and not (enemy.is_in_group(&"bosses") or enemy.is_in_group(&"boss") or enemy == arena_boss):
			continue
		if enemy.hurtbox != null:
			enemy.hurtbox.ignores_hits = false
			enemy.hurtbox.invulnerable = false
		enemy.health.apply_damage(HitData.create(enemy.health.max_health * 10.0, HitData.HitStrength.HEAVY, 0.0, Vector3.ZERO, null))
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


static func _cmd_hurt(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: hurt <amount|%>"}
	var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
	if targets.is_empty():
		return {"ok": false, "text": "No player in this scene."}
	var raw := String(args[0])
	var is_pct := raw.ends_with("%")
	var num_str := raw.trim_suffix("%")
	if not num_str.is_valid_float():
		return {"ok": false, "text": "Invalid hurt amount '%s'." % raw}
	var val := float(num_str)
	for p in targets:
		var dmg := p.health.max_health * (val / 100.0) if is_pct else val
		p.health.current_health = maxf(1.0, p.health.current_health - maxf(dmg, 0.0))
		p.health.health_changed.emit(p.health.current_health, p.health.max_health)
	return {"ok": true, "text": "Hurt %d player(s) by %s." % [targets.size(), raw]}


static func _cmd_spawn(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: spawn <enemy> [count]"}
	var enemy_id := String(args[0]).to_lower()
	var path := "res://scenes/enemies/%s/%s.tscn" % [enemy_id, enemy_id]
	if not ResourceLoader.exists(path):
		return {"ok": false, "text": "Unknown enemy '%s'." % enemy_id}
	var count := 1
	if args.size() >= 2:
		if not String(args[1]).is_valid_int():
			return {"ok": false, "text": "Spawn count must be 1 to 10."}
		count = clampi(int(args[1]), 1, 10)
	var packed := load(path) as PackedScene
	if packed == null:
		return {"ok": false, "text": "Failed to load enemy '%s'." % path}
	var scene := console.get_tree().current_scene
	if scene == null:
		return {"ok": false, "text": "No active scene to spawn into."}
	var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
	var origin := targets[0].global_position if not targets.is_empty() else Vector3.ZERO
	for i in count:
		var inst := packed.instantiate() as Node3D
		if inst == null:
			continue
		scene.add_child(inst)
		var angle := TAU * float(i) / float(maxi(count, 1))
		inst.global_position = origin + Vector3(cos(angle) * 3.5, 0.0, sin(angle) * 3.5)
	return {"ok": true, "text": "Spawned %dx %s." % [count, enemy_id]}


static func _enemy_names() -> Array:
	var out: Array = []
	for entry: String in ResourceLoader.list_directory("res://scenes/enemies"):
		if entry.ends_with("/"):
			var folder := entry.trim_suffix("/")
			if ResourceLoader.exists("res://scenes/enemies/%s/%s.tscn" % [folder, folder]):
				out.append(folder)
	out.sort()
	return out


static func _list_room_scene_names() -> Array:
	var out: Array = []
	for f in ["floor1", "floor2", "floor3", "floor4"]:
		var dir := DirAccess.open("res://scenes/rooms/%s" % f)
		if dir == null:
			continue
		for file_name: String in dir.get_files():
			if file_name.ends_with(".tscn"):
				out.append(file_name.trim_suffix(".tscn"))
	out.sort()
	return out


static func _resolve_room_scene_path(query: String) -> String:
	var q := query.strip_edges()
	if q.begins_with("res://"):
		var p := q if q.ends_with(".tscn") else q + ".tscn"
		return p if ResourceLoader.exists(p) else ""
	var clean := q.trim_suffix(".tscn")
	for f in ["floor1", "floor2", "floor3", "floor4"]:
		var candidate := "res://scenes/rooms/%s/%s.tscn" % [f, clean]
		if ResourceLoader.exists(candidate):
			return candidate
	var direct := "res://scenes/rooms/%s.tscn" % clean
	if ResourceLoader.exists(direct):
		return direct
	return ""
