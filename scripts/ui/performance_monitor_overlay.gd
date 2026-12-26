class_name PerformanceMonitorOverlay
extends CanvasLayer
## Live in-game performance monitor (FPS, CPU, GPU, frame-time graphs & render stats).
## Press F9 in any scene (or use DevTools / Settings) to cycle:
##   OFF -> FULL (FPS, CPU, GPU, graphs & breakdown) -> MINIMAL (just FPS & CPU) -> OFF.
## Uses MOUSE_FILTER_IGNORE throughout so it never intercepts gameplay input.

signal mode_changed(new_mode: int)

enum Mode {
	OFF = 0,
	FULL = 1,
	MINIMAL = 2,
}

const TOGGLE_KEY := KEY_F9
const HISTORY_LEN := 120
const TEXT_REFRESH_INTERVAL := 0.25
const GRAPH_REFRESH_INTERVAL := 0.06
const PANEL_WIDTH := 364.0

const COLOR_GOOD := UITokens.ACCENT_VITAL_HP
const COLOR_WARN := UITokens.ACCENT_ARMOR_BREAK
const COLOR_BAD := UITokens.ACCENT_DANGER_HP
const COLOR_CPU := UITokens.ACCENT_SPIRIT_CYAN
const COLOR_GPU := UITokens.ACCENT_LANTERN_GLOW

var _mode: Mode = Mode.OFF
var _measuring_viewport: bool = false

# Rolling ring buffers (newest appended at end, capped at HISTORY_LEN)
var _fps_history: PackedFloat32Array = PackedFloat32Array()
var _frame_ms_history: PackedFloat32Array = PackedFloat32Array()
var _cpu_ms_history: PackedFloat32Array = PackedFloat32Array()
var _gpu_ms_history: PackedFloat32Array = PackedFloat32Array()

# Latest smoothed & raw telemetry snapshot
var _fps: float = 0.0
var _fps_1pct_low: float = 0.0
var _frame_ms: float = 0.0
var _cpu_ms: float = 0.0
var _cpu_pct: float = 0.0
var _gpu_ms: float = 0.0
var _gpu_pct: float = 0.0
var _gpu_supported: bool = false
var _process_ms: float = 0.0
var _physics_ms: float = 0.0
var _render_cpu_ms: float = 0.0
var _render_setup_ms: float = 0.0
var _frame_work_start_usec: int = 0
var _measured_script_ms: float = 0.0
var _draw_calls: int = 0
var _primitives: int = 0
var _render_objects: int = 0
var _static_mem_mb: float = 0.0
var _vram_mb: float = 0.0
var _node_count: int = 0
var _orphan_count: int = 0

var _text_timer: float = 0.0
var _graph_timer: float = 0.0
var _ema_frame_ms: float = 16.67
var _ema_cpu_ms: float = 0.0
var _ema_gpu_ms: float = 0.0

# UI nodes
var _root: Control
var _minimal_panel: PanelContainer
var _minimal_fps_lbl: Label
var _minimal_cpu_lbl: Label

var _full_panel: PanelContainer
var _fps_value_lbl: Label
var _fps_sub_lbl: Label
var _cpu_value_lbl: Label
var _cpu_sub_lbl: Label
var _gpu_value_lbl: Label
var _gpu_sub_lbl: Label
var _fps_graph: _RollingGraph
var _time_graph: _RollingGraph
var _detail_labels: Dictionary = {}
var _adapter_lbl: Label


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Run first in the frame so we can measure active script _process time up to frame_pre_draw
	# without including VSync / SwapBuffers sleep (which Performance.TIME_PROCESS includes).
	process_priority = -10000
	if not RenderingServer.frame_pre_draw.is_connected(_on_frame_pre_draw):
		RenderingServer.frame_pre_draw.connect(_on_frame_pre_draw)
	_build_ui()
	_apply_mode(_mode)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_on_frame_pre_draw):
		RenderingServer.frame_pre_draw.disconnect(_on_frame_pre_draw)
	_set_viewport_timing(false)


func _on_frame_pre_draw() -> void:
	if _mode == Mode.OFF or _frame_work_start_usec <= 0:
		return
	_measured_script_ms = float(Time.get_ticks_usec() - _frame_work_start_usec) / 1000.0
	_frame_work_start_usec = 0


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == TOGGLE_KEY:
		cycle_mode()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func cycle_mode(persist: bool = true) -> void:
	var next_mode := ((int(_mode) + 1) % 3) as Mode
	set_mode(next_mode, persist)


func set_mode(new_mode: int, persist: bool = true) -> void:
	var clamped := clampi(new_mode, Mode.OFF, Mode.MINIMAL) as Mode
	var changed := clamped != _mode
	_mode = clamped
	if is_node_ready():
		_apply_mode(_mode)
	if persist:
		GameSettings.set_perf_monitor_mode(int(_mode))
	if changed:
		mode_changed.emit(int(_mode))


func get_mode() -> Mode:
	return _mode


static func get_mode_name(mode_val: int) -> String:
	match mode_val:
		Mode.FULL:
			return "Full"
		Mode.MINIMAL:
			return "Minimal"
		_:
			return "Off"


func get_snapshot() -> Dictionary:
	return {
		"mode": int(_mode),
		"fps": _fps,
		"fps_1pct_low": _fps_1pct_low,
		"frame_ms": _frame_ms,
		"cpu_ms": _cpu_ms,
		"cpu_pct": _cpu_pct,
		"gpu_ms": _gpu_ms,
		"gpu_pct": _gpu_pct,
		"gpu_supported": _gpu_supported,
		"process_ms": _process_ms,
		"physics_ms": _physics_ms,
		"render_cpu_ms": _render_cpu_ms,
		"draw_calls": _draw_calls,
		"primitives": _primitives,
		"render_objects": _render_objects,
		"static_mem_mb": _static_mem_mb,
		"vram_mb": _vram_mb,
		"node_count": _node_count,
		"orphan_count": _orphan_count,
	}


func _apply_mode(m: Mode) -> void:
	_minimal_panel.visible = (m == Mode.MINIMAL)
	_full_panel.visible = (m == Mode.FULL)
	_set_viewport_timing(m != Mode.OFF)
	set_process(m != Mode.OFF)
	if m != Mode.OFF:
		_sample_metrics(1.0 / 60.0)
		_refresh_ui()
		if m == Mode.FULL:
			_refresh_graphs()


func _set_viewport_timing(enabled: bool) -> void:
	if _measuring_viewport == enabled:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var rid := vp.get_viewport_rid()
	if rid.is_valid():
		RenderingServer.viewport_set_measure_render_time(rid, enabled)
		_measuring_viewport = enabled


func _process(delta: float) -> void:
	if _mode == Mode.OFF:
		return
	_frame_work_start_usec = Time.get_ticks_usec()
	_sample_metrics(delta)
	_text_timer += delta
	if _text_timer >= TEXT_REFRESH_INTERVAL:
		_text_timer = 0.0
		_refresh_ui()
	if _mode == Mode.FULL:
		_graph_timer += delta
		if _graph_timer >= GRAPH_REFRESH_INTERVAL:
			_graph_timer = 0.0
			_refresh_graphs()


func _sample_metrics(delta: float) -> void:
	var dt := maxf(delta, 0.0001)
	var raw_frame_ms := dt * 1000.0
	var raw_fps := Performance.get_monitor(Performance.TIME_FPS)
	if raw_fps <= 0.0:
		raw_fps = 1.0 / dt

	_process_ms = _measured_script_ms
	_physics_ms = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0

	var vp := get_viewport()
	var rid := vp.get_viewport_rid() if vp != null else RID()
	if rid.is_valid() and _measuring_viewport:
		_render_cpu_ms = maxf(RenderingServer.viewport_get_measured_render_time_cpu(rid), 0.0)
		_render_setup_ms = maxf(RenderingServer.get_frame_setup_time_cpu(), 0.0)
		_gpu_ms = maxf(RenderingServer.viewport_get_measured_render_time_gpu(rid), 0.0)
	else:
		_render_cpu_ms = 0.0
		_render_setup_ms = 0.0
		_gpu_ms = 0.0

	if _gpu_ms > 0.001:
		_gpu_supported = true

	var raw_cpu_ms := minf(_process_ms + _physics_ms + _render_cpu_ms + _render_setup_ms, raw_frame_ms)

	# Smooth values with an exponential moving average for readable readouts.
	var alpha := clampf(dt * 8.0, 0.05, 0.5)
	_ema_frame_ms = lerpf(_ema_frame_ms, raw_frame_ms, alpha)
	_ema_cpu_ms = lerpf(_ema_cpu_ms, raw_cpu_ms, alpha)
	_ema_gpu_ms = lerpf(_ema_gpu_ms, _gpu_ms, alpha)

	_fps = raw_fps
	_frame_ms = _ema_frame_ms
	_cpu_ms = _ema_cpu_ms
	_cpu_pct = clampf((_cpu_ms / maxf(_frame_ms, 0.001)) * 100.0, 0.0, 100.0)
	_gpu_pct = clampf((_ema_gpu_ms / maxf(_frame_ms, 0.001)) * 100.0, 0.0, 100.0) if _gpu_supported else 0.0

	if _mode == Mode.FULL:
		_push_sample(_fps_history, raw_fps)
		_push_sample(_frame_ms_history, raw_frame_ms)
		_push_sample(_cpu_ms_history, raw_cpu_ms)
		_push_sample(_gpu_ms_history, _gpu_ms)
		_fps_1pct_low = _compute_1pct_low_fps()

		_draw_calls = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		_primitives = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		_render_objects = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
		_static_mem_mb = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		_vram_mb = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		_node_count = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		_orphan_count = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _push_sample(buf: PackedFloat32Array, val: float) -> void:
	if buf.size() >= HISTORY_LEN:
		buf.remove_at(0)
	buf.append(val)


func _compute_1pct_low_fps() -> float:
	if _frame_ms_history.is_empty():
		return _fps
	var sorted := _frame_ms_history.duplicate()
	sorted.sort()
	var idx := clampi(int(ceil(float(sorted.size()) * 0.99)) - 1, 0, sorted.size() - 1)
	var worst_ms := maxf(sorted[idx], 0.001)
	return 1000.0 / worst_ms


func _refresh_ui() -> void:
	var fps_int := roundi(_fps)
	var cpu_int := roundi(_cpu_pct)
	var fps_col := _fps_color(_fps)
	var cpu_col := _load_color(_cpu_pct)

	if _mode == Mode.MINIMAL:
		_minimal_fps_lbl.text = "FPS %d" % fps_int
		_minimal_fps_lbl.add_theme_color_override(&"font_color", fps_col)
		_minimal_cpu_lbl.text = "CPU %d%%" % cpu_int
		_minimal_cpu_lbl.add_theme_color_override(&"font_color", cpu_col)
		return

	if _mode != Mode.FULL:
		return

	_fps_value_lbl.text = "%d" % fps_int
	_fps_value_lbl.add_theme_color_override(&"font_color", fps_col)
	_fps_sub_lbl.text = "1%% low %d" % roundi(_fps_1pct_low)

	_cpu_value_lbl.text = "%d%%" % cpu_int
	_cpu_value_lbl.add_theme_color_override(&"font_color", cpu_col)
	_cpu_sub_lbl.text = "%.1f ms" % _cpu_ms

	if _gpu_supported:
		_gpu_value_lbl.text = "%d%%" % roundi(_gpu_pct)
		_gpu_value_lbl.add_theme_color_override(&"font_color", _load_color(_gpu_pct))
		_gpu_sub_lbl.text = "%.1f ms" % _ema_gpu_ms
	else:
		_gpu_value_lbl.text = "N/A"
		_gpu_value_lbl.add_theme_color_override(&"font_color", UITokens.TEXT_SECONDARY)
		_gpu_sub_lbl.text = "no timer"

	(_detail_labels["frame"] as Label).text = "%.1f ms" % _frame_ms
	(_detail_labels["proc"] as Label).text = "%.1f / %.1f ms" % [_process_ms, _physics_ms]
	(_detail_labels["draws"] as Label).text = "%d  (%d obj)" % [_draw_calls, _render_objects]
	(_detail_labels["prims"] as Label).text = "%.1fK" % (float(_primitives) / 1000.0)
	(_detail_labels["ram"] as Label).text = "%.0f MB" % _static_mem_mb
	(_detail_labels["vram"] as Label).text = "%.0f MB" % _vram_mb
	var nodes_lbl := _detail_labels["nodes"] as Label
	if _orphan_count > 0:
		nodes_lbl.text = "%d (%d orph)" % [_node_count, _orphan_count]
		nodes_lbl.add_theme_color_override(&"font_color", COLOR_WARN)
	else:
		nodes_lbl.text = "%d" % _node_count
		nodes_lbl.add_theme_color_override(&"font_color", UITokens.TEXT_PRIMARY)


func _refresh_graphs() -> void:
	if _fps_graph != null:
		var max_fps := 90.0
		for v in _fps_history:
			if v > max_fps:
				max_fps = ceilf(v / 30.0) * 30.0
		_fps_graph.set_series([
			{"data": _fps_history, "color": COLOR_GOOD, "fill": true},
		], max_fps, [
			{"y": 60.0, "color": Color(0.49, 0.84, 0.23, 0.45), "label": "60"},
			{"y": 30.0, "color": Color(0.85, 0.12, 0.25, 0.45), "label": "30"},
		])

	if _time_graph != null:
		var max_ms := 36.0
		for v in _cpu_ms_history:
			if v > max_ms:
				max_ms = ceilf(v / 10.0) * 10.0
		for v in _gpu_ms_history:
			if v > max_ms:
				max_ms = ceilf(v / 10.0) * 10.0
		var series: Array[Dictionary] = [
			{"data": _cpu_ms_history, "color": COLOR_CPU, "fill": true},
		]
		if _gpu_supported:
			series.append({"data": _gpu_ms_history, "color": COLOR_GPU, "fill": false})
		_time_graph.set_series(series, max_ms, [
			{"y": 16.67, "color": Color(0.49, 0.84, 0.23, 0.45), "label": "16.7ms"},
			{"y": 33.33, "color": Color(0.85, 0.12, 0.25, 0.45), "label": "33.3ms"},
		])


func _fps_color(fps_val: float) -> Color:
	if fps_val >= 55.0:
		return COLOR_GOOD
	if fps_val >= 30.0:
		return COLOR_WARN
	return COLOR_BAD


func _load_color(pct: float) -> Color:
	if pct < 60.0:
		return COLOR_GOOD
	if pct < 85.0:
		return COLOR_WARN
	return COLOR_BAD


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_minimal_panel()
	_build_full_panel()


func _build_minimal_panel() -> void:
	_minimal_panel = PanelContainer.new()
	_minimal_panel.name = "MinimalPanel"
	_minimal_panel.anchor_left = 1.0
	_minimal_panel.anchor_right = 1.0
	_minimal_panel.anchor_top = 0.0
	_minimal_panel.anchor_bottom = 0.0
	_minimal_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_minimal_panel.offset_left = -220.0
	_minimal_panel.offset_top = 14.0
	_minimal_panel.offset_right = -14.0
	_minimal_panel.offset_bottom = 48.0
	_minimal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimal_panel.add_theme_stylebox_override(
		&"panel",
		UITokens.make_panel_style(Color(0.06, 0.065, 0.05, 0.84), UITokens.INK_SEAM, 2, 4, 12, 6)
	)
	_root.add_child(_minimal_panel)

	var hbox := HBoxContainer.new()
	hbox.name = "Row"
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override(&"separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimal_panel.add_child(hbox)

	_minimal_fps_lbl = _make_label("FPS 60", 15, UITokens.FONT_BOLD, COLOR_GOOD)
	hbox.add_child(_minimal_fps_lbl)

	var sep := _make_label("·", 15, UITokens.FONT_BOLD, UITokens.TEXT_DISABLED)
	hbox.add_child(sep)

	_minimal_cpu_lbl = _make_label("CPU 0%", 15, UITokens.FONT_BOLD, COLOR_GOOD)
	hbox.add_child(_minimal_cpu_lbl)


func _build_full_panel() -> void:
	_full_panel = PanelContainer.new()
	_full_panel.name = "FullPanel"
	_full_panel.anchor_left = 1.0
	_full_panel.anchor_right = 1.0
	_full_panel.anchor_top = 0.0
	_full_panel.anchor_bottom = 0.0
	_full_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_full_panel.offset_left = -(PANEL_WIDTH + 14.0)
	_full_panel.offset_top = 14.0
	_full_panel.offset_right = -14.0
	_full_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	_full_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full_panel.add_theme_stylebox_override(
		&"panel",
		UITokens.make_panel_style(Color(0.06, 0.065, 0.05, 0.90), UITokens.ACCENT_LANTERN, 2, 5, 14, 12)
	)
	_root.add_child(_full_panel)

	var col := VBoxContainer.new()
	col.name = "Column"
	col.add_theme_constant_override(&"separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full_panel.add_child(col)

	# Header
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(header)

	var title := _make_label("PERFORMANCE", 13, UITokens.FONT_LABEL, UITokens.ACCENT_LANTERN_GLOW)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var hint := _make_label("[F9] Minimal", 11, UITokens.FONT_LABEL, UITokens.TEXT_SECONDARY)
	header.add_child(hint)

	# 3 Hero KPI cards: FPS / CPU / GPU
	var kpis := HBoxContainer.new()
	kpis.name = "KPIs"
	kpis.add_theme_constant_override(&"separation", 8)
	kpis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(kpis)

	var fps_card := _make_kpi_card("FPS", "60", "1% low 60", COLOR_GOOD)
	_fps_value_lbl = fps_card["value"]
	_fps_sub_lbl = fps_card["sub"]
	kpis.add_child(fps_card["panel"])

	var cpu_card := _make_kpi_card("CPU", "0%", "0.0 ms", COLOR_CPU)
	_cpu_value_lbl = cpu_card["value"]
	_cpu_sub_lbl = cpu_card["sub"]
	kpis.add_child(cpu_card["panel"])

	var gpu_card := _make_kpi_card("GPU", "N/A", "no timer", COLOR_GPU)
	_gpu_value_lbl = gpu_card["value"]
	_gpu_sub_lbl = gpu_card["sub"]
	kpis.add_child(gpu_card["panel"])

	# Graph 1: FPS
	col.add_child(_make_label("FPS HISTORY", 11, UITokens.FONT_LABEL, UITokens.TEXT_SECONDARY))
	_fps_graph = _RollingGraph.new()
	_fps_graph.name = "FpsGraph"
	_fps_graph.custom_minimum_size = Vector2(0.0, 56.0)
	_fps_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_fps_graph)

	# Graph 2: CPU vs GPU Frame Time (ms)
	var time_head := HBoxContainer.new()
	time_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(time_head)
	var time_lbl := _make_label("FRAME TIME (ms)", 11, UITokens.FONT_LABEL, UITokens.TEXT_SECONDARY)
	time_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_head.add_child(time_lbl)
	time_head.add_child(_make_label("■ CPU  ", 11, UITokens.FONT_LABEL, COLOR_CPU))
	time_head.add_child(_make_label("■ GPU", 11, UITokens.FONT_LABEL, COLOR_GPU))

	_time_graph = _RollingGraph.new()
	_time_graph.name = "TimeGraph"
	_time_graph.custom_minimum_size = Vector2(0.0, 56.0)
	_time_graph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_time_graph)

	# Detailed telemetry grid
	var grid := GridContainer.new()
	grid.name = "Details"
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 3)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(grid)

	for row_def: Array in [
		["frame", "Frame time"],
		["proc", "Proc / Phys"],
		["draws", "Draw calls"],
		["prims", "Primitives"],
		["ram", "Static RAM"],
		["vram", "Video RAM"],
		["nodes", "Nodes"],
	]:
		var key_lbl := _make_label(row_def[1], 12, UITokens.FONT_TEXT, UITokens.TEXT_SECONDARY)
		key_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(key_lbl)
		var val_lbl := _make_label("—", 12, UITokens.FONT_BOLD, UITokens.TEXT_PRIMARY)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(val_lbl)
		_detail_labels[row_def[0]] = val_lbl

	# Adapter / renderer footer
	var adapter_name := RenderingServer.get_video_adapter_name()
	if adapter_name.is_empty():
		adapter_name = DisplayServer.get_name()
	_adapter_lbl = _make_label(adapter_name, 10, UITokens.FONT_TEXT, UITokens.TEXT_DISABLED)
	_adapter_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_adapter_lbl)


func _make_kpi_card(title_text: String, initial_val: String, initial_sub: String, accent: Color) -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(
		&"panel",
		UITokens.make_panel_style(Color(0.11, 0.12, 0.095, 0.92), Color(accent.r, accent.g, accent.b, 0.45), 1, 4, 8, 6)
	)
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override(&"separation", 1)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vbox)

	var head := _make_label(title_text, 10, UITokens.FONT_LABEL, UITokens.TEXT_SECONDARY)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(head)

	var val := _make_label(initial_val, 22, UITokens.FONT_BOLD, accent)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(val)

	var sub := _make_label(initial_sub, 10, UITokens.FONT_TEXT, UITokens.TEXT_SECONDARY)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	return {"panel": panel, "value": val, "sub": sub}


func _make_label(text: String, font_size: int, font: Font, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_override(&"font", font)
	lbl.add_theme_font_size_override(&"font_size", font_size)
	lbl.add_theme_color_override(&"font_color", color)
	return lbl


class _RollingGraph extends Control:
	var _series: Array[Dictionary] = []
	var _max_y: float = 100.0
	var _guides: Array[Dictionary] = []

	func set_series(series: Array[Dictionary], max_y: float, guides: Array[Dictionary]) -> void:
		_series = series
		_max_y = maxf(max_y, 1.0)
		_guides = guides
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0 or h <= 4.0:
			return
		# Dark chart plate
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.04, 0.03, 0.92), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.26, 0.21, 0.7), false, 1.0)

		# Horizontal reference guide lines (single line per guide to avoid dashed-segment draw call overhead)
		for guide in _guides:
			var gy := float(guide["y"])
			if gy > _max_y:
				continue
			var py := h - clampf(gy / _max_y, 0.0, 1.0) * (h - 4.0) - 2.0
			draw_line(Vector2(2.0, py), Vector2(w - 2.0, py), guide["color"], 1.0, false)
			if guide.has("label"):
				draw_string(UITokens.FONT_LABEL, Vector2(4.0, maxf(py - 2.0, 10.0)), String(guide["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, guide["color"])

		# Plot each data series
		for entry in _series:
			var data: PackedFloat32Array = entry["data"]
			var n := data.size()
			if n < 2:
				continue
			var col: Color = entry["color"]
			var pts := PackedVector2Array()
			pts.resize(n)
			var step_x := (w - 4.0) / float(max(HISTORY_LEN - 1, 1))
			var start_x := w - 2.0 - step_x * float(n - 1)
			for i in n:
				var x := start_x + float(i) * step_x
				var norm := clampf(data[i] / _max_y, 0.0, 1.0)
				var y := h - 2.0 - norm * (h - 4.0)
				pts[i] = Vector2(x, y)

			if bool(entry.get("fill", false)):
				var poly := PackedVector2Array()
				poly.append(Vector2(pts[0].x, h - 2.0))
				for pt in pts:
					poly.append(pt)
				poly.append(Vector2(pts[n - 1].x, h - 2.0))
				draw_colored_polygon(poly, Color(col.r, col.g, col.b, 0.14))

			draw_polyline(pts, col, 1.75, true)
