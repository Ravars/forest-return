class_name RoomAudioDirector
extends Node
## Plays looping room ambience ("Ambience" bus) and music ("Music" bus)
## cleanly with proper AudioStreamWAV loop_end handling and seamless restart fallback.

@export var ambience_stream: AudioStream
@export var music_stream: AudioStream
@export var ambience_volume_db: float = -4.0
@export var music_volume_db: float = -8.0
@export var autoplay: bool = true

var _ambience_player: AudioStreamPlayer = null
var _music_player: AudioStreamPlayer = null
var _music_fading_out: bool = false


func _ready() -> void:
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	_ambience_player.bus = &"Ambience" if AudioServer.get_bus_index(&"Ambience") >= 0 else &"Master"
	_ambience_player.volume_db = ambience_volume_db
	_ambience_player.finished.connect(_on_ambience_finished)
	add_child(_ambience_player)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = &"Music" if AudioServer.get_bus_index(&"Music") >= 0 else &"Master"
	_music_player.volume_db = music_volume_db
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)

	if autoplay:
		play_ambience(ambience_stream)
		play_music(music_stream)


func play_ambience(stream: AudioStream) -> void:
	if stream == null or _ambience_player == null:
		return
	_ensure_loop(stream)
	if _ambience_player.stream == stream and _ambience_player.playing:
		return
	_ambience_player.stream = stream
	_ambience_player.volume_db = ambience_volume_db
	_ambience_player.play()


func play_music(stream: AudioStream) -> void:
	if stream == null or _music_player == null:
		return
	_music_fading_out = false
	_ensure_loop(stream)
	if _music_player.stream == stream and _music_player.playing:
		return
	_music_player.stream = stream
	_music_player.volume_db = music_volume_db
	_music_player.play()


func fade_out_music(duration: float = 0.8) -> void:
	if _music_player == null or not _music_player.playing:
		return
	_music_fading_out = true
	var t := create_tween()
	t.tween_property(_music_player, "volume_db", -42.0, duration)
	t.tween_callback(_music_player.stop)


func is_ambience_playing() -> bool:
	return _ambience_player != null and _ambience_player.playing


func is_music_playing() -> bool:
	return _music_player != null and _music_player.playing


func _on_ambience_finished() -> void:
	if _ambience_player != null and _ambience_player.stream != null and is_inside_tree():
		_ambience_player.play()


func _on_music_finished() -> void:
	if not _music_fading_out and _music_player != null and _music_player.stream != null and is_inside_tree():
		_music_player.play()


func _ensure_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		# CRITICAL: In Godot 4, setting loop_mode = LOOP_FORWARD while loop_end == 0
		# causes a 0-sample loop (total silence!). Always ensure loop_end covers the full clip.
		var total_samples := int(round(wav.get_length() * float(wav.mix_rate)))
		if total_samples > 0:
			wav.loop_begin = 0
			if wav.loop_end <= wav.loop_begin:
				wav.loop_end = total_samples
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
