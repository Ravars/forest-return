class_name AudioTestLab
extends Control
## Interactive Audio Test Lab & Soundboard for Forest Return.
## Auto-discovers all .wav files under res://assets/audio/, supports category/subgroup/search
## filtering, pitch/volume/loop/bus testing, simultaneous Ambience + Music mix beds, and a
## live 8-bus AudioServer mixer.

const AUDIO_ROOT := "res://assets/audio"
const MAIN_MENU_SCENE := "res://scenes/temp_playtest/playtest_main_menu.tscn"

@onready var _browser_panel: PanelContainer = $Margin/VBox/BodyRow/BrowserPanel
@onready var _audition_panel: PanelContainer = $Margin/VBox/BodyRow/AuditionPanel
@onready var _mixer_panel: PanelContainer = $Margin/VBox/BodyRow/MixerPanel

@onready var _count_label: Label = $Margin/VBox/HeaderRow/CountLabel
@onready var _btn_rescan: Button = $Margin/VBox/HeaderRow/BtnRescan
@onready var _btn_stop_all: Button = $Margin/VBox/HeaderRow/BtnStopAll
@onready var _btn_main_menu: Button = $Margin/VBox/HeaderRow/BtnMainMenu

@onready var _category_option: OptionButton = $Margin/VBox/BodyRow/BrowserPanel/Margin/VBox/CategoryRow/CategoryOption
@onready var _subgroup_option: OptionButton = $Margin/VBox/BodyRow/BrowserPanel/Margin/VBox/SubgroupRow/SubgroupOption
@onready var _search_input: LineEdit = $Margin/VBox/BodyRow/BrowserPanel/Margin/VBox/SearchInput
@onready var _clip_list: ItemList = $Margin/VBox/BodyRow/BrowserPanel/Margin/VBox/ClipList

@onready var _now_playing_label: Label = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/NowPlayingLabel
@onready var _meta_label: Label = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/MetaLabel
@onready var _progress_bar: ProgressBar = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/ProgressBar
@onready var _btn_play: Button = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/TransportRow/BtnPlay
@onready var _btn_stop: Button = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/TransportRow/BtnStop
@onready var _chk_loop: CheckBox = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/ToggleRow/ChkLoop
@onready var _chk_random_pitch: CheckBox = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/ToggleRow/ChkRandomPitch
@onready var _pitch_value_label: Label = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/PitchRow/PitchValue
@onready var _pitch_slider: HSlider = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/PitchRow/PitchSlider
@onready var _vol_value_label: Label = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/VolRow/VolValue
@onready var _vol_slider: HSlider = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/VolRow/VolSlider
@onready var _bus_option: OptionButton = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/BusRow/BusOption

@onready var _ambience_option: OptionButton = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/AmbienceRow/AmbienceOption
@onready var _btn_ambience_toggle: Button = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/AmbienceRow/BtnAmbienceToggle
@onready var _music_option: OptionButton = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/MusicRow/MusicOption
@onready var _btn_music_toggle: Button = $Margin/VBox/BodyRow/AuditionPanel/Margin/VBox/MusicRow/BtnMusicToggle

@onready var _mixer_vbox: VBoxContainer = $Margin/VBox/BodyRow/MixerPanel/Margin/VBox/MixerScroll/MixerVBox
@onready var _btn_reset_buses: Button = $Margin/VBox/BodyRow/MixerPanel/Margin/VBox/BtnResetBuses

var _sfx_player: AudioStreamPlayer = null
var _ambience_player: AudioStreamPlayer = null
var _music_player: AudioStreamPlayer = null

var _all_clips: Array[Dictionary] = []
var _filtered_clips: Array[Dictionary] = []
var _ambience_paths: Array[String] = []
var _music_paths: Array[String] = []
var _selected_clip_index: int = -1
var _current_clip_length: float = 0.0

var _selected_category: String = "All"
var _selected_subgroup: String = "All"
var _search_query: String = ""

var _initial_bus_state: Array[Dictionary] = []
var _bus_controls: Array[Dictionary] = []


func _ready() -> void:
	_style_panels()
	_setup_players()
	_capture_initial_bus_state()
	_populate_bus_override_option()
	_build_bus_mixer_ui()
	_wire_ui_signals()
	rescan_audio()


func _exit_tree() -> void:
	stop_all()
	reset_buses()


func _process(_delta: float) -> void:
	if _sfx_player != null and _sfx_player.playing and _current_clip_length > 0.001:
		var pos := _sfx_player.get_playback_position()
		_progress_bar.value = clampf(fmod(pos, _current_clip_length) / _current_clip_length * 100.0, 0.0, 100.0)
	elif _progress_bar != null and (_sfx_player == null or not _sfx_player.playing):
		_progress_bar.value = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _search_input != null and _search_input.has_focus():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		match key_ev.keycode:
			KEY_SPACE:
				if _selected_clip_index >= 0:
					play_clip_by_index(_selected_clip_index)
					get_viewport().set_input_as_handled()
			KEY_UP:
				if not _filtered_clips.is_empty():
					var next_idx := posmod(_selected_clip_index - 1, _filtered_clips.size())
					_select_and_play(next_idx)
					get_viewport().set_input_as_handled()
			KEY_DOWN:
				if not _filtered_clips.is_empty():
					var next_idx := posmod(_selected_clip_index + 1, _filtered_clips.size())
					_select_and_play(next_idx)
					get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				stop_all()
				get_viewport().set_input_as_handled()


func _style_panels() -> void:
	var panel_style := UITokens.make_panel_style(Color(0.11, 0.12, 0.11, 0.96), UITokens.ACCENT_BRASS, 2, 6, 12, 12)
	_browser_panel.add_theme_stylebox_override("panel", panel_style)
	_audition_panel.add_theme_stylebox_override("panel", panel_style)
	_mixer_panel.add_theme_stylebox_override("panel", panel_style)


func _setup_players() -> void:
	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.name = "AuditionPlayer"
	add_child(_sfx_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbienceBedPlayer"
	_ambience_player.bus = _safe_bus(&"Ambience")
	_ambience_player.volume_db = -4.0
	_ambience_player.finished.connect(func() -> void:
		if _ambience_player.stream != null and _btn_ambience_toggle.button_pressed and is_inside_tree():
			_ambience_player.play())
	add_child(_ambience_player)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicBedPlayer"
	_music_player.bus = _safe_bus(&"Music")
	_music_player.volume_db = -8.0
	_music_player.finished.connect(func() -> void:
		if _music_player.stream != null and _btn_music_toggle.button_pressed and is_inside_tree():
			_music_player.play())
	add_child(_music_player)


func _wire_ui_signals() -> void:
	_btn_rescan.pressed.connect(rescan_audio)
	_btn_stop_all.pressed.connect(stop_all)
	_btn_main_menu.pressed.connect(return_to_main_menu)

	_category_option.item_selected.connect(func(idx: int) -> void:
		_selected_category = _category_option.get_item_text(idx)
		_selected_subgroup = "All"
		_populate_subgroup_options()
		_apply_filter())
	_subgroup_option.item_selected.connect(func(idx: int) -> void:
		_selected_subgroup = _subgroup_option.get_item_text(idx)
		_apply_filter())
	_search_input.text_changed.connect(func(new_text: String) -> void:
		_search_query = new_text.strip_edges().to_lower()
		_apply_filter())
	_clip_list.item_selected.connect(func(idx: int) -> void:
		play_clip_by_index(idx))
	_clip_list.item_activated.connect(func(idx: int) -> void:
		play_clip_by_index(idx))

	_btn_play.pressed.connect(func() -> void:
		if _selected_clip_index >= 0:
			play_clip_by_index(_selected_clip_index)
		elif not _filtered_clips.is_empty():
			_select_and_play(0))
	_btn_stop.pressed.connect(func() -> void:
		if _sfx_player != null:
			_sfx_player.stop())
	_pitch_slider.value_changed.connect(func(val: float) -> void:
		_pitch_value_label.text = "%.2fx" % val
		if _sfx_player != null and _sfx_player.playing and not _chk_random_pitch.button_pressed:
			_sfx_player.pitch_scale = val)
	_vol_slider.value_changed.connect(func(val: float) -> void:
		_vol_value_label.text = "%+.1f dB" % val
		if _sfx_player != null:
			_sfx_player.volume_db = val)
	_btn_ambience_toggle.toggled.connect(_on_ambience_toggled)
	_btn_music_toggle.toggled.connect(_on_music_toggled)
	_ambience_option.item_selected.connect(func(_idx: int) -> void:
		if _btn_ambience_toggle.button_pressed:
			_start_selected_ambience())
	_music_option.item_selected.connect(func(_idx: int) -> void:
		if _btn_music_toggle.button_pressed:
			_start_selected_music())
	_btn_reset_buses.pressed.connect(reset_buses)


func rescan_audio() -> void:
	_all_clips.clear()
	_ambience_paths.clear()
	_music_paths.clear()

	var seen: Dictionary = {}
	_scan_dir_recursive(AUDIO_ROOT, seen)
	_all_clips.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["path"]) < String(b["path"]))

	for clip in _all_clips:
		if clip["category"] == "ambience":
			_ambience_paths.append(String(clip["path"]))
		elif clip["category"] == "music":
			_music_paths.append(String(clip["path"]))

	_populate_category_options()
	_populate_subgroup_options()
	_populate_bed_options()
	_apply_filter()


func _scan_dir_recursive(dir_path: String, seen: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var full_path := dir_path.path_join(entry)
			if dir.current_is_dir():
				_scan_dir_recursive(full_path, seen)
			else:
				var wav_path := ""
				if entry.ends_with(".wav"):
					wav_path = full_path
				elif entry.ends_with(".wav.import"):
					wav_path = full_path.substr(0, full_path.length() - 7)
				if not wav_path.is_empty() and not seen.has(wav_path):
					seen[wav_path] = true
					_all_clips.append(_build_clip_record(wav_path))
		entry = dir.get_next()
	dir.list_dir_end()


func _build_clip_record(wav_path: String) -> Dictionary:
	var rel := wav_path.replace(AUDIO_ROOT + "/", "")
	var parts := rel.split("/")
	var category := parts[0] if parts.size() >= 2 else "root"
	var subgroup := category
	if parts.size() >= 3:
		subgroup = "%s/%s" % [parts[0], parts[1]]
	var file_name := parts[parts.size() - 1]
	var lower_name := file_name.to_lower()
	var default_loop := category == "ambience" or category == "music" or lower_name.contains("_loop")
	return {
		"path": wav_path,
		"name": file_name,
		"category": category,
		"subgroup": subgroup,
		"default_bus": _infer_default_bus(category, lower_name),
		"default_loop": default_loop,
	}


func _infer_default_bus(category: String, lower_name: String) -> StringName:
	match category:
		"music":
			return &"Music"
		"ambience":
			return &"Ambience"
		"ui":
			return &"UI"
		"shared":
			if lower_name.contains("impact") or lower_name.contains("death") or lower_name.contains("shatter") or lower_name.contains("deflect") or lower_name.contains("hitstop"):
				return &"Impacts"
			return &"SFX"
		_:
			if lower_name.contains("footstep") or lower_name.contains("creak"):
				return &"Foley"
			return &"SFX"


func get_total_clip_count() -> int:
	return _all_clips.size()


func get_filtered_clip_count() -> int:
	return _filtered_clips.size()


func set_filter(category: String = "All", subgroup: String = "All", search_text: String = "") -> void:
	_selected_category = category
	_selected_subgroup = subgroup
	_search_query = search_text.strip_edges().to_lower()

	_select_option_by_text(_category_option, _selected_category)
	_populate_subgroup_options()
	_select_option_by_text(_subgroup_option, _selected_subgroup)
	if _search_input != null and _search_input.text != search_text:
		_search_input.text = search_text
	_apply_filter()


func play_clip_by_index(index: int, force_loop: int = -1) -> bool:
	if index < 0 or index >= _filtered_clips.size() or _sfx_player == null:
		return false
	_selected_clip_index = index
	var clip := _filtered_clips[index]
	var path := String(clip["path"])
	if not ResourceLoader.exists(path):
		return false
	var loaded := load(path) as AudioStream
	if loaded == null:
		return false

	var stream := loaded.duplicate() as AudioStream
	var should_loop := bool(clip["default_loop"]) if force_loop < 0 else (force_loop == 1)
	if force_loop < 0:
		_chk_loop.set_pressed_no_signal(should_loop)
	else:
		_chk_loop.set_pressed_no_signal(should_loop)

	_configure_wav_loop(stream, should_loop)

	var bus_name := _get_selected_bus(clip["default_bus"] as StringName)
	var pitch := randf_range(0.93, 1.07) if _chk_random_pitch.button_pressed else float(_pitch_slider.value)

	_sfx_player.stop()
	_sfx_player.stream = stream
	_sfx_player.bus = _safe_bus(bus_name)
	_sfx_player.volume_db = float(_vol_slider.value)
	_sfx_player.pitch_scale = pitch
	_sfx_player.play()

	_current_clip_length = maxf(stream.get_length(), 0.0)
	_update_now_playing_ui(clip, stream, bus_name, pitch)
	return true


func play_ambience_bed(path: String) -> bool:
	if _ambience_player == null or not ResourceLoader.exists(path):
		return false
	var loaded := load(path) as AudioStream
	if loaded == null:
		return false
	var stream := loaded.duplicate() as AudioStream
	_configure_wav_loop(stream, true)
	_ambience_player.stream = stream
	_ambience_player.bus = _safe_bus(&"Ambience")
	_ambience_player.play()
	_btn_ambience_toggle.set_pressed_no_signal(true)
	_btn_ambience_toggle.text = "Stop"
	return true


func play_music_bed(path: String) -> bool:
	if _music_player == null or not ResourceLoader.exists(path):
		return false
	var loaded := load(path) as AudioStream
	if loaded == null:
		return false
	var stream := loaded.duplicate() as AudioStream
	_configure_wav_loop(stream, true)
	_music_player.stream = stream
	_music_player.bus = _safe_bus(&"Music")
	_music_player.play()
	_btn_music_toggle.set_pressed_no_signal(true)
	_btn_music_toggle.text = "Stop"
	return true


func stop_all() -> void:
	if _sfx_player != null:
		_sfx_player.stop()
	if _ambience_player != null:
		_ambience_player.stop()
	if _music_player != null:
		_music_player.stop()
	if _btn_ambience_toggle != null:
		_btn_ambience_toggle.set_pressed_no_signal(false)
		_btn_ambience_toggle.text = "Play"
	if _btn_music_toggle != null:
		_btn_music_toggle.set_pressed_no_signal(false)
		_btn_music_toggle.text = "Play"


func reset_buses() -> void:
	for i in range(mini(_initial_bus_state.size(), AudioServer.bus_count)):
		var state := _initial_bus_state[i]
		var vol := float(state["volume_db"])
		var muted := bool(state["mute"])
		AudioServer.set_bus_volume_db(i, vol)
		AudioServer.set_bus_mute(i, muted)
		if i < _bus_controls.size():
			var ctrl := _bus_controls[i]
			(ctrl["slider"] as HSlider).set_value_no_signal(vol)
			(ctrl["vol_label"] as Label).text = "%+.1f dB" % vol
			var mute_btn := ctrl["mute_btn"] as Button
			mute_btn.set_pressed_no_signal(muted)
			mute_btn.text = "MUTED" if muted else "Mute"


func return_to_main_menu() -> void:
	stop_all()
	reset_buses()
	if get_tree() == null:
		return
	var perf := get_tree().root.get_node_or_null("PerformanceDirector")
	if perf != null and perf.has_method(&"change_scene"):
		perf.call(&"change_scene", MAIN_MENU_SCENE)
	else:
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func _select_and_play(idx: int) -> void:
	if idx < 0 or idx >= _filtered_clips.size():
		return
	_clip_list.select(idx)
	_clip_list.ensure_current_is_visible()
	play_clip_by_index(idx)


func _populate_category_options() -> void:
	_category_option.clear()
	_category_option.add_item("All")
	var cats: Array[String] = []
	for clip in _all_clips:
		var c := String(clip["category"])
		if not cats.has(c):
			cats.append(c)
	cats.sort()
	for c in cats:
		_category_option.add_item(c)
	_select_option_by_text(_category_option, _selected_category)


func _populate_subgroup_options() -> void:
	_subgroup_option.clear()
	_subgroup_option.add_item("All")
	var subs: Array[String] = []
	for clip in _all_clips:
		if _selected_category != "All" and String(clip["category"]) != _selected_category:
			continue
		var s := String(clip["subgroup"])
		if not subs.has(s):
			subs.append(s)
	subs.sort()
	for s in subs:
		_subgroup_option.add_item(s)
	_select_option_by_text(_subgroup_option, _selected_subgroup)


func _populate_bed_options() -> void:
	_ambience_option.clear()
	for p in _ambience_paths:
		_ambience_option.add_item(p.get_file())
	_btn_ambience_toggle.disabled = _ambience_paths.is_empty()

	_music_option.clear()
	for p in _music_paths:
		_music_option.add_item(p.get_file())
	_btn_music_toggle.disabled = _music_paths.is_empty()


func _populate_bus_override_option() -> void:
	_bus_option.clear()
	_bus_option.add_item("Auto")
	for i in range(AudioServer.bus_count):
		_bus_option.add_item(AudioServer.get_bus_name(i))
	_bus_option.select(0)


func _apply_filter() -> void:
	_filtered_clips.clear()
	_clip_list.clear()
	for clip in _all_clips:
		if _selected_category != "All" and String(clip["category"]) != _selected_category:
			continue
		if _selected_subgroup != "All" and String(clip["subgroup"]) != _selected_subgroup:
			continue
		if not _search_query.is_empty():
			var hay := (String(clip["name"]) + " " + String(clip["subgroup"])).to_lower()
			if not hay.contains(_search_query):
				continue
		_filtered_clips.append(clip)
		var tag := " [LOOP]" if bool(clip["default_loop"]) else ""
		_clip_list.add_item("%s/%s%s" % [String(clip["subgroup"]), String(clip["name"]), tag])

	_count_label.text = "Showing %d / %d clips" % [_filtered_clips.size(), _all_clips.size()]
	if _filtered_clips.is_empty():
		_selected_clip_index = -1
	else:
		_selected_clip_index = clampi(_selected_clip_index, 0, _filtered_clips.size() - 1)


func _update_now_playing_ui(clip: Dictionary, stream: AudioStream, bus_name: StringName, pitch: float) -> void:
	_now_playing_label.text = String(clip["name"])
	var length_s := stream.get_length()
	var details := "Path: %s\nDuration: %.2fs  ·  Bus: %s  ·  Pitch: %.2fx" % [
		String(clip["path"]),
		length_s,
		String(bus_name),
		pitch,
	]
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		var ch := "Stereo" if wav.stereo else "Mono"
		details += "\nFormat: %s · %d Hz · Loop: %s" % [
			ch,
			wav.mix_rate,
			"ON" if wav.loop_mode == AudioStreamWAV.LOOP_FORWARD else "OFF",
		]
	_meta_label.text = details


func _on_ambience_toggled(pressed: bool) -> void:
	if pressed:
		_start_selected_ambience()
	else:
		if _ambience_player != null:
			_ambience_player.stop()
		_btn_ambience_toggle.text = "Play"


func _start_selected_ambience() -> void:
	var idx := _ambience_option.selected
	if idx >= 0 and idx < _ambience_paths.size():
		play_ambience_bed(_ambience_paths[idx])


func _on_music_toggled(pressed: bool) -> void:
	if pressed:
		_start_selected_music()
	else:
		if _music_player != null:
			_music_player.stop()
		_btn_music_toggle.text = "Play"


func _start_selected_music() -> void:
	var idx := _music_option.selected
	if idx >= 0 and idx < _music_paths.size():
		play_music_bed(_music_paths[idx])


func _capture_initial_bus_state() -> void:
	_initial_bus_state.clear()
	for i in range(AudioServer.bus_count):
		_initial_bus_state.append({
			"name": AudioServer.get_bus_name(i),
			"volume_db": AudioServer.get_bus_volume_db(i),
			"mute": AudioServer.is_bus_mute(i),
		})


func _build_bus_mixer_ui() -> void:
	for child in _mixer_vbox.get_children():
		child.queue_free()
	_bus_controls.clear()

	for i in range(AudioServer.bus_count):
		var bus_name := AudioServer.get_bus_name(i)
		var vol := AudioServer.get_bus_volume_db(i)
		var muted := AudioServer.is_bus_mute(i)

		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 3)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)

		var name_lbl := Label.new()
		name_lbl.text = bus_name
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 14)

		var vol_lbl := Label.new()
		vol_lbl.text = "%+.1f dB" % vol
		vol_lbl.custom_minimum_size = Vector2(68, 0)
		vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		vol_lbl.add_theme_font_size_override("font_size", 13)

		var mute_btn := Button.new()
		mute_btn.toggle_mode = true
		mute_btn.button_pressed = muted
		mute_btn.text = "MUTED" if muted else "Mute"
		mute_btn.custom_minimum_size = Vector2(64, 28)

		top.add_child(name_lbl)
		top.add_child(vol_lbl)
		top.add_child(mute_btn)

		var slider := HSlider.new()
		slider.min_value = -36.0
		slider.max_value = 6.0
		slider.step = 0.5
		slider.value = vol

		var bus_idx := i
		slider.value_changed.connect(func(v: float) -> void:
			AudioServer.set_bus_volume_db(bus_idx, v)
			vol_lbl.text = "%+.1f dB" % v)
		mute_btn.toggled.connect(func(m: bool) -> void:
			AudioServer.set_bus_mute(bus_idx, m)
			mute_btn.text = "MUTED" if m else "Mute")

		row.add_child(top)
		row.add_child(slider)
		_mixer_vbox.add_child(row)

		_bus_controls.append({
			"slider": slider,
			"vol_label": vol_lbl,
			"mute_btn": mute_btn,
		})


func _get_selected_bus(default_bus: StringName) -> StringName:
	if _bus_option == null or _bus_option.selected <= 0:
		return default_bus
	return StringName(_bus_option.get_item_text(_bus_option.selected))


func _safe_bus(bus_name: StringName) -> StringName:
	return bus_name if AudioServer.get_bus_index(bus_name) >= 0 else &"Master"


func _configure_wav_loop(stream: AudioStream, enable_loop: bool) -> void:
	if not (stream is AudioStreamWAV):
		return
	var wav := stream as AudioStreamWAV
	if enable_loop:
		var total_samples := int(round(wav.get_length() * float(wav.mix_rate)))
		if total_samples > 0:
			wav.loop_begin = 0
			if wav.loop_end <= wav.loop_begin:
				wav.loop_end = total_samples
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED


func _select_option_by_text(option: OptionButton, target: String) -> void:
	if option == null:
		return
	for i in range(option.item_count):
		if option.get_item_text(i) == target:
			option.select(i)
			return
	if option.item_count > 0:
		option.select(0)
