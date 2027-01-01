class_name CollectorDeathState
extends CollectorState
## The end of the hunt: it fights its own body, falls, bursts, and the sprout it carried for so long is free.

const FALL := 1.5
const LIE := 0.35


func _begin(_context: Dictionary) -> void:
	collector.movement.halt_immediately()
	play(&"Death", 0.06)
	var end := collector.create_tween()
	for i in 6:
		end.tween_callback(func() -> void:
			collector.hit_flash.trigger_flash()
			SharedFx.burst(host(), collector.global_position + Vector3(randf_range(-0.6, 0.6), randf_range(1.0, 2.6), randf_range(-0.6, 0.6)), SharedFx.SPARK, CollectorEnemy.COLOR_SPARK, 8, 7.0, 0.4, 0.28, 9.0))
		end.tween_interval(FALL / 6.0)
	end.tween_interval(LIE)
	end.tween_callback(_burst)
	end.tween_interval(0.1)
	end.tween_callback(collector.queue_free)


func _burst() -> void:
	var at := collector.global_position
	collector.rig.shed(&"Saw")
	collector.rig.shed(&"Cage")
	collector.model_root.visible = false
	collector.shake(0.8)
	SharedFx.shockwave(host(), at + Vector3.UP * 0.08, 4.5, Color("#8CFFB0"), 0.5)
	SharedFx.burst(host(), at + Vector3.UP * 1.0, SharedFx.SPARK, Color("#FFD9A0"), 30, 11.0, 0.6, 0.36, 9.0)
	SharedFx.burst(host(), at + Vector3.UP * 0.8, SharedFx.SHARD, Color("#59646B"), 24, 9.0, 0.9, 0.45, 14.0)
	SharedFx.burst(host(), at + Vector3.UP * 1.0, SharedFx.PUFF, Color(0.1, 0.09, 0.09, 0.85), 16, 4.0, 1.2, 1.3, -1.0)
	SharedFx.burst(host(), at + Vector3.UP * 1.2, SharedFx.PETAL, CollectorEnemy.COLOR_SAP, 24, 6.0, 1.4, 0.4, 2.0)
	SharedFx.column(host(), at, 0.9, 1.3, 5.0, Color(0.55, 1.0, 0.7, 0.8), 0.6, 1.2)
