class_name RoseAuraController
extends TankAuraController
## Living light on the Rose: pollen runs up the blade while charging, eyes and seams react to hits,
## and loose petals drift off them as they run.

const DRIFT_STATES: Array[StringName] = [&"Move_Run", &"Dash_RootStep", &"Heavy_ReleaseSlam", &"Special_RootSlam"]

var _drift: CPUParticles3D = null


func _init() -> void:
	tip_offset = Vector3(0.0, 0.0, 0.95) # The blade runs along the bone's glTF +Z.
	charge_color = RoseFx.POLLEN
	accent_color = RoseFx.PETAL
	step_color = RoseFx.PETAL


func setup(player: PlayerBase) -> void:
	super(player)
	_drift = CentipedeFx.make_particles(CentipedeFx.PETAL, RoseFx.PETAL, 10, 0.5, 1.0, 0.16, 0.9)
	_drift.explosiveness = 0.0
	_drift.local_coords = false
	_drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_drift.emission_sphere_radius = 0.35
	_drift.position = Vector3(0.0, 1.1, 0.1)
	add_child(_drift)


func _process(delta: float) -> void:
	super(delta)
	if _drift != null:
		_drift.emitting = _player.state_machine.get_current_state_name() in DRIFT_STATES
