extends RefCounted
## Story, Sandbox, Points, Missions, Facts, Beats, and Base Weapon commands for DevConsole.

const DevPoints := preload("res://scripts/dev/dev_points.gd")
const DevPresets := preload("res://scripts/story/story_dev_presets.gd")


static func register_all(commands: Variant, console: Node) -> void:
	commands.register(
		"point",
		"point [name|next]",
		"Jump to a story point in sandbox (or list points).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_point(ctx, console),
		func(idx: int, _prefix: String, _prev: Array[String]) -> Array:
			if idx != 0:
				return []
			var items: Array = [{"value": "next", "hint": "Next point in the chain"}]
			for p: StringName in DevPoints.ORDER:
				items.append({"value": String(p), "hint": String(DevPoints.POINTS[p].get("about", ""))})
			return items
	)

	commands.register(
		"sandbox",
		"sandbox [on|off]",
		"Toggle sandboxed saves (protects your real game).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_sandbox(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["on", "off"] if idx == 0 else []
	)

	commands.register(
		"save",
		"save <name>",
		"Save a named sandbox snapshot.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty():
				return {"ok": false, "text": "Usage: save <name>"}
			return console.sandbox.save_snapshot(String(args[0]))
	)

	commands.register(
		"load",
		"load <name>",
		"Restore a named sandbox snapshot.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty():
				return {"ok": false, "text": "Usage: load <name>"}
			var res: Dictionary = console.sandbox.load_snapshot(String(args[0]))
			if bool(res.get("ok", false)):
				console.refresh_hub_if_open()
			return res,
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return console.sandbox.list_snapshots() if idx == 0 else []
	)

	commands.register(
		"undo",
		"undo",
		"Undo the last story/base command.",
		func(_ctx: Dictionary) -> Dictionary:
			var res: Dictionary = console.sandbox.undo()
			if bool(res.get("ok", false)):
				console.refresh_hub_if_open()
			return res
	)

	commands.register(
		"where",
		"where",
		"Show current point, form, scene, room, and purse.",
		func(_ctx: Dictionary) -> Dictionary: return _cmd_where(console)
	)

	commands.register(
		"missions",
		"missions",
		"Show every Rat mission's status and what it waits for.",
		func(_ctx: Dictionary) -> Dictionary: return _cmd_missions()
	)

	commands.register(
		"facts",
		"facts [filter]",
		"List recorded StoryState facts.",
		func(ctx: Dictionary) -> Dictionary:
			var filter := String(ctx["args"][0]).to_lower() if not ctx["args"].is_empty() else ""
			var all := StoryState.get_facts()
			var keys := all.keys()
			keys.sort()
			var lines: Array[String] = []
			for k: String in keys:
				if filter.is_empty() or k.to_lower().contains(filter):
					lines.append("  %s = %d" % [k, int(all[k])])
			return {"ok": true, "text": "No matching facts." if lines.is_empty() else "\n".join(lines)}
	)

	commands.register(
		"fact",
		"fact <name[/about]> [number]",
		"Read or set a StoryState fact.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_fact(ctx, console)
	)

	commands.register(
		"beats",
		"beats [ready|told|waiting]",
		"List story beats by status.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_beats(ctx),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["ready", "told", "waiting"] if idx == 0 else []
	)

	commands.register(
		"why",
		"why <beat>",
		"Explain what a story beat is still waiting for.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_why(ctx),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return _beat_names() if idx == 0 else []
	)

	commands.register(
		"beat",
		"beat <play|stage|forget> <beat>",
		"Play, stage requirements for, or forget a story beat.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_beat(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				return ["play", "stage", "forget"]
			if idx == 1:
				return _beat_names()
			return []
	)

	commands.register(
		"arrive",
		"arrive",
		"Trigger Hub arrival story check immediately.",
		func(_ctx: Dictionary) -> Dictionary: return _cmd_arrive(console)
	)

	commands.register(
		"film",
		"film <tank|stalker|rose>",
		"Watch a form's seed film without unlocking anything.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_film(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["tank", "stalker", "rose"] if idx == 0 else []
	)

	commands.register(
		"area",
		"area <name|next|all>",
		"Clear a Hub trash area (spill, lantern_row, old_dock, west_gallery, cold_store, long_yard).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_area(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["next", "all", "spill", "lantern_row", "old_dock", "west_gallery", "cold_store", "long_yard"] if idx == 0 else []
	)

	commands.register(
		"plant",
		"plant",
		"Plant all reachable empty beds in the Hub.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_plant(ctx, console)
	)

	commands.register(
		"grow",
		"grow [runs]",
		"Age all planted Hub trees by N runs (default 1).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_grow(ctx, console)
	)

	commands.register(
		"bury",
		"bury",
		"Bury the Hub garden back to its starting state.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_bury(ctx, console)
	)

	commands.register(
		"weapon",
		"weapon <tank|stalker|rose> <0-3>",
		"Set a form's permanent Anvil weapon level.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_weapon(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				return ["tank", "stalker", "rose"]
			if idx == 1:
				return ["0", "1", "2", "3"]
			return []
	)

	commands.register(
		"ring",
		"ring <bark|step|core|bud|scar|all> <1|2|off>",
		"Grow a ring of the Mother Tree on its first or second side, or take it away.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_ring(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				return TreeRings.ORDER.map(func(id: StringName) -> String: return String(id)) + ["all"]
			return ["1", "2", "off"] if idx == 1 else []
	)

	commands.register(
		"root",
		"root <swinging_stump|gate|split_cane|crook|bramble_whip|hornet_thorn|born|all> [open|lock]",
		"Open a weapon root and put it in your hands. 'born' goes back to the first weapon, 'lock' takes the feat away.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_root(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				return ["born", "all"] + WeaponRoots.INFO.keys().map(func(id: StringName) -> String: return String(id))
			return ["open", "lock"] if idx == 1 else []
	)

	commands.register(
		"rare",
		"rare <needle_pine|honey_fig|tar_cypress|all> <seed|plant|grown|off>",
		"Find, plant or take away a rare tree. Planted ones add two powers to the pool.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_rare(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				return Grove.RARE.map(func(id: StringName) -> String: return String(id)) + ["all"]
			return ["seed", "plant", "grown", "off"] if idx == 1 else []
	)

	commands.register(
		"pressure",
		"pressure <unlock|lock|fast|hard|lean|crowd|shift|boiler|all> [level]",
		"Unlock the Pressure Gauge, or open a valve. 'all' without a level opens everything.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_pressure(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				return ["unlock", "lock", "all"] + RunPressure.ORDER.map(func(id: StringName) -> String: return String(id))
			return ["0", "1", "2"] if idx == 1 else []
	)

	commands.register(
		"reset",
		"reset story",
		"Reset story and hub garden to a fresh game.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty() or String(args[0]).to_lower() != "story":
				return {"ok": false, "text": "Usage: reset story"}
			var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
			if not err.is_empty():
				return {"ok": false, "text": err}
			console.sandbox.push_undo()
			StoryState.reset()
			console.refresh_hub_if_open()
			return {"ok": true, "text": "Story and hub garden reset."}
	)


static func _cmd_point(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		var cur: StringName = console.sandbox.active_point
		var lines: Array[String] = []
		for p: StringName in DevPoints.ORDER:
			var mark := "*" if p == cur else " "
			lines.append("%s %-18s  %s" % [mark, String(p), String(DevPoints.POINTS[p].get("about", ""))])
		return {"ok": true, "text": "\n".join(lines)}

	var target := String(args[0]).to_lower()
	var point_id := DevPoints.next_point(console.sandbox.active_point) if target == "next" else StringName(target)
	if not DevPoints.has(point_id):
		return {"ok": false, "text": "Unknown story point '%s'. Type 'point' to list all points." % target}

	var res := DevPoints.apply_state(point_id, console.sandbox)
	if not bool(res.get("ok", false)):
		return res
	var place := String(res["scene"])
	var form_name := String(res["form"])
	var summary := "Sandbox on (%s). Form: %s, Home scrap: %d. Loading %s." % [
		String(point_id), form_name, HubGarden.scrap, place
	]
	console.close_console()
	console.goto_place(place, false)
	return {"ok": true, "text": summary}


static func _cmd_sandbox(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		var tag := "ON (%s)" % String(console.sandbox.active_point) if console.sandbox.is_active else "OFF (real save)"
		return {"ok": true, "text": "Sandbox is %s." % tag}
	var mode := String(args[0]).to_lower()
	if mode == "on":
		console.sandbox.enable(true)
		return {"ok": true, "text": "Sandbox ON (copied your real save into user://dev/)."}
	if mode == "off":
		console.sandbox.disable()
		console.refresh_hub_if_open()
		return {"ok": true, "text": "Sandbox OFF (restored your real save)."}
	return {"ok": false, "text": "Usage: sandbox [on|off]"}


static func _cmd_where(console: Node) -> Dictionary:
	var scene := console.get_tree().current_scene
	var scene_name: String = scene.scene_file_path.get_file() if scene != null and not scene.scene_file_path.is_empty() else (String(scene.name) if scene != null else "none")
	var mgr: RoomRunManager = console.find_room_manager()
	var room_info := " · %s rm %d" % [mgr.get_floor_code(), mgr.current_room_index] if mgr != null else ""
	var form := PlayerForms.get_selected(0)
	var sb := ("SANDBOX:%s" % String(console.sandbox.active_point)) if console.sandbox.is_active else "REAL SAVE"
	return {
		"ok": true,
		"text": "[%s] Scene: %s%s · Form: %s · Home: %d scrap / %d seeds · Run: %d scrap / %d seeds" % [
			sb, scene_name, room_info, String(form), HubGarden.scrap, HubGarden.seeds, RunPowers.scrap, RunPowers.seeds
		]
	}


static func _cmd_missions() -> Dictionary:
	var rows := [
		{"name": "Pup", "active": StoryState.RAT_PUP_QUEST_ACTIVE, "rescued": StoryState.RAT_PUP_RESCUED, "beat": &"hub_pup_missing"},
		{"name": "Blacksmith", "active": StoryState.RAT_BLACKSMITH_QUEST_ACTIVE, "rescued": StoryState.RAT_BLACKSMITH_RESCUED, "beat": &"hub_blacksmith_missing"},
		{"name": "Gardener", "active": StoryState.RAT_GARDENER_QUEST_ACTIVE, "rescued": StoryState.RAT_GARDENER_RESCUED, "beat": &"hub_gardener_missing"},
	]
	var lines: Array[String] = []
	for r: Dictionary in rows:
		var status := "dormant"
		var detail := ""
		if StoryState.count(r["rescued"]) > 0:
			status = "HOME"
		elif StoryState.count(r["active"]) > 0:
			status = "ACTIVE"
		else:
			var beat := StoryCatalog.find(r["beat"])
			if beat != null:
				var missing := beat.what_is_missing()
				if missing.is_empty():
					status = "READY"
				else:
					detail = "  (waiting: %s)" % ", ".join(missing)
		lines.append("  %-12s %-7s%s" % [r["name"], status, detail])
	return {"ok": true, "text": "\n".join(lines)}


static func _cmd_fact(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: fact <name[/about]> [number]"}
	var raw := String(args[0])
	var fact_name := StringName(raw)
	var about := &""
	if raw.contains("/"):
		var parts := raw.split("/", false, 1)
		fact_name = StringName(parts[0])
		about = StringName(parts[1])
	if args.size() == 1:
		return {"ok": true, "text": "%s = %d" % [raw, StoryState.count(fact_name, about)]}
	if not String(args[1]).is_valid_int():
		return {"ok": false, "text": "Fact amount must be a whole number, got '%s'." % args[1]}
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	console.sandbox.push_undo()
	var amount := int(args[1])
	StoryState.set_count(fact_name, amount, about)
	console.refresh_hub_if_open()
	return {"ok": true, "text": "Set %s = %d." % [raw, StoryState.count(fact_name, about)]}


static func _cmd_beats(ctx: Dictionary) -> Dictionary:
	var filter := String(ctx["args"][0]).to_lower() if not ctx["args"].is_empty() else ""
	if not filter.is_empty() and not filter in ["ready", "told", "waiting"]:
		return {"ok": false, "text": "Usage: beats [ready|told|waiting]"}
	var lines: Array[String] = []
	for beat in StoryCatalog.all():
		var told := StoryState.was_told(beat.id)
		var missing := beat.what_is_missing()
		var state := "told" if told else ("ready" if missing.is_empty() else "waiting")
		if filter.is_empty() or filter == state:
			lines.append("  %-26s [%s]" % [String(beat.id), state])
	return {"ok": true, "text": "No beats match '%s'." % filter if lines.is_empty() else "\n".join(lines)}


static func _cmd_why(ctx: Dictionary) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: why <beat>"}
	var beat := StoryCatalog.find(StringName(args[0]))
	if beat == null:
		return {"ok": false, "text": "No story beat named '%s'." % args[0]}
	var missing := beat.what_is_missing()
	if missing.is_empty():
		return {"ok": true, "text": "%s is READY." % beat.id}
	return {"ok": true, "text": "Waiting for: %s" % ", ".join(missing)}


static func _cmd_beat(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.size() < 2:
		return {"ok": false, "text": "Usage: beat <play|stage|forget> <beat>"}
	var action := String(args[0]).to_lower()
	var beat := StoryCatalog.find(StringName(args[1]))
	if beat == null:
		return {"ok": false, "text": "No story beat named '%s'." % args[1]}
	match action:
		"play":
			var dir: StoryDirector = console.find_story_director()
			if dir == null:
				return {"ok": false, "text": "No StoryDirector in this scene."}
			console.close_console()
			_preview_beat(dir, beat)
			return {"ok": true, "text": "Playing '%s'." % beat.id}
		"stage":
			var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
			if not err.is_empty():
				return {"ok": false, "text": err}
			console.sandbox.push_undo()
			DevPresets.stage_beat(beat)
			console.refresh_hub_if_open()
			return {"ok": true, "text": "Staged '%s' (now READY)." % beat.id}
		"forget":
			var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
			if not err.is_empty():
				return {"ok": false, "text": err}
			console.sandbox.push_undo()
			StoryState.forget(beat.id)
			console.refresh_hub_if_open()
			return {"ok": true, "text": "Forgot '%s'." % beat.id}
	return {"ok": false, "text": "Usage: beat <play|stage|forget> <beat>"}


static func _cmd_arrive(console: Node) -> Dictionary:
	var dir: StoryDirector = console.find_story_director()
	if dir == null:
		return {"ok": false, "text": "No StoryDirector in this scene."}
	console.close_console()
	dir.on_hub_entered()
	return {"ok": true, "text": "Triggered Hub arrival."}


static func _cmd_film(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: film <tank|stalker|rose>"}
	var alias := String(args[0]).to_lower()
	if not DevPoints.FORM_ALIASES.has(alias) or DevPoints.FORM_ALIASES[alias] == PlayerForms.SPROUT:
		return {"ok": false, "text": "Unknown form '%s'. Use tank, stalker, or rose." % args[0]}
	var scene := console.get_tree().current_scene
	var ui := scene.get_node_or_null(^"GameUI") as GameUIController if scene != null else null
	if ui == null or not ui.has_method(&"play_seed_film"):
		return {"ok": false, "text": "Seed film player not available in this scene."}
	var form_id: StringName = DevPoints.FORM_ALIASES[alias]
	console.close_console()
	ui.play_seed_film(form_id)
	return {"ok": true, "text": "Playing seed film for %s." % alias}


static func _preview_beat(dir: StoryDirector, beat: StoryBeat) -> void:
	var told := StoryState.was_told(beat.id)
	await dir.play(beat, false)
	if not told:
		StoryState.forget(beat.id)


static func _cmd_area(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: area <name|next|all>"}
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	var scene := console.get_tree().current_scene
	var life := scene.get_node_or_null(^"HubLife") as HubLife if scene != null else null
	var target := String(args[0]).to_lower()
	console.sandbox.push_undo()
	if target == "next":
		if life == null:
			return {"ok": false, "text": "Must be in the Hub to use 'area next'."}
		life.clear_next()
		return {"ok": true, "text": "Cleared next Hub area."}
	if target == "all":
		for id: StringName in [&"spill", &"lantern_row", &"old_dock", &"west_gallery", &"cold_store", &"long_yard"]:
			if not HubGarden.is_cleared(id):
				HubGarden.scrap += 500
				HubGarden.clear_area(id, 500)
		if life != null:
			life.show_garden(true)
		return {"ok": true, "text": "Cleared all Hub areas."}
	var area_id := StringName(target)
	if HubGarden.is_cleared(area_id):
		return {"ok": true, "text": "Area '%s' is already cleared." % target}
	HubGarden.scrap += 500
	HubGarden.clear_area(area_id, 500)
	if life != null:
		life.show_garden(true)
	return {"ok": true, "text": "Cleared Hub area '%s'." % target}


static func _cmd_plant(ctx: Dictionary, console: Node) -> Dictionary:
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	var scene := console.get_tree().current_scene
	var life := scene.get_node_or_null(^"HubLife") as HubLife if scene != null else null
	if life == null:
		return {"ok": false, "text": "Must be in the Hub to plant beds."}
	console.sandbox.push_undo()
	life.plant_all()
	return {"ok": true, "text": "Planted all reachable Hub beds."}


static func _cmd_grow(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	var runs := 1
	if not args.is_empty():
		if not String(args[0]).is_valid_int():
			return {"ok": false, "text": "Usage: grow [runs]"}
		runs = clampi(int(args[0]), 1, 20)
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	console.sandbox.push_undo()
	HubGarden.grow_all(runs)
	var scene := console.get_tree().current_scene
	var life := scene.get_node_or_null(^"HubLife") as HubLife if scene != null else null
	if life != null:
		life.show_garden(true)
	return {"ok": true, "text": "Aged all planted trees by %d run(s)." % runs}


static func _cmd_bury(ctx: Dictionary, console: Node) -> Dictionary:
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	console.sandbox.push_undo()
	HubGarden.reset()
	var scene := console.get_tree().current_scene
	var life := scene.get_node_or_null(^"HubLife") as HubLife if scene != null else null
	if life != null:
		life.show_garden(false)
	return {"ok": true, "text": "Hub garden buried again."}


static func _cmd_weapon(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.size() < 2:
		return {"ok": false, "text": "Usage: weapon <tank|stalker|rose> <0-3>"}
	var form_alias := String(args[0]).to_lower()
	if not DevPoints.FORM_ALIASES.has(form_alias) or DevPoints.FORM_ALIASES[form_alias] == PlayerForms.SPROUT:
		return {"ok": false, "text": "Unknown weapon form '%s'. Use tank, stalker, or rose." % args[0]}
	if not String(args[1]).is_valid_int():
		return {"ok": false, "text": "Weapon level must be 0 to 3, got '%s'." % args[1]}
	var lvl := int(args[1])
	if lvl < 0 or lvl > HubGarden.WEAPON_MAX_LEVEL:
		return {"ok": false, "text": "Weapon level must be 0 to %d." % HubGarden.WEAPON_MAX_LEVEL}
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	console.sandbox.push_undo()
	var form_id: StringName = DevPoints.FORM_ALIASES[form_alias]
	HubGarden.set_weapon_level(form_id, lvl)
	return {"ok": true, "text": "Set %s weapon to level %d (+%d%% damage)." % [form_alias, lvl, int(HubGarden.weapon_damage_bonus(form_id) * 100)]}


static func _cmd_ring(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	var ring := StringName(String(args[0]).to_lower()) if args.size() > 0 else &""
	var side: int = {"1": 0, "2": 1, "off": -1}.get(String(args[1]).to_lower(), -2) if args.size() > 1 else -2
	if side == -2 or (ring != &"all" and not ring in TreeRings.ORDER):
		return {"ok": false, "text": "Usage: ring <bark|step|core|bud|scar|all> <1|2|off>"}
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	console.sandbox.push_undo()
	var names: Array[String] = []
	for id in TreeRings.ORDER:
		if ring == &"all" or ring == id:
			HubGarden.set_ring(id, side)
			names.append("%s off" % id if side < 0 else String(TreeRings.INFO[id]["sides"][side]["title"]).capitalize())
	RunPowers.revision += 1
	for node in console.get_tree().get_nodes_in_group(&"hub_life"):
		(node as HubLife).ring_spot.refresh()
	return {"ok": true, "text": "Rings: %s." % ", ".join(names)}


static func _cmd_root(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	var root := StringName(String(args[0]).to_lower()) if args.size() > 0 else &""
	var what := String(args[1]).to_lower() if args.size() > 1 else ""
	if not (root in [&"born", &"all"] or WeaponRoots.INFO.has(root)) or not what in ["", "open", "lock"]:
		return {"ok": false, "text": "Usage: root <%s|born|all> [open|lock]" % "|".join(WeaponRoots.INFO.keys())}
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	console.sandbox.push_undo()
	for id: StringName in WeaponRoots.INFO:
		if root == id or root == &"all":
			HubGarden.set_feat(id, 0 if what == "lock" else int(WeaponRoots.INFO[id]["goal"]))
	var player := CoopPlayerSpawner.find_player_by_index(console, 0)
	if player == null or not WeaponRoots.has_roots(player.stats.form_id):
		return {"ok": true, "text": "Weapon roots: %s %s." % [root, what if what != "" else "open"]}
	var form := player.stats.form_id
	if what == "" and root != &"all":
		if root != &"born" and WeaponRoots.INFO[root]["form"] != form:
			form = WeaponRoots.INFO[root]["form"]
			PlayerForms.select(0, form)
		WeaponRoots.choose(0, form, &"" if root == &"born" else root)
	if form != player.stats.form_id or player.root != WeaponRoots.worn(0, form):
		PlayerForms.swap(player, form, true)
	return {"ok": true, "text": "In your hands: %s." % UITokens.as_name(WeaponRoots.info(form, WeaponRoots.worn(0, form))["title"])}


static func _cmd_rare(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	var tree := StringName(String(args[0]).to_lower()) if args.size() > 0 else &""
	var ages := {"seed": HubGarden.RARE_SEED, "plant": 0, "grown": HubGarden.GROWN_AGE, "off": HubGarden.RARE_UNKNOWN}
	var what := String(args[1]).to_lower() if args.size() > 1 else ""
	if not ages.has(what) or (tree != &"all" and not tree in Grove.RARE):
		return {"ok": false, "text": "Usage: rare <needle_pine|honey_fig|tar_cypress|all> <seed|plant|grown|off>"}
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	console.sandbox.push_undo()
	for id in Grove.RARE:
		if tree == &"all" or tree == id:
			HubGarden.set_rare(id, ages[what])
	for node in console.get_tree().get_nodes_in_group(&"hub_life"):
		(node as HubLife).show_garden(true)
	return {"ok": true, "text": "Rare trees (%s): %s." % [tree, what]}


static func _cmd_pressure(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	var what := StringName(String(args[0]).to_lower()) if args.size() > 0 else &""
	var level := String(args[1]).to_int() if args.size() > 1 else 2
	if not (what in [&"unlock", &"lock", &"all"] or what in RunPressure.ORDER):
		return {"ok": false, "text": "Usage: pressure <unlock|lock|fast|hard|lean|crowd|shift|boiler|all> [level]"}
	var err: String = console.sandbox.guard_mutation(bool(ctx["force"]))
	if not err.is_empty():
		return {"ok": false, "text": err}
	console.sandbox.push_undo()
	StoryState.set_count(StoryState.BOSS_BEATEN, 0 if what == &"lock" else maxi(StoryState.count(StoryState.BOSS_BEATEN, RunPressure.LAST_BOSS), 1), RunPressure.LAST_BOSS)
	for valve in RunPressure.ORDER:
		if what == &"all" or what == valve:
			HubGarden.set_valve(valve, clampi(level, 0, RunPressure.most(valve)))
	RunPowers.revision += 1
	for node in console.get_tree().get_nodes_in_group(&"hub_life"):
		(node as HubLife).refresh_gauge()
	return {"ok": true, "text": "The gauge is locked." if what == &"lock" else "Pressure is %d." % RunPressure.total()}


static func _beat_names() -> Array:
	var out: Array = []
	for b in StoryCatalog.all():
		out.append(String(b.id))
	return out
