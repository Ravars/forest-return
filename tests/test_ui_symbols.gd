extends SceneTree
## Every symbol the UI writes must exist in the fonts the game ships: a browser has no system font to fall back on.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var fonts: Array[Font] = [ThemeDB.fallback_font]
	fonts.append_array(ThemeDB.fallback_font.fallbacks)
	var missing := {}
	_scan("res://scripts", fonts, missing)
	_scan("res://scenes", fonts, missing)
	_scan("res://resources", fonts, missing)
	for symbol: String in missing:
		print("  [FAIL] %s (U+%04X) is in no shipped font: %s. Add it to tools/make_symbol_font.py" % [symbol, symbol.unicode_at(0), missing[symbol]])
	print("UI SYMBOLS: %s" % ("ALL PASSED" if missing.is_empty() else "%d MISSING" % missing.size()))
	quit(0 if missing.is_empty() else 1)


func _scan(folder: String, fonts: Array[Font], missing: Dictionary) -> void:
	for file in DirAccess.get_files_at(folder):
		if not file.get_extension() in ["gd", "tscn", "tres"]:
			continue
		for line in FileAccess.get_file_as_string(folder.path_join(file)).split("\n"):
			if file.ends_with(".gd"):
				line = line.get_slice("## ", 0)
				if line.strip_edges().begins_with("#"):
					continue
			for symbol in line:
				var code := symbol.unicode_at(0)
				if code > 127 and not fonts.any(func(font: Font) -> bool: return font.has_char(code)):
					missing[symbol] = file
	for child in DirAccess.get_directories_at(folder):
		_scan(folder.path_join(child), fonts, missing)
