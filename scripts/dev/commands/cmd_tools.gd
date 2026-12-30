extends RefCounted
## Audio, Performance Overlay, Keybinding, and Script Runner commands for DevConsole.


static func register_all(commands: Variant, console: Node) -> void:
	commands.register(
		"audio",
		"audio [play <clip>|stop|missing [group]|report|reset]",
		"Inspect, preview, or reset AudioMonitor coverage.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_audio(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			if idx == 0:
				return ["play", "stop", "missing", "report", "reset"]
			if idx == 1 and not _prev.is_empty():
				var sub := _prev[0].to_lower()
				var mon: Node = console.get_tree().root.get_node_or_null("AudioMonitor")
				if mon == null:
					return []
				if sub == "play" and &"catalog" in mon:
					var clips: Array = []
					for rel in (mon.get(&"catalog") as Array):
						clips.append(String(rel))
					return clips
				if (sub == "missing" or sub == "report") and &"groups" in mon:
					var grps: Array = ["All"]
					for g in (mon.get(&"groups") as Array):
						grps.append(String(g))
					return grps
			return []
	)

	commands.register(
		"perf",
		"perf <off|full|mini>",
		"Set PerformanceMonitorOverlay mode (F9 still cycles).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_perf(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["off", "full", "mini"] if idx == 0 else []
	)

	commands.register(
		"hitboxes",
		"hitboxes [on|off]",
		"Show or hide live 3D Hitbox3D (orange/red) and Hurtbox3D (green/cyan) overlays.",
		func(ctx: Dictionary) -> Dictionary:
			var viz: Node = console.hitbox_visualizer
			if viz == null:
				return {"ok": false, "text": "Hitbox visualizer not available."}
			var args: Array = ctx["args"]
			var next_state := not bool(viz.get(&"enabled"))
			if not args.is_empty():
				var tok := String(args[0]).to_lower()
				if tok == "on":
					next_state = true
				elif tok == "off":
					next_state = false
				else:
					return {"ok": false, "text": "Usage: hitboxes [on|off]"}
			viz.call(&"set_enabled", next_state)
			return {"ok": true, "text": "Hitbox/Hurtbox overlay: %s (Player hit=orange, Enemy hit=red, Hurt=green, Invuln=cyan)." % ("on" if next_state else "off")},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["on", "off"] if idx == 0 else []
	)

	commands.register(
		"cam",
		"cam [classic | iso | yaw <deg> | height <y> | dist <z> | reset]",
		"Inspect or tune the gameplay isometric camera live (presets: classic / iso, or yaw/height/dist).",
		func(ctx: Dictionary) -> Dictionary: return _cmd_cam(ctx, console),
		func(idx: int, _p: String, prev: Array[String]) -> Array: return _complete_cam(idx, prev)
	)

	commands.register(
		"freecam",
		"freecam [on|off|reset]",
		"Toggle free-look 3D camera (works while paused: drag to look, WASD/QE to fly, Shift fast, Wheel speed, R reset).",
		func(ctx: Dictionary) -> Dictionary:
			if console.free_camera == null:
				return {"ok": false, "text": "Free camera not available."}
			var args: Array = ctx["args"]
			if not args.is_empty() and String(args[0]).to_lower() == "reset":
				console.free_camera.call(&"reset_view")
				return {"ok": true, "text": "Free camera reset to gameplay view."}
			var next_state := not bool(console.free_camera.get(&"enabled"))
			if not args.is_empty():
				var tok := String(args[0]).to_lower()
				if tok == "on":
					next_state = true
				elif tok == "off":
					next_state = false
				else:
					return {"ok": false, "text": "Usage: freecam [on|off|reset]"}
			console.set_free_camera(next_state)
			return {"ok": true, "text": "Free camera: %s (Drag to look · WASD/QE to fly · Wheel speed · R reset)." % ("on" if next_state else "off")},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["on", "off", "reset"] if idx == 0 else []
	)

	commands.register(
		"pause",
		"pause [on|off]",
		"Freeze or unfreeze the game without opening the Pause Menu (stays paused when closing the console).",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			var next_state := not bool(console.dev_paused)
			if not args.is_empty():
				var tok := String(args[0]).to_lower()
				if tok == "on":
					next_state = true
				elif tok == "off":
					next_state = false
				else:
					return {"ok": false, "text": "Usage: pause [on|off]"}
			console.set_dev_paused(next_state)
			return {"ok": true, "text": "Game freeze (no menu): %s." % ("on" if next_state else "off")},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["on", "off"] if idx == 0 else []
	)

	commands.register(
		"step",
		"step [frames]",
		"Advance the frozen game by N physics frames (default 1) while staying paused.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			var frames := 1
			if not args.is_empty():
				if not String(args[0]).is_valid_int():
					return {"ok": false, "text": "Usage: step [frames]"}
				frames = clampi(int(args[0]), 1, 60)
			console.step_frames(frames)
			return {"ok": true, "text": "Stepping %d physics frame(s)..." % frames}
	)

	commands.register(
		"render",
		"render [normal|lighting|unshaded|wireframe|overdraw|normals]",
		"Switch live 3D viewport debug rendering mode (lighting = clay without materials).",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty():
				return {"ok": true, "text": "Render mode: %s (options: normal, lighting, unshaded, wireframe, overdraw, normals)." % String(console.render_mode)}
			var mode := String(args[0]).to_lower()
			if not console.set_render_mode(mode):
				return {"ok": false, "text": "Unknown render mode '%s'. Use: normal, lighting, unshaded, wireframe, overdraw, normals." % mode}
			return {"ok": true, "text": "Viewport render mode: %s." % mode},
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["normal", "lighting", "unshaded", "wireframe", "overdraw", "normals"] if idx == 0 else []
	)

	commands.register(
		"bind",
		"bind [key] [command...]",
		"Bind a function key (f5-f12) to a command, or list binds.",
		func(ctx: Dictionary) -> Dictionary: return _cmd_bind(ctx, console),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return ["f5", "f6", "f7", "f8", "f10", "f11", "f12"] if idx == 0 else []
	)

	commands.register(
		"unbind",
		"unbind <key>",
		"Remove a hotkey binding.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty():
				return {"ok": false, "text": "Usage: unbind <key>"}
			return console.unbind_key(String(args[0]).to_lower())
	)

	commands.register(
		"run",
		"run <script_name>",
		"Run commands line-by-line from user://dev/scripts/<name>.txt.",
		func(ctx: Dictionary) -> Dictionary:
			var args: Array = ctx["args"]
			if args.is_empty():
				return {"ok": false, "text": "Usage: run <script_name>"}
			return console.run_script_file(String(args[0])),
		func(idx: int, _p: String, _prev: Array[String]) -> Array:
			return console.list_script_files() if idx == 0 else []
	)


static func _cmd_audio(ctx: Dictionary, console: Node) -> Dictionary:
	var mon: Node = console.get_tree().root.get_node_or_null("AudioMonitor")
	if mon == null:
		return {"ok": false, "text": "AudioMonitor autoload not found."}
	var args: Array = ctx["args"]
	if args.is_empty():
		var played: int = int(mon.call(&"get_played_unique_count"))
		var total: int = int(mon.call(&"get_catalog_count"))
		var plays: int = int(mon.call(&"get_total_plays"))
		if console.is_open and console.has_method(&"select_page"):
			console.call(&"select_page", &"audio")
		return {"ok": true, "text": "AudioMonitor: %d / %d unique clips played (%d total plays)." % [played, total, plays]}
	var sub := String(args[0]).to_lower()
	match sub:
		"stop":
			console.stop_audio_preview()
			return {"ok": true, "text": "Stopped audio preview."}
		"reset":
			mon.call(&"reset_counts")
			return {"ok": true, "text": "AudioMonitor play counts reset."}
		"report":
			var grp := String(args[1]) if args.size() >= 2 else "All"
			return {"ok": true, "text": String(mon.call(&"export_report_text", grp))}
		"missing":
			var grp := String(args[1]) if args.size() >= 2 else "All"
			var unplayed: Array = mon.call(&"get_unplayed_in_group", grp)
			if unplayed.is_empty():
				return {"ok": true, "text": "No unplayed clips in '%s'." % grp}
			var shown := unplayed.slice(0, mini(unplayed.size(), 25))
			var suffix := "\n  ... (+%d more)" % (unplayed.size() - shown.size()) if unplayed.size() > shown.size() else ""
			return {"ok": true, "text": "Unplayed in '%s' (%d):\n  %s%s" % [grp, unplayed.size(), "\n  ".join(shown), suffix]}
		"play":
			if args.size() < 2:
				return {"ok": false, "text": "Usage: audio play <clip>"}
			var query := String(args[1]).to_lower()
			var catalog: Array = mon.get(&"catalog") if &"catalog" in mon else []
			var match_rel := ""
			for raw_rel in catalog:
				var rel := String(raw_rel)
				if rel.to_lower() == query or rel.get_file().get_basename().to_lower() == query or rel.to_lower().contains(query):
					match_rel = rel
					break
			if match_rel.is_empty():
				return {"ok": false, "text": "No audio clip matching '%s'." % args[1]}
			var res_path := "res://assets/audio/" + match_rel
			var stream := load(res_path) as AudioStream
			if stream == null:
				return {"ok": false, "text": "Failed to load audio stream '%s'." % res_path}
			console.play_audio_preview(stream)
			return {"ok": true, "text": "Playing %s." % match_rel}
	return {"ok": false, "text": "Usage: audio [play <clip>|stop|missing [group]|report|reset]"}


static func _cmd_perf(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return {"ok": false, "text": "Usage: perf <off|full|mini>"}
	var mode_map := {"off": 0, "full": 1, "mini": 2}
	var mode_str := String(args[0]).to_lower()
	if not mode_map.has(mode_str):
		return {"ok": false, "text": "Usage: perf <off|full|mini>"}
	var perf: Node = console.get_tree().root.get_node_or_null("PerformanceDirector")
	if perf == null or not perf.has_method(&"set_perf_monitor_mode"):
		return {"ok": false, "text": "PerformanceDirector not found."}
	perf.call(&"set_perf_monitor_mode", int(mode_map[mode_str]))
	return {"ok": true, "text": "Performance overlay: %s." % mode_str}


static func _cmd_bind(ctx: Dictionary, console: Node) -> Dictionary:
	var args: Array = ctx["args"]
	if args.is_empty():
		return console.list_binds()
	if args.size() < 2:
		return {"ok": false, "text": "Usage: bind <key> <command...>"}
	var key_name := String(args[0]).to_lower()
	var cmd_parts: Array[String] = []
	for i in range(1, args.size()):
		cmd_parts.append(String(args[i]))
	return console.bind_key(key_name, " ".join(cmd_parts))


static func _cmd_cam(ctx: Dictionary, console: Node) -> Dictionary:
	var cam := console.get_tree().get_first_node_in_group(&"main_camera") as IsometricFollowCamera
	var args: Array = ctx["args"]
	if args.is_empty():
		if cam == null:
			return {"ok": false, "text": "No IsometricFollowCamera in this scene."}
		var eff := cam.get_effective_offset()
		var yaw := cam.get_active_yaw()
		return {"ok": true, "text": "Camera: yaw=%.0f deg · height=%.1f · dist=%.1f · effective=(%.1f, %.1f, %.1f)" % [yaw, eff.y, Vector2(eff.x, eff.z).length(), eff.x, eff.y, eff.z]}
	var sub := String(args[0]).to_lower()
	if sub == "reset":
		IsometricFollowCamera.reset_dev_overrides()
		return {"ok": true, "text": "Camera back to the scene's own view."}
	if sub == "classic":
		IsometricFollowCamera.dev_yaw_override = 0.0
		IsometricFollowCamera.dev_height_override = 12.5
		IsometricFollowCamera.dev_dist_override = 11.5
		return {"ok": true, "text": "Camera preset: classic (yaw=0 deg, height=12.5, dist=11.5)."}
	if sub == "iso":
		IsometricFollowCamera.dev_yaw_override = 45.0
		IsometricFollowCamera.dev_height_override = 16.0
		IsometricFollowCamera.dev_dist_override = 14.5
		return {"ok": true, "text": "Camera preset: iso (yaw=45 deg, height=16.0, dist=14.5)."}
	if args.size() < 2 or not String(args[1]).is_valid_float():
		return {"ok": false, "text": "Usage: cam [classic | iso | yaw <deg> | height <y> | dist <z> | reset]"}
	var val := float(args[1])
	match sub:
		"yaw", "angle", "rot":
			IsometricFollowCamera.dev_yaw_override = clampf(val, -180.0, 180.0)
			return {"ok": true, "text": "Camera yaw set to %.0f deg." % IsometricFollowCamera.dev_yaw_override}
		"height", "y":
			IsometricFollowCamera.dev_height_override = clampf(val, 4.0, 40.0)
			return {"ok": true, "text": "Camera height set to %.1f." % IsometricFollowCamera.dev_height_override}
		"dist", "z", "distance":
			IsometricFollowCamera.dev_dist_override = clampf(val, 4.0, 40.0)
			return {"ok": true, "text": "Camera distance set to %.1f." % IsometricFollowCamera.dev_dist_override}
		_:
			return {"ok": false, "text": "Unknown option '%s'. Try: yaw, height, dist, reset." % sub}


static func _complete_cam(idx: int, prev: Array[String]) -> Array:
	if idx == 0:
		return ["classic", "iso", "yaw", "height", "dist", "reset"]
	if idx == 1 and not prev.is_empty():
		match prev[0].to_lower():
			"yaw":
				return ["0", "30", "45", "-45"]
			"height":
				return ["12.5", "16", "18", "20"]
			"dist":
				return ["11.5", "14.5", "16", "18"]
	return []
