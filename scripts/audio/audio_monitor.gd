extends Node
## Global runtime audio coverage monitor (Autoload: AudioMonitor).
## Automatically tracks every AudioStreamPlayer / 2D / 3D in the SceneTree using
## AudioStreamPlayback instance IDs so every real play (and re-trigger) is counted
## without modifying individual enemy, player, hub, or UI scripts.
## Hosts the F4 AudioAuditPanel overlay in every scene.

const AUDIO_ROOT := "res://assets/audio"
const PREVIEW_META := &"audio_monitor_ignore"
const MAX_RECENT_LOG := 20

signal audio_played(rel_path: String, count: int, bus: StringName, source_name: String)
signal counts_reset
signal catalog_updated

## Ordered list of relative paths under res://assets/audio/ (e.g. "enemies_f1/sprinkler_spire/sprinkler_hit.wav").
var catalog: Array[String] = []
## Ordered list of group folders (e.g. "enemies_f1/sprinkler_spire", "player/stalker", "ui").
var groups: Array[String] = []
## rel_path -> int play count
var play_counts: Dictionary = {}
## rel_path -> StringName last bus used
var last_bus: Dictionary = {}
## rel_path -> String last source node label
var last_source: Dictionary = {}
## Recent play entries: [{"path": String, "bus": StringName, "source": String, "count": int}]
var recent_log: Array[Dictionary] = []

## Active in editor, debug exports, and headless tests; disabled in release exports to avoid per-frame tree polling.
@export var enabled: bool = true

var panel: AudioAuditPanel = null

## Tracked players: instance_id -> {"node": Node, "last_pb": int}
var _tracked: Dictionary = {}
var _total_plays: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.is_debug_build() and not OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		enabled = false
	if not enabled:
		set_process(false)
		return
	rescan_catalog()
	var tree := get_tree()
	if tree != null:
		if not tree.node_added.is_connected(_on_node_added):
			tree.node_added.connect(_on_node_added)
		if tree.root != null:
			_scan_tree_players(tree.root)
	# Attach the F4 live audit panel so it is available in every scene.
	panel = AudioAuditPanel.new()
	panel.name = "AudioAuditPanel"
	add_child(panel)
	panel.setup(self)


func _process(_delta: float) -> void:
	poll_now()


## Scans all tracked AudioStreamPlayer / 2D / 3D nodes for new playback instances.
## Also callable directly by automated tests without waiting for an extra frame.
func poll_now() -> void:
	var dead_ids: Array[int] = []
	for id: int in _tracked.keys():
		var entry: Dictionary = _tracked[id]
		var raw: Variant = entry["node"]
		if not is_instance_valid(raw):
			dead_ids.append(id)
			continue
		var node: Node = raw as Node
		if node == null or not node.is_inside_tree():
			dead_ids.append(id)
			continue
		if _should_ignore_player(node):
			continue
		var is_playing: bool = bool(node.get("playing"))
		if not is_playing:
			entry["last_pb"] = 0
			continue
		var pb_id := _get_playback_id(node)
		if pb_id == 0:
			continue
		if pb_id != int(entry["last_pb"]):
			entry["last_pb"] = pb_id
			var stream := node.get("stream") as AudioStream
			var bus := StringName(node.get("bus"))
			var source := _describe_source(node)
			record_play(stream, bus, source)
	for id in dead_ids:
		_tracked.erase(id)


## Rescans res://assets/audio/ for all .wav files.
func rescan_catalog() -> void:
	catalog.clear()
	groups.clear()
	var group_set: Dictionary = {}
	_walk_audio_dir(AUDIO_ROOT, "", group_set)
	catalog.sort()
	var sorted_groups: Array[String] = []
	for g: String in group_set.keys():
		sorted_groups.append(g)
	sorted_groups.sort()
	groups = sorted_groups
	catalog_updated.emit()


## Records a play event for `stream` (can also be called directly as an event bus).
func record_play(stream: AudioStream, bus: StringName = &"SFX", source_name: String = "") -> void:
	if stream == null:
		return
	var rel := normalize_path(stream.resource_path)
	if rel.is_empty():
		return
	if not catalog.has(rel):
		catalog.append(rel)
		catalog.sort()
	var next_count: int = int(play_counts.get(rel, 0)) + 1
	play_counts[rel] = next_count
	last_bus[rel] = bus
	last_source[rel] = source_name
	_total_plays += 1
	recent_log.push_front({
		"path": rel,
		"bus": bus,
		"source": source_name,
		"count": next_count,
	})
	if recent_log.size() > MAX_RECENT_LOG:
		recent_log.resize(MAX_RECENT_LOG)
	audio_played.emit(rel, next_count, bus, source_name)


func reset_counts() -> void:
	play_counts.clear()
	last_bus.clear()
	last_source.clear()
	recent_log.clear()
	_total_plays = 0
	for id: int in _tracked.keys():
		(_tracked[id] as Dictionary)["last_pb"] = 0
	counts_reset.emit()


func get_count(path_or_rel: String) -> int:
	return int(play_counts.get(normalize_path(path_or_rel), 0))


func get_total_plays() -> int:
	return _total_plays


func get_played_unique_count() -> int:
	return play_counts.size()


func get_catalog_count() -> int:
	return catalog.size()


func get_group_of(rel_path: String) -> String:
	var idx := rel_path.rfind("/")
	if idx <= 0:
		return "root"
	return rel_path.substr(0, idx)


func get_unplayed_in_group(group_name: String) -> Array[String]:
	var result: Array[String] = []
	for rel in catalog:
		if (group_name == "All" or get_group_of(rel) == group_name) and get_count(rel) == 0:
			result.append(rel)
	return result


func normalize_path(path: String) -> String:
	if path.is_empty():
		return ""
	var prefix := AUDIO_ROOT + "/"
	if path.begins_with(prefix):
		return path.substr(prefix.length())
	return path


func export_report_text(group_filter: String = "All") -> String:
	var lines: Array[String] = []
	var played_n := 0
	var total_n := 0
	var played_lines: Array[String] = []
	var unplayed_lines: Array[String] = []
	for rel in catalog:
		if group_filter != "All" and get_group_of(rel) != group_filter:
			continue
		total_n += 1
		var c := get_count(rel)
		if c > 0:
			played_n += 1
			played_lines.append("  [x%d] %s  (%s · %s)" % [c, rel, String(last_bus.get(rel, &"SFX")), String(last_source.get(rel, ""))])
		else:
			unplayed_lines.append("  [  0] %s" % rel)
	var pct := (100.0 * float(played_n) / float(total_n)) if total_n > 0 else 0.0
	lines.append("=== Forest Return Audio Monitor Report (%s) ===" % group_filter)
	lines.append("Coverage: %d / %d (%.1f%%) · Total plays: %d" % [played_n, total_n, pct, _total_plays])
	lines.append("")
	lines.append("-- Played (%d) --" % played_lines.size())
	lines.append_array(played_lines)
	lines.append("")
	lines.append("-- Never Played (%d) --" % unplayed_lines.size())
	lines.append_array(unplayed_lines)
	return "\n".join(lines)


func _on_node_added(node: Node) -> void:
	if _is_audio_player(node):
		_register_player(node)


func _scan_tree_players(node: Node) -> void:
	if _is_audio_player(node):
		_register_player(node)
	for child in node.get_children():
		_scan_tree_players(child)


func _register_player(node: Node) -> void:
	var id := node.get_instance_id()
	if _tracked.has(id):
		return
	_tracked[id] = {"node": node, "last_pb": 0}


func _is_audio_player(node: Node) -> bool:
	return node is AudioStreamPlayer or node is AudioStreamPlayer2D or node is AudioStreamPlayer3D


func _should_ignore_player(node: Node) -> bool:
	if node.has_meta(PREVIEW_META):
		return true
	var cur := node.get_parent()
	while cur != null:
		if cur.has_meta(PREVIEW_META) or cur is AudioAuditPanel:
			return true
		var scr := cur.get_script() as Script
		if scr != null and scr.get_global_name() == &"AudioTestLab":
			return true
		cur = cur.get_parent()
	return false


func _get_playback_id(node: Node) -> int:
	if node is AudioStreamPlayer:
		var p := node as AudioStreamPlayer
		return p.get_stream_playback().get_instance_id() if p.has_stream_playback() else 0
	if node is AudioStreamPlayer3D:
		var p3 := node as AudioStreamPlayer3D
		return p3.get_stream_playback().get_instance_id() if p3.has_stream_playback() else 0
	if node is AudioStreamPlayer2D:
		var p2 := node as AudioStreamPlayer2D
		return p2.get_stream_playback().get_instance_id() if p2.has_stream_playback() else 0
	return 0


func _describe_source(node: Node) -> String:
	var p := node.get_parent()
	if p == null:
		return node.name
	if p is EnemyAudioController or p is CombatJuiceController:
		var gp := p.get_parent()
		if gp != null:
			return gp.name
	return p.name


func _walk_audio_dir(dir_path: String, rel_prefix: String, group_set: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not fname.begins_with("."):
			var full := dir_path + "/" + fname
			var rel := fname if rel_prefix.is_empty() else (rel_prefix + "/" + fname)
			if dir.current_is_dir():
				_walk_audio_dir(full, rel, group_set)
			else:
				var lower := fname.to_lower()
				if lower.ends_with(".wav") or lower.ends_with(".wav.import"):
					var wav_rel := rel.trim_suffix(".import") if lower.ends_with(".import") else rel
					if not catalog.has(wav_rel):
						catalog.append(wav_rel)
					group_set[get_group_of(wav_rel)] = true
		fname = dir.get_next()
	dir.list_dir_end()
