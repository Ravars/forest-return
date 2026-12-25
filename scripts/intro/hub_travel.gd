class_name HubTravel
extends Node
## The way down to the Mother Tree. Loads the hub while the pipe is on the screen, so nobody sees a loading screen.

var _asked: bool = false
var _hub: PackedScene = null


func prepare() -> void:
	if not _asked and DisplayServer.get_name() != "headless":
		_asked = ResourceLoader.load_threaded_request(IntroState.HUB, "PackedScene") == OK


## Call every frame until it is true.
func is_ready() -> bool:
	if _hub != null or not _asked:
		return true
	match ResourceLoader.load_threaded_get_status(IntroState.HUB):
		ResourceLoader.THREAD_LOAD_LOADED:
			_hub = ResourceLoader.load_threaded_get(IntroState.HUB) as PackedScene
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
		_:
			_asked = false
	return true


## `body` falls down the pipe until the hub is ready.
func fall(pipe: IntroPipe, curtain: IntroCurtain, body: Node3D, rust: float, roots: float) -> void:
	pipe.start(body)
	curtain.fade(0.0, 0.5)
	await _wait(rust)
	pipe.overgrown = true
	await _wait(roots)
	while not is_ready():
		await get_tree().process_frame
	await curtain.fade(1.0, 0.7)


func go(arrival: IntroState.Arrival) -> void:
	IntroState.arriving = arrival
	PlayerForms.story_locks = true
	Engine.time_scale = 1.0
	var director := get_tree().root.get_node(^"PerformanceDirector")
	if _hub != null:
		director.call(&"change_scene_quietly", _hub)
	else:
		director.call(&"change_scene", IntroState.HUB)


## Stops with the pause menu, and ends quietly with the scene.
func _wait(seconds: float) -> void:
	var tw := create_tween()
	tw.tween_interval(seconds)
	await tw.finished
