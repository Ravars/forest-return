extends RefCounted
## Run item commands for DevConsole: power, try, build, reward, charm, keep.


static func register_all(commands: Variant, console: Node) -> void:
	commands.register(
		"power",
		"power <name|all|none> [level]",
		"Grant, upgrade, or clear run powers.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_power(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				var list: Array = ["all", "none"]
				for pd in PowerCatalog.all() + PowerCatalog.all_grafts():
					list.append({"value": String(pd.id), "hint": pd.title})
				return list
			if idx == 1:
				return ["0", "1", "2", "3", "max"]
			return []
	)

	commands.register(
		"try",
		"try <power>",
		"Close console and demonstrate a power via PowerTryout.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_try(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx != 0:
				return []
			var list: Array = []
			for pd in PowerCatalog.all() + PowerCatalog.all_grafts():
				list.append({"value": String(pd.id), "hint": pd.title})
			return list
	)

	commands.register(
		"build",
		"build [count]",
		"Roll a random build of powers (default 5).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_build(ctx, console)
	)

	commands.register(
		"reward",
		"reward <thorn|sludge|sap|spore|root|heartwood|growth|graft>",
		"Drop a reward pod in the current room.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_reward(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return RunRewards.INFO.keys().map(func(k: StringName) -> String: return String(k)) if idx == 0 else []
	)

	commands.register(
		"charm",
		"charm <name|none> [count]",
		"Add run charms (or 'none' to clear).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_charm(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				var list: Array = ["none"]
				for k: StringName in RunCharms.INFO.keys():
					list.append({"value": String(k), "hint": String(RunCharms.INFO[k]["title"])})
				return list
			if idx == 1:
				return ["1", "2", "3"]
			return []
	)

	commands.register(
		"keep",
		"keep [on|off]",
		"Toggle keeping run powers after death.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			var next_state := not RunPowers.keep_between_runs
			if not args.is_empty():
				var tok := String(args[0]).to_lower()
				if tok == "on":
					next_state = true
				elif tok == "off":
					next_state = false
				else:
					return {"ok": false, "text": "Usage: keep [on|off]"}
			RunPowers.keep_between_runs = next_state
			return {"ok": true, "text": "Keep powers after death: %s." % ("on" if next_state else "off")},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["on", "off"] if idx == 0 else []
	)


static func _cmd_power(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: power <name|all|none> [level]"}
	var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
	var p_indices: Array[int] = []
	if targets.is_empty():
		p_indices.append(0)
	else:
		for p in targets:
			p_indices.append(p.player_index)
	var what := String(args[0]).to_lower()
	if what == "none":
		for idx in p_indices:
			for pd in PowerCatalog.all() + PowerCatalog.all_grafts():
				RunPowers.set_level(idx, pd.id, 0)
		return {"ok": true, "text": "Cleared all powers."}
	var level := 1
	var use_max := false
	if args.size() >= 2:
		var lvl_tok := String(args[1]).to_lower()
		if lvl_tok == "max":
			use_max = true
		elif not lvl_tok.is_valid_int():
			return {"ok": false, "text": "Power level must be 0 to 3 (or 'max'), got '%s'." % args[1]}
		else:
			level = int(lvl_tok)
			if level < 0 or level > 3:
				return {"ok": false, "text": "Power level must be 0 to 3."}
	if what == "all":
		for idx in p_indices:
			for pd in PowerCatalog.all():
				var target_lvl := pd.max_level() if use_max else mini(level, pd.max_level())
				RunPowers.set_level(idx, pd.id, target_lvl)
		return {"ok": true, "text": "Set all powers to %s." % ("max" if use_max else "level %d" % level)}
	var found := PowerCatalog.find(StringName(what))
	if found == null:
		return {"ok": false, "text": "Unknown power '%s'." % what}
	var final_lvl := found.max_level() if use_max else mini(level, found.max_level())
	for idx in p_indices:
		RunPowers.set_level(idx, found.id, final_lvl)
	return {"ok": true, "text": "Set %s to level %d." % [found.title, final_lvl]}


static func _cmd_try(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: try <power>"}
	var pd := PowerCatalog.find(StringName(String(args[0]).to_lower()))
	if pd == null:
		return {"ok": false, "text": "Unknown power '%s'." % args[0]}
	var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
	if targets.is_empty():
		return {"ok": false, "text": "No player in this scene."}
	if pd.is_graft() and targets[0].stats.form_id != pd.form:
		return {"ok": false, "text": "%s is a graft for %s." % [pd.title, PlayerForms.get_title(pd.form)]}
	console.close_console()
	console.tryout.try_power(targets[0], pd.id)
	return {"ok": true, "text": "Trying %s." % pd.title}


static func _cmd_build(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	var count := 5
	if not args.is_empty():
		if not String(args[0]).is_valid_int():
			return {"ok": false, "text": "Usage: build [count]"}
		count = clampi(int(args[0]), 1, 15)
	var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
	var idx := targets[0].player_index if not targets.is_empty() else 0
	var form := targets[0].stats.form_id if (not targets.is_empty() and targets[0].stats != null) else PlayerForms.get_selected(0)
	var granted: Array[String] = []
	for _i in count:
		var offers := RunPowers.roll_offers(idx, form)
		if offers.is_empty():
			break
		var pd: PowerData = offers[0]["power"]
		var lvl: int = int(offers[0]["level"])
		RunPowers.set_level(idx, pd.id, lvl)
		granted.append("%s %d" % [pd.title, lvl])
	return {"ok": true, "text": "Rolled build (%d): %s" % [granted.size(), ", ".join(granted)]}


static func _cmd_reward(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: reward <%s>" % "|".join(RunRewards.INFO.keys().map(func(k: StringName) -> String: return String(k)))}
	var id := StringName(String(args[0]).to_lower())
	if not RunRewards.INFO.has(id):
		return {"ok": false, "text": "Unknown reward '%s'." % args[0]}
	var scene := console.get_tree().current_scene
	var ui := scene.get_node_or_null(^"GameUI") as GameUIController if scene != null else null
	if ui == null or ui.rewards == null:
		return {"ok": false, "text": "No reward spawner in this scene."}
	ui.rewards.add_reward(id)
	return {"ok": true, "text": "Dropped %s reward pod." % String(id)}


static func _cmd_charm(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: charm <name|none> [count]"}
	var targets: Array[PlayerBase] = console.resolve_players(String(ctx["target"]))
	var idx := targets[0].player_index if not targets.is_empty() else 0
	var what := String(args[0]).to_lower()
	if what == "none":
		for cid: StringName in RunCharms.INFO.keys():
			var had := RunPowers.charm_count(idx, cid)
			if had > 0:
				RunPowers.add_charm(idx, cid, -had)
		return {"ok": true, "text": "Cleared charms."}
	var id := StringName(what)
	if not RunCharms.INFO.has(id):
		return {"ok": false, "text": "Unknown charm '%s'." % what}
	var count := 1
	if args.size() >= 2:
		if not String(args[1]).is_valid_int():
			return {"ok": false, "text": "Charm count must be a whole number."}
		count = clampi(int(args[1]), 1, 5)
	for _i in count:
		RunPowers.add_charm(idx, id)
	return {"ok": true, "text": "Added %dx %s (now %d)." % [count, String(RunCharms.INFO[id]["title"]), RunPowers.charm_count(idx, id)]}
