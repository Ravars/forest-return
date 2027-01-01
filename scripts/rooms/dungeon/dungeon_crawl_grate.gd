class_name DungeonCrawlGrate
extends Node3D
## A rat tunnel between two places of a big room. Only the Sprout fits. The child marker "FarSide" is the other end.

signal blocked(player: PlayerBase)
signal crawled(player: PlayerBase)

const MODEL := preload("res://assets/environment/floor1/kit/F1H_Wall_RatCrawlGrate_2m.glb")
const SFX := preload("res://assets/audio/shared/shared_maul_impact_light.wav")
const COLOR := Color("#FFC04D")
const CRAWL_TIME := 0.55

var _ends: Array[DungeonPrompt] = []
var _crawling: Array[PlayerBase] = []


func _ready() -> void:
	var far := get_node(^"FarSide") as Node3D
	for end: Node3D in [self, far]:
		var model := MODEL.instantiate() as Node3D
		end.add_child(model)
		var light := OmniLight3D.new()
		light.position = Vector3(0.0, 1.2, 0.6)
		light.light_color = COLOR
		light.light_energy = 1.2
		light.omni_range = 4.0
		end.add_child(light)
		var prompt := DungeonPrompt.new()
		prompt.text = "CRAWL"
		prompt.label_height = 2.3
		prompt.position = Vector3(0.0, 0.0, 1.0)
		end.add_child(prompt)
		_ends.append(prompt)
	_ends[0].used.connect(crawl.bind(_ends[1]))
	_ends[1].used.connect(crawl.bind(_ends[0]))


func _exit_tree() -> void:
	# The room can go while somebody is inside.
	for player in _crawling:
		_climb_out(player)
	_crawling.clear()


func crawl(player: PlayerBase, to: DungeonPrompt) -> void:
	if _crawling.has(player):
		return
	if player.stats.form_id != PlayerForms.SPROUT:
		FloatingDamageNumber3D.spawn_text(self, player.global_position + Vector3.UP * 2.2, "ONLY THE SPROUT FITS", COLOR, 1.0)
		blocked.emit(player)
		return
	_crawling.append(player)
	_puff(player.global_position)
	player.visible = false
	player.velocity = Vector3.ZERO
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var move := create_tween()
	move.tween_property(player, ^"global_position", to.global_position + Vector3.UP * 0.05, CRAWL_TIME).set_trans(Tween.TRANS_SINE)
	await move.finished
	if not is_instance_valid(player):
		return
	_crawling.erase(player)
	_climb_out(player)
	_puff(player.global_position)
	crawled.emit(player)


func _climb_out(player: PlayerBase) -> void:
	if is_instance_valid(player):
		player.visible = true
		player.process_mode = Node.PROCESS_MODE_INHERIT


func _puff(at: Vector3) -> void:
	SharedFx.dust_ring(self, at + Vector3.UP * 0.1, 0.5, Color(0.55, 0.48, 0.40, 0.8), 8, 2.0)
	var sound := AudioStreamPlayer3D.new()
	sound.stream = SFX
	sound.pitch_scale = 1.5
	sound.volume_db = -6.0
	sound.bus = &"Impacts"
	add_child(sound)
	sound.global_position = at
	sound.play()
	sound.finished.connect(sound.queue_free)
