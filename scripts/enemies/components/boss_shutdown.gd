class_name BossShutdown
extends RefCounted
## How a boss falls once its plant has already been freed on an earlier run: no flowers, the machine just dies.
## It slumps, blows its fuses one after the other and goes dark.

const DURATION := 2.6
const SFX_BANG := preload("res://assets/audio/shared/shared_maul_impact_heavy.wav")


## True the first time this boss is beaten. Ask before the story counts it.
static func is_first_victory(boss: Node) -> bool:
	return StoryState.count(StoryState.BOSS_BEATEN, StoryDirector.id_of(boss)) == 0


## `slump` plays once and stops at `hold_at` (0..1) of its length; the wreck keeps that pose.
static func play(boss: EnemyBase, slump: StringName, hold_at: float, height: float) -> void:
	boss.anim_controller.play_scaled_to_duration(slump, 1.4 / hold_at, 0.1, true)
	var tw := boss.create_tween()
	for i in 5:
		tw.tween_callback(_pop.bind(boss, height, 0.6 + 0.15 * i))
		tw.tween_interval(0.28 - 0.02 * i)
	tw.tween_callback(func() -> void:
		for node in boss.model_root.find_children("*", "AnimationPlayer", true, false):
			(node as AnimationPlayer).pause())
	tw.tween_interval(0.35)
	tw.tween_callback(_last_breath.bind(boss, height))


static func _pop(boss: EnemyBase, height: float, power: float) -> void:
	var host := boss.get_parent()
	var at := boss.global_position + Vector3(randf_range(-1.2, 1.2), randf_range(0.35, 0.9) * height, randf_range(-1.2, 1.2))
	SharedFx.burst(host, at, SharedFx.SPARK, Color("#FFD071"), int(16 * power), 9.0, 0.45, 0.32, 11.0)
	SharedFx.burst(host, at, SharedFx.PUFF, Color(0.16, 0.14, 0.13, 0.85), 5, 2.2, 1.0, 1.1, -1.2)
	_bang(boss, at, 1.2 + 0.2 * power, -8.0)


static func _last_breath(boss: EnemyBase, height: float) -> void:
	var host := boss.get_parent()
	var ground := boss.global_position + Vector3.UP * 0.1
	SharedFx.shockwave(host, ground, 7.0, Color("#FF9E2C"), 0.6, 0.2)
	SharedFx.dust_ring(host, ground, 2.4, Color(0.5, 0.46, 0.4, 0.8), 18, 4.5, 1.3, 0.9)
	SharedFx.burst(host, ground + Vector3.UP * height * 0.5, SharedFx.SHARD, Color("#8A6A50"), 20, 8.0, 0.9, 0.34, 15.0)
	SharedFx.burst(host, ground + Vector3.UP * height * 0.7, SharedFx.PUFF, Color(0.2, 0.18, 0.17, 0.7), 12, 1.6, 2.4, 1.6, -1.0)
	_bang(boss, ground, 0.7, -1.0)
	var camera := boss.get_tree().get_first_node_in_group(&"main_camera") as IsometricFollowCamera
	if camera != null:
		camera.add_trauma(0.7)


static func _bang(boss: EnemyBase, at: Vector3, pitch: float, volume_db: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = SFX_BANG
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.bus = &"Impacts"
	boss.add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()
