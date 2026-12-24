class_name JunkHermitEnemy
extends EnemyBase
## N15 — The Junk-Hermit (Floor 1 — Living Cover).
## A crab wearing a room prop. A closed shell takes the hits; knocked off, it flies the way it was hit
## and hurts the enemies there. The bare crab then runs for the next crate or barrel of the room.

signal shell_lost(flying: JunkHermitShell)
signal shell_worn(kind: Shell)
signal slammed(hit_player: bool)

enum Shell { NONE, CRATE, BARREL, LID }

const CRATE := preload("res://assets/environment/floor1/kit/F1P_ScrapCrate.glb")
const BARREL := preload("res://assets/environment/floor1/kit/F1P_OilBarrel.glb")

@export var hermit_data: JunkHermitData
## NONE = the next one of crate, barrel, lid in turn.
@export var starting_shell: Shell = Shell.NONE
@export var free_on_death: bool = false

@onready var ai: JunkHermitAIController = $JunkHermitAIController

var vfx: JunkHermitVfx = null
var shell: Shell = Shell.NONE
var shell_health: float = 0.0
## Shell tilted up or half on: hits reach the crab.
var is_open: bool = false
var _shell_nodes: Dictionary = {}
var _attach: BoneAttachment3D = null

static var _next_shell: int = 0


func _on_enemy_ready() -> void:
	if hermit_data == null:
		hermit_data = JunkHermitData.new()
	var skeleton := model_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_attach = BoneAttachment3D.new()
	_attach.bone_name = "Shell"
	skeleton.add_child(_attach)
	_shell_nodes[Shell.CRATE] = _hang_prop(CRATE)
	_shell_nodes[Shell.BARREL] = _hang_prop(BARREL)
	_shell_nodes[Shell.LID] = model_root.find_child("Hermit_Lid", true, false)
	ai.setup(self)
	vfx = JunkHermitVfx.new()
	vfx.name = "JunkHermitVfx"
	add_child(vfx)
	vfx.setup(self)
	var first := starting_shell
	if first == Shell.NONE:
		first = (1 + _next_shell % 3) as Shell
		_next_shell += 1
	wear(first)


func wear(kind: Shell) -> void:
	shell = kind
	match kind:
		Shell.CRATE: shell_health = hermit_data.crate_health
		Shell.BARREL: shell_health = hermit_data.barrel_health
		Shell.LID: shell_health = hermit_data.lid_health
	for key: Shell in _shell_nodes:
		(_shell_nodes[key] as Node3D).visible = key == kind
	if kind != Shell.NONE:
		shell_worn.emit(kind)


## Sends the shell flying along `direction`. `by` gets the credit for whatever it hits.
func lose_shell(direction: Vector3, by: Node) -> JunkHermitShell:
	if shell == Shell.NONE or get_parent() == null:
		return null
	var kind := shell
	wear(Shell.NONE)
	is_open = false
	var flying := JunkHermitShell.launch(self, kind, direction, by)
	emit_vfx_event(&"shell_off", {"kind": kind})
	shell_lost.emit(flying)
	return flying


func get_shell_node(kind: Shell) -> Node3D:
	return _shell_nodes[kind]


## Hurts players inside the ring. Returns true when one was hit.
func slam() -> bool:
	var hit_player := false
	for node in get_tree().get_nodes_in_group(&"player"):
		var player := node as Node3D
		var target := player.get_node_or_null(^"Hurtbox3D") as Hurtbox3D if player != null else null
		if target == null:
			continue
		var offset := player.global_position - global_position
		if absf(offset.y) > 1.5:
			continue
		offset.y = 0.0
		if offset.length() > hermit_data.slam_radius:
			continue
		var away := offset.normalized() if offset.length() > 0.05 else movement.get_forward()
		var hit := HitData.create(hermit_data.slam_damage, HitData.HitStrength.MID, 7.0, away, self, 20.0)
		hit.hit_position = player.global_position + Vector3(0.0, 0.8, 0.0)
		hit_player = target.receive_hit(hit) or hit_player
	emit_vfx_event(&"slam", {})
	slammed.emit(hit_player)
	return hit_player


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	if health.is_dead or shell == Shell.NONE or is_open:
		super._on_hurtbox_hit_received(hit_data)
		return
	hit_flash.trigger_flash()
	shell_health -= hit_data.damage
	if hit_data.is_heavy() or shell_health <= 0.0:
		_knock_off(hit_data)
		return
	emit_vfx_event(&"shell_dented", {"direction": hit_data.knockback_direction})
	_on_hurtbox_hit_deflected_vfx(hit_data)
	ai.notice_shell_hit()


func _handle_non_lethal_hit(hit_data: HitData) -> void:
	if shell != Shell.NONE:
		if hit_data.is_heavy():
			_knock_off(hit_data)
		return
	if state_machine.get_current_state_name() in [&"Naked_Run", &"Dig", &"Hit_React"]:
		state_machine.transition_to(&"Hit_React", {}, true)


func _knock_off(hit_data: HitData) -> void:
	var by: Node = hit_data.source if is_instance_valid(hit_data.source) else null
	lose_shell(get_hit_direction(hit_data), by)
	state_machine.transition_to(&"Shell_Off", {}, true)


func get_hit_direction(hit_data: HitData) -> Vector3:
	var direction := hit_data.knockback_direction if hit_data != null else Vector3.ZERO
	direction.y = 0.0
	if direction.length() < 0.05 and hit_data != null and is_instance_valid(hit_data.source) and hit_data.source is Node3D:
		direction = global_position - (hit_data.source as Node3D).global_position
		direction.y = 0.0
	return direction.normalized() if direction.length() > 0.05 else -movement.get_forward()


func _hang_prop(scene: PackedScene) -> Node3D:
	var prop := scene.instantiate() as Node3D
	for chunk in prop.find_children("Chunk_*", "MeshInstance3D", true, false):
		(chunk as Node3D).visible = false
	# Room size, whatever the crab's own scale is.
	prop.scale = Vector3.ONE / (model_root.get_child(0) as Node3D).scale.abs()
	_attach.add_child(prop)
	return prop
