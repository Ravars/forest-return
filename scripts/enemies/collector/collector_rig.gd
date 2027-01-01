class_name CollectorRig
extends Node
## What the Collector looks like beyond its clips: the pieces it has lost, the sap it carries, and parts that come off.

## Lost with each meeting, in order.
const LOST: Array[Array] = [[&"Coat"], [&"Claw", &"Hook"], [&"Hat"]]
## The bone a loose piece hangs on.
const BONES := {&"Coat": &"Chest", &"Claw": &"ArmB.R", &"Hook": &"Hook", &"Hat": &"Hat", &"Saw": &"Saw", &"Cage": &"Cage"}
const SAP_GLOW := 1.3

var _enemy: CollectorEnemy = null
var _skeleton: Skeleton3D = null
var _sap: StandardMaterial3D = null


func setup(enemy: CollectorEnemy) -> void:
	_enemy = enemy
	_skeleton = enemy.model_root.find_children("*", "Skeleton3D", true, false)[0]
	for i in LOST.size():
		for id: StringName in LOST[i]:
			part(id).visible = i >= enemy.stage
	part(&"Stump").visible = enemy.stage >= 2
	var glow := part(&"SapGlow")
	_sap = glow.mesh.surface_get_material(0).duplicate()
	glow.set_surface_override_material(0, _sap)
	if enemy.stage >= 2:
		_add_smoke(&"ArmA.R")
	if enemy.stage >= 3:
		_add_smoke(&"Head")


func part(id: StringName) -> MeshInstance3D:
	return _skeleton.find_child("Collector_%s" % id, true, false) as MeshInstance3D


## Godot turns the dots of bone names into underscores.
func _bone(id: StringName) -> int:
	var index := _skeleton.find_bone(id)
	return index if index >= 0 else _skeleton.find_bone(String(id).replace(".", "_"))


func bone_position(id: StringName) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_bone(id)).origin


## Moves a rest-pose mesh so that the bone's joint is at the origin and the bone points up.
func from_rest(id: StringName) -> Transform3D:
	return _skeleton.get_bone_global_rest(_bone(id)).affine_inverse()


## 1 is the usual glow of the sap lines.
func set_sap(power: float) -> void:
	_sap.emission_energy_multiplier = SAP_GLOW * power


func _add_smoke(at: StringName) -> void:
	var holder := BoneAttachment3D.new()
	_skeleton.add_child(holder)
	holder.bone_name = _skeleton.get_bone_name(_bone(at))
	var smoke := SharedFx.make_particles(SharedFx.PUFF, Color(0.12, 0.11, 0.11, 0.6), 9, 1.3, 1.1, 0.5, -1.5)
	smoke.local_coords = false
	holder.add_child(smoke)
	smoke.one_shot = false
	smoke.emitting = true


## Tears a part off and throws it on the floor.
func shed(id: StringName) -> void:
	var source := part(id)
	if not source.visible:
		return
	source.visible = false
	var bone := _bone(BONES[id])
	var loose := Node3D.new()
	_enemy.get_parent().add_child(loose)
	var posed := _skeleton.global_transform * _skeleton.get_bone_global_pose(bone) * from_rest(BONES[id])
	var middle := source.mesh.get_aabb().get_center()
	loose.global_transform = Transform3D(posed.basis, posed * middle)
	var copy := MeshInstance3D.new()
	copy.mesh = source.mesh
	copy.position = -middle
	loose.add_child(copy)
	var out := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(1.4, 2.8)
	var from := loose.global_position
	var turned := loose.basis
	var floor_y := _enemy.global_position.y + 0.25
	var axis := Vector3(randf_range(-1.0, 1.0), randf_range(-0.4, 0.4), randf_range(-1.0, 1.0)).normalized()
	var turn := randf_range(2.5, 5.0)
	var fall := loose.create_tween()
	fall.tween_method(func(t: float) -> void:
		loose.global_position = Vector3(from.x + out.x * t, lerpf(from.y, floor_y, t * t) + sin(t * PI) * 0.9, from.z + out.z * t)
		loose.basis = Basis(axis, turn * t) * turned, 0.0, 1.0, 0.6)
	fall.tween_interval(5.0)
	fall.tween_property(loose, ^"scale", Vector3.ONE * 0.01, 0.4)
	fall.tween_callback(loose.queue_free)
