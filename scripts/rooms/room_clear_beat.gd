class_name RoomClearBeat
extends Node
## The breath after the last enemy of a room falls: time drops to a quarter and eases back over about a second.
## Runs on real time, so the slowdown it causes does not stretch it.

const KEY := &"room_clear"
## Above the perfect dodge (10), below hit-stop (20): the killing blow still freezes first.
const PRIORITY := 15
const SLOWEST := 0.22
const HOLD := 0.45
const DURATION := 1.35
const SFX_CLEAR := preload("res://assets/audio/player/tank/tank_heavy_charge_ready.wav")

var _started_msec: int = 0


## Tests count frames, so a headless run keeps full speed unless `force` is set.
static func play(host: Node, force: bool = false) -> RoomClearBeat:
	if host == null or not host.is_inside_tree() or (DisplayServer.get_name() == "headless" and not force):
		return null
	var beat := RoomClearBeat.new()
	beat.name = "RoomClearBeat"
	beat.process_mode = Node.PROCESS_MODE_ALWAYS
	host.add_child(beat)
	return beat


static func scale_at(seconds: float) -> float:
	return lerpf(SLOWEST, 1.0, smoothstep(HOLD, DURATION, seconds))


func _ready() -> void:
	_started_msec = Time.get_ticks_msec()
	TimeScaleCoordinator.request(KEY, SLOWEST, PRIORITY)
	var chime := AudioStreamPlayer.new()
	chime.stream = SFX_CLEAR
	chime.pitch_scale = 0.8
	chime.volume_db = -3.0
	chime.bus = &"SFX"
	add_child(chime)
	chime.play()
	var camera := get_tree().get_first_node_in_group(&"main_camera") as IsometricFollowCamera
	if camera != null:
		camera.fov_kick(-4.0)
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as PlayerBase
		if player != null and not player.health.is_dead:
			SharedFx.shockwave(player.get_parent(), player.global_position + Vector3.UP * 0.07, 4.5, UITokens.ACCENT_VITAL_HP, 0.45, 0.12)


func _process(_delta: float) -> void:
	var seconds := (Time.get_ticks_msec() - _started_msec) / 1000.0
	if seconds >= DURATION:
		TimeScaleCoordinator.release(KEY)
		set_process(false)
		get_tree().create_timer(1.0, true, false, true).timeout.connect(queue_free)
		return
	TimeScaleCoordinator.request(KEY, scale_at(seconds), PRIORITY)


func _exit_tree() -> void:
	TimeScaleCoordinator.release(KEY)
