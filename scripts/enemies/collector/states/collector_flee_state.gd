class_name CollectorFleeState
extends CollectorState
## Beaten, but not finished: it drops to its knees, loses a piece, and a cable pulls it out through the ceiling.

const KNEEL := 1.1
const RISE := 1.1
const HEIGHT := 16.0


func _begin(_context: Dictionary) -> void:
	collector.movement.halt_immediately()
	collector.movement.set_use_gravity(false)
	play(&"Kneel", 0.06)
	for id: StringName in CollectorRig.LOST[collector.stage]:
		collector.rig.shed(id)
	collector.shake(0.45)
	SharedFx.burst(host(), collector.global_position + Vector3.UP * 2.0, SharedFx.SPARK, CollectorEnemy.COLOR_SPARK, 22, 9.0, 0.5, 0.32, 9.0)
	SharedFx.burst(host(), collector.global_position + Vector3.UP * 1.6, SharedFx.PUFF, Color(0.1, 0.09, 0.09, 0.85), 12, 3.0, 1.0, 1.0, -1.0)
	var cable := MeshInstance3D.new()
	var rope := CylinderMesh.new()
	rope.top_radius = 0.05
	rope.bottom_radius = 0.05
	rope.height = HEIGHT
	cable.mesh = rope
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#2B2320")
	cable.material_override = paint
	collector.add_child(cable)
	# Hooks into its back, by the cage.
	var hooked := Vector3(0.0, 2.9 + HEIGHT * 0.5, 0.55)
	cable.position = hooked + Vector3.UP * HEIGHT
	var leave := collector.create_tween()
	leave.tween_property(cable, ^"position", hooked, KNEEL * 0.4).set_delay(KNEEL * 0.6)
	leave.tween_callback(func() -> void: play(&"Hang", 0.25))
	leave.tween_property(collector, ^"global_position:y", collector.global_position.y + HEIGHT, RISE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	leave.tween_callback(collector.queue_free)
