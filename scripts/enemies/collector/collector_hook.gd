class_name CollectorHook
extends MagneticChainHook
## The Collector's own claw on the Magnet-Wench's chain.

const CLAW_SCALE := 1.3


static func throw_at(collector: CollectorEnemy, direction: Vector3, p_speed: float, reach: float, p_damage: float) -> CollectorHook:
	var hook := CollectorHook.new()
	var from := collector.get_chain_anchor()
	from.y = collector.global_position.y + 1.15
	hook.origin_pos = from
	hook.travel_dir = direction
	hook.speed = p_speed
	hook.max_range = reach
	hook.damage = p_damage
	hook.source_enemy = collector
	hook.position = from
	collector.get_parent().add_child(hook)
	hook.global_position = from
	return hook


func _build_look() -> void:
	super._build_look()
	_rig.get_child(0).visible = false
	var rig := (source_enemy as CollectorEnemy).rig
	var claw := MeshInstance3D.new()
	claw.mesh = rig.part(&"Hook").mesh
	# The bone points up in `from_rest`; here the claw flies along +Z.
	claw.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * CLAW_SCALE), Vector3(0.0, 0.0, -0.3)) * rig.from_rest(&"Hook")
	_rig.add_child(claw)
