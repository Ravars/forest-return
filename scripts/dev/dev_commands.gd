extends RefCounted
## Command registry, tokenizer, `;`-chain runner, typo suggester, and autocomplete engine.

var _commands: Dictionary = {} # lowercase name -> {name, usage, help, handler, completer}


func register(
	cmd_name: String,
	usage: String,
	help_text: String,
	handler: Callable,
	completer: Callable = Callable()
) -> void:
	var key := cmd_name.strip_edges().to_lower()
	_commands[key] = {
		"name": key,
		"usage": usage,
		"help": help_text,
		"handler": handler,
		"completer": completer,
	}


func clear_all() -> void:
	_commands.clear()


func all_names() -> Array[String]:
	var names: Array[String] = []
	for k: String in _commands.keys():
		names.append(k)
	names.sort()
	return names


func get_command(cmd_name: String) -> Dictionary:
	return _commands.get(cmd_name.strip_edges().to_lower(), {})


func execute(raw_line: String) -> Dictionary:
	var trimmed := raw_line.strip_edges()
	if trimmed.is_empty():
		return {"ok": true, "text": ""}
	var segments := trimmed.split(";", false)
	var outputs: Array[String] = []
	var all_ok := true
	for seg in segments:
		var res := _execute_single(seg.strip_edges())
		var txt := String(res.get("text", ""))
		if not txt.is_empty():
			outputs.append(txt)
		if not bool(res.get("ok", false)):
			all_ok = false
			break
	return {"ok": all_ok, "text": "\n".join(outputs)}


func _execute_single(segment: String) -> Dictionary:
	if segment.is_empty():
		return {"ok": true, "text": ""}
	var tokens := _tokenize(segment)
	if tokens.is_empty():
		return {"ok": true, "text": ""}
	var raw_cmd := tokens[0].to_lower()
	var force := false
	if raw_cmd.ends_with("!"):
		force = true
		raw_cmd = raw_cmd.trim_suffix("!")
	var args: Array[String] = []
	var target := "@1"
	for i in range(1, tokens.size()):
		var tok := tokens[i]
		if tok == "!":
			force = true
		elif tok.begins_with("@"):
			target = tok.to_lower()
		else:
			args.append(tok)
	if not _commands.has(raw_cmd):
		var guess := _suggest_command(raw_cmd)
		var msg := "Unknown command '%s'." % raw_cmd
		if not guess.is_empty():
			msg += " Did you mean '%s'?" % guess
		else:
			msg += " Type 'help' for commands."
		return {"ok": false, "text": msg}
	var entry: Dictionary = _commands[raw_cmd]
	var handler: Callable = entry["handler"]
	var ctx := {
		"command": raw_cmd,
		"args": args,
		"force": force,
		"target": target,
	}
	var result: Variant = handler.call(ctx)
	if result is Dictionary:
		return result
	return {"ok": true, "text": str(result)}


## Returns up to 10 autocomplete candidates: [{"value": String, "hint": String}].
func complete(raw_input: String) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var last_seg := raw_input
	var semi := raw_input.rfind(";")
	if semi >= 0:
		last_seg = raw_input.substr(semi + 1)
	var trimmed_left := last_seg.lstrip(" \t")
	if trimmed_left.is_empty():
		return results
	var has_trailing_space := trimmed_left.ends_with(" ")
	var tokens := _tokenize(trimmed_left)
	if tokens.is_empty():
		return results

	# Completing command name
	if tokens.size() == 1 and not has_trailing_space:
		var prefix := tokens[0].to_lower().trim_suffix("!")
		for name: String in all_names():
			if name.begins_with(prefix):
				var entry: Dictionary = _commands[name]
				results.append({"value": name, "hint": "%s  —  %s" % [entry["usage"], entry["help"]]})
				if results.size() >= 10:
					break
		return results

	# Completing command argument
	var cmd_name := tokens[0].to_lower().trim_suffix("!")
	if not _commands.has(cmd_name):
		return results
	var entry: Dictionary = _commands[cmd_name]
	var completer: Callable = entry["completer"]
	if not completer.is_valid():
		return results
	var arg_index := tokens.size() - 1 if has_trailing_space else tokens.size() - 2
	var arg_prefix := "" if has_trailing_space else tokens[tokens.size() - 1].to_lower()
	var prev_args: Array[String] = []
	for i in range(1, tokens.size() if has_trailing_space else tokens.size() - 1):
		prev_args.append(tokens[i])
	var raw_candidates: Array = completer.call(arg_index, arg_prefix, prev_args)
	for item in raw_candidates:
		var val := String(item["value"]) if item is Dictionary else String(item)
		var hint := String(item.get("hint", "")) if item is Dictionary else ""
		if arg_prefix.is_empty() or val.to_lower().begins_with(arg_prefix):
			results.append({"value": val, "hint": hint})
			if results.size() >= 10:
				break
	return results


static func _tokenize(text: String) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	var in_quote := false
	for i in text.length():
		var c := text[i]
		if c == "\"":
			in_quote = not in_quote
		elif (c == " " or c == "\t") and not in_quote:
			if not cur.is_empty():
				out.append(cur)
				cur = ""
		else:
			cur += c
	if not cur.is_empty():
		out.append(cur)
	return out


func _suggest_command(typo: String) -> String:
	var best := ""
	var best_dist := 3
	for name: String in _commands.keys():
		var d := _levenshtein(typo, name)
		if d < best_dist:
			best_dist = d
			best = name
	return best


static func _levenshtein(a: String, b: String) -> int:
	var n := a.length()
	var m := b.length()
	if n == 0:
		return m
	if m == 0:
		return n
	var prev: Array[int] = []
	prev.resize(m + 1)
	for j in m + 1:
		prev[j] = j
	for i in range(1, n + 1):
		var curr: Array[int] = []
		curr.resize(m + 1)
		curr[0] = i
		for j in range(1, m + 1):
			var cost := 0 if a[i - 1] == b[j - 1] else 1
			curr[j] = mini(mini(curr[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost)
		prev = curr
	return prev[m]
