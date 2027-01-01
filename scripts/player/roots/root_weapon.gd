class_name RootWeapon
extends Node
## The weapon of a root in the player's hands: takes the old one away, hangs the new one on the same bone and moves
## what is alive about it. The models are ArtSource/05_Generators_Source/weapon_roots_kit.

const MODELS := "res://assets/player/weapon_roots/WeaponRoots.glb"
const HAND_L := "Hand.L"
const WEAPON := "Weapon"
## The pieces of the weapons the forms are born with.
const BORN_PIECES: Array[String] = ["Maul_Body", "Maul_Runes", "Bamboo_Spear", "Rose_Rapier"]
const PIECES := {
	WeaponRoots.SWINGING_STUMP: {WEAPON: &"Stump_Handle"},
	WeaponRoots.GATE: {WEAPON: &"Gate_Body"},
	WeaponRoots.SPLIT_CANE: {WEAPON: &"Cane_Right", HAND_L: &"Cane_Left"},
	WeaponRoots.CROOK: {WEAPON: &"Crook_Body"},
	WeaponRoots.BRAMBLE_WHIP: {WEAPON: &"Whip_Handle"},
	WeaponRoots.HORNET_THORN: {WEAPON: &"Hornet_Body"},
}
## How the clips of a root are called, after the prefix of the form. Made by weapon_roots_kit/wr_anim_*.py.
const STANCES := {
	WeaponRoots.SWINGING_STUMP: "Stump_",
	WeaponRoots.GATE: "Gate_",
	WeaponRoots.SPLIT_CANE: "Cane_",
	WeaponRoots.CROOK: "Crook_",
	WeaponRoots.BRAMBLE_WHIP: "Whip_",
	WeaponRoots.HORNET_THORN: "Hornet_",
}
const CLIPS := "res://assets/player/weapon_roots/%s_clips.glb"
const LOOPING: Array[String] = ["Idle", "Run", "Loop", "Walk"]
## The palm of the left hand, seen from its bone. The cane lies across it.
const LEFT_PALM := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.013, -0.063, 0.025))
const STUMP_TIP := Vector3(0.0, 0.94, 0.0)
const WHIP_TIP := Vector3(0.0, 0.0, 0.28)
## How far the end of the whip is behind the hand, in seconds, and one turn of it overhead while the heavy is held, which
## is as long as the clip Whip_Heavy_ChargeLoop.
const WHIP_LEAD := 0.085
const WHIP_ROUND := 0.5
## One turn of the whirling stump takes as long as the time between two of its hits.
const WHIRL_RADIUS := 2.75
const WHIRL_HEIGHT := 0.95
## For the guard: the body braces as if it took a heavy blow, and the legs walk.
const LEGS: Array[String] = ["Root", "Hips", "Thigh", "Shin", "Foot", "Kilt"]
const BRACE_AT := 0.3
## Where the Gate is held while it blocks, seen from the player, and how fast it gets there (1/s).
const GUARD_AT := Vector3(0.12, 0.45, -0.95)
const GUARD_SPEED := 9.0

static var _meshes: Dictionary = {} # name -> Mesh

var root: StringName = &""
var vine: WeaponVine = null
var _whirling: bool = false
## What is drawn of it, apart from the vine.
var pieces: Array[MeshInstance3D] = []

var _player: PlayerBase = null
var _guard: float = 0.0
var _gate_size: float = 1.0


static func mesh_of(piece: StringName) -> Mesh:
	if _meshes.is_empty():
		var model := (load(MODELS) as PackedScene).instantiate()
		for node in model.find_children("*", "MeshInstance3D", true, false):
			_meshes[StringName(node.name)] = (node as MeshInstance3D).mesh
		model.free()
	return _meshes.get(piece)


static func put_on(player: PlayerBase, id: StringName) -> RootWeapon:
	var weapon := RootWeapon.new()
	weapon.name = "RootWeapon"
	weapon.root = id
	weapon._player = player
	weapon._build()
	player.add_child(weapon)
	return weapon


func _build() -> void:
	for part in BORN_PIECES:
		var old := _player.visuals.find_child(part, true, false)
		if old != null:
			old.get_parent().remove_child(old)
			old.queue_free()
	var runes := _player.visuals.find_child("Rose_Runes", true, false) as MeshInstance3D
	if runes != null:
		_drop_blade_runes(runes)
	var skeleton := _player.visuals.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hand: BoneAttachment3D = null
	for bone: String in PIECES[root]:
		hand = BoneAttachment3D.new()
		hand.bone_name = bone
		skeleton.add_child(hand)
		var piece := MeshInstance3D.new()
		piece.name = PIECES[root][bone]
		piece.mesh = mesh_of(PIECES[root][bone])
		piece.transform = LEFT_PALM if bone == HAND_L else Transform3D.IDENTITY
		hand.add_child(piece)
		pieces.append(piece)
	_add_clips()
	match root:
		WeaponRoots.SWINGING_STUMP:
			vine = WeaponVine.hang(_player, pieces[0], STUMP_TIP, mesh_of(&"Stump_Link"), mesh_of(&"Stump_Head"), 9, 1.5, 0.42)
		WeaponRoots.BRAMBLE_WHIP:
			vine = WeaponVine.hang(_player, hand, WHIP_TIP, mesh_of(&"Whip_Link"), mesh_of(&"Whip_Tip"), 20, 2.2, 0.08)
			vine.lead = WHIP_LEAD
		WeaponRoots.GATE:
			_make_guard_clips()
	if vine != null:
		add_child(vine)


## The glowing line on the rapier is one mesh with the gem on the chest, and only the gem may stay.
static func _drop_blade_runes(runes: MeshInstance3D) -> void:
	var arrays := runes.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var per_vertex := bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var old: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for i in range(0, old.size(), 3):
		if runes.skin.get_bind_name(bones[old[i] * per_vertex]) != WEAPON:
			kept.append_array(old.slice(i, i + 3))
	arrays[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, runes.mesh.surface_get_material(0))
	runes.mesh = mesh


## The clips only this root uses join those of the body.
func _add_clips() -> void:
	_player.anim_controller.stance = STANCES[root]
	var path := CLIPS % root
	if not ResourceLoader.exists(path):
		return
	var animations := _player.visuals.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var library := animations.get_animation_library(&"")
	var model := (load(path) as PackedScene).instantiate()
	var source := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for clip in source.get_animation_list():
		if library.has_animation(clip):
			continue
		var animation := source.get_animation(clip)
		if LOOPING.any(func(word: String) -> bool: return String(clip).contains(word)):
			animation.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(clip, animation)
	model.free()


func _ready() -> void:
	_player.combat_vfx_event.connect(_on_player_event)


## While the stump whirls overhead, its handle points where it is.
func _point_at_stump() -> void:
	var handle := pieces[0]
	var hand := WeaponVine.hand_now(handle.get_parent() as Node3D)
	if not _whirling:
		handle.transform = Transform3D.IDENTITY
		return
	var along := vine.end_position() - hand.origin
	along.y = 0.0
	if along.length() < 0.2:
		return
	var up := (along.normalized() + Vector3.UP * 0.25).normalized()
	var side := up.cross(Vector3.UP).normalized()
	handle.transform = hand.affine_inverse() * Transform3D(Basis(side, up, side.cross(up)).scaled(hand.basis.get_scale()), hand.origin)


## The arm alone would hold the Gate off to the side.
func _process(delta: float) -> void:
	if root == WeaponRoots.SWINGING_STUMP:
		_point_at_stump()
	if root != WeaponRoots.GATE:
		return
	_guard = move_toward(_guard, 1.0 if (_player as PlayerTank).is_guarding() else 0.0, delta * GUARD_SPEED)
	var gate := pieces[0]
	gate.top_level = _guard > 0.0
	if _guard <= 0.0:
		gate.transform = Transform3D(Basis.from_scale(Vector3(_gate_size, maxf(_gate_size, 0.7), _gate_size)), Vector3.ZERO)
		return
	var hand := (gate.get_parent() as Node3D).global_transform
	var front := Transform3D(_player.global_basis.orthonormalized() * hand.basis.get_scale().x, _player.global_transform * GUARD_AT)
	gate.global_transform = hand.interpolate_with(front, smoothstep(0.0, 1.0, _guard))


## A broken Gate is only its pole until the planks have grown back.
func break_gate(is_broken: bool) -> void:
	var grow := create_tween()
	grow.tween_property(self, ^"_gate_size", 0.35 if is_broken else 1.0, 0.08 if is_broken else 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func show_weapon(shown: bool) -> void:
	for piece in pieces:
		piece.visible = shown or vine != null # A thrown stump leaves the handle behind.
	if vine != null:
		vine.visible = shown


## What flies when the weapon is thrown.
func thrown_pieces() -> Array[MeshInstance3D]:
	return [vine.end_piece] if vine != null else pieces


# --- The paths of a vine's end --------------------------------------------

func _on_player_event(event: StringName, payload: Dictionary) -> void:
	if vine == null:
		return
	match event:
		&"combo_swing_start":
			var attack := _attack_named(payload["attack_name"])
			if attack != null:
				_lash_for(attack)
		&"heavy_charge_start":
			if root == WeaponRoots.SWINGING_STUMP:
				_whirling = true
				vine.lash(_whirl, INF)
			else:
				vine.lash(_whip_round, INF)
		&"timber_breaker_release":
			var heavy := _player.heavy_attack
			if root == WeaponRoots.BRAMBLE_WHIP:
				vine.lash(_whip_over.bind(heavy, 1.25), heavy.total_duration * 0.85)
				return
			vine.lash(_slam.bind(heavy), heavy.total_duration * 0.8)
		&"root_step_dash", &"hit_heavy_brace", &"player_death_collapse", &"seismic_root_slam_windup":
			vine.let_go()


func stop_whirl() -> void:
	_whirling = false
	if vine != null:
		vine.let_go()


func _attack_named(attack_name: StringName) -> PlayerAttackData:
	for attack in _player.combo_attacks:
		if attack.attack_name == attack_name:
			return attack
	return _player.dash_attack if _player.dash_attack.attack_name == attack_name else null


func _lash_for(attack: PlayerAttackData) -> void:
	if root == WeaponRoots.BRAMBLE_WHIP:
		vine.lash(_whip_path(attack), minf(attack.hitbox_end_time + 0.16, attack.total_duration * 0.88))
		return
	var seconds := attack.total_duration * 0.85
	var kind := String(attack.attack_name)
	var pace := attack.total_duration / maxf(_player.anim_controller.get_clip_length(attack.animation_name), 0.01)
	match attack.attack_name:
		&"stump_cleave": vine.lash(_heave.bind(pace, attack, 150.0, -140.0, 0.15, 0.37), seconds)
		&"stump_reverse": vine.lash(_heave.bind(pace, attack, -150.0, 140.0, 0.14, 0.37), seconds)
		&"stump_whirl": vine.lash(_heave.bind(pace, attack, 170.0, -480.0, 0.14, 0.58), seconds)
		&"stump_scoop": vine.lash(_scoop.bind(pace, attack), seconds)
	if attack.attack_name in [&"stump_cleave", &"stump_reverse", &"stump_whirl", &"stump_scoop"]:
		return
	if kind.contains("cleave") or kind.contains("cut"):
		vine.lash(_sweep.bind(attack, 115.0, -115.0), seconds)
	elif kind.contains("reverse"):
		vine.lash(_sweep.bind(attack, -115.0, 115.0), seconds)
	elif kind.contains("whirl") or kind.contains("pirouette"):
		vine.lash(_sweep.bind(attack, 90.0, -360.0), seconds)
	else:
		vine.lash(_thrust.bind(attack), seconds)


## 0 is straight ahead, 90 to the right.
static func _around(degrees: float, radius: float, height: float) -> Vector3:
	var angle := deg_to_rad(degrees)
	return Vector3(sin(angle) * radius, height, -cos(angle) * radius)


static func _reach(attack: PlayerAttackData) -> float:
	return attack.hitbox_size.x * 0.5 if attack.use_radial_hitbox else attack.hitbox_size.z


func _sweep(time: float, attack: PlayerAttackData, from: float, to: float) -> Vector3:
	var swung := smoothstep(attack.hitbox_start_time - 0.10, attack.hitbox_end_time + 0.04, time)
	var out := smoothstep(0.0, attack.hitbox_start_time, time) * (1.0 - 0.45 * smoothstep(attack.hitbox_end_time, attack.total_duration, time))
	return _around(lerpf(from, to, swung), lerpf(1.1, _reach(attack) * 0.94, out), 0.85)


## The stump follows the handle round, `pace` times slower than the clip: off the floor, out, and back down.
func _heave(time: float, pace: float, attack: PlayerAttackData, from: float, to: float, start: float, stop: float) -> Vector3:
	var at := time / pace
	var out := smoothstep(start - 0.04, lerpf(start, stop, 0.4), at) * (1.0 - 0.5 * smoothstep(stop, stop + 0.22, at))
	return _around(lerpf(from, to, smoothstep(start, stop, at)), lerpf(1.3, _reach(attack) * 0.92, out), lerpf(0.42, 0.95, out))


## From behind, low over the floor, and up over the head.
func _scoop(time: float, pace: float, attack: PlayerAttackData) -> Vector3:
	var angle := deg_to_rad(lerpf(-70.0, 200.0, smoothstep(0.05, 0.31, time / pace)))
	var radius := lerpf(1.4, _reach(attack) * 0.9, sin(clampf(angle, 0.0, PI)))
	return Vector3(0.3 * maxf(cos(angle), 0.0), maxf(1.3 - cos(angle) * radius, 0.42), -sin(angle) * radius)


## Out and back, once for every hit, a little to the left and right when there are several.
func _thrust(time: float, attack: PlayerAttackData) -> Vector3:
	var hit := clampi(floori((time - attack.hitbox_start_time + 0.05) / attack.multi_hit_interval), 0, attack.hit_count - 1)
	var since := time - attack.hitbox_start_time - hit * attack.multi_hit_interval
	var out := clampf(1.0 - absf(since) / (0.09 if since < 0.0 else 0.20), 0.0, 1.0)
	var side: float = [7.0, -7.0, 0.0][hit % 3] if attack.hit_count > 1 else 0.0
	return _around(side, lerpf(1.0, _reach(attack) * 0.97, out), 0.9 + 0.5 * (1.0 - out))


func _whirl(time: float) -> Vector3:
	return _around(-360.0 * time / _player.root_hold_interval() + 90.0, WHIRL_RADIUS * smoothstep(0.0, 0.25, time), WHIRL_HEIGHT + 0.15 * sin(time * 7.0))


## Up over the head and down in front.
func _slam(time: float, attack: PlayerAttackData) -> Vector3:
	var down := clampf(time / maxf(attack.hitbox_start_time + 0.03, 0.01), 0.0, 1.0)
	var far := attack.impact_distance if attack.impact_distance > 0.0 else _reach(attack) * 0.95
	return Vector3(0.0, 2.9 * sin(PI * minf(0.25 + down * 0.75, 1.0)) + 0.25, -lerpf(-0.8, far, down * down))


# --- The whip: where its end is, in step with the clips of wr_anim_whip.py

func _whip_path(attack: PlayerAttackData) -> Callable:
	match attack.attack_name:
		&"whip_cut": return _whip_side.bind(attack)
		&"whip_eight": return _whip_eight.bind(attack)
		&"whip_spin": return _whip_spin.bind(attack)
		&"whip_underlash": return _whip_under.bind(attack)
	return _whip_over.bind(attack, 1.0)


## In the plane straight ahead of the player: 0 is ahead, 90 up, 180 behind.
static func _upright(degrees: float, radius: float, height: float, side: float) -> Vector3:
	var angle := deg_to_rad(degrees)
	return Vector3(side, maxf(height + sin(angle) * radius, 0.1), -cos(angle) * radius)


## From 1 when the strike is over down to 0 at the end: the whip is drawn in again.
static func _drawn_in(time: float, attack: PlayerAttackData) -> float:
	return 1.0 - smoothstep(attack.hitbox_end_time, attack.total_duration * 0.95, time)


## Lies back behind, rolls over the head and lands stretched out in front.
func _whip_over(time: float, attack: PlayerAttackData, size: float) -> Vector3:
	var swung := clampf(time / (attack.hitbox_start_time + 0.03), 0.0, 1.0)
	var out := _drawn_in(time, attack)
	var bounce := 0.5 * size * sin(PI * clampf((time - attack.hitbox_start_time - 0.03) / 0.16, 0.0, 1.0))
	var radius := lerpf(lerpf(1.3, 2.4 * size, minf(swung * 2.0, 1.0)), _reach(attack) * 0.97, swung * swung * swung)
	var at := _upright(lerpf(205.0, -4.0, swung * swung), lerpf(1.2, radius, out), 0.9, 0.12)
	return at + Vector3.UP * bounce


## Flat across from behind the right hip to behind the left shoulder.
func _whip_side(time: float, attack: PlayerAttackData) -> Vector3:
	var middle := (attack.hitbox_start_time + attack.hitbox_end_time) * 0.5
	var swung := smoothstep(middle - 0.15, middle + 0.15, time)
	var radius := lerpf(1.5, _reach(attack) * 1.02, smoothstep(0.03, attack.hitbox_start_time, time))
	return _around(lerpf(165.0, -150.0, swung), lerpf(1.3, radius, _drawn_in(time, attack)), lerpf(0.55, 1.25, swung))


## Crosses in front once for every hit, low in the middle and high at both sides.
func _whip_eight(time: float, attack: PlayerAttackData) -> Vector3:
	var gap := attack.multi_hit_interval
	var first := attack.hitbox_start_time + 0.03
	var last := first + gap * (attack.hit_count - 0.5)
	var side := cos(PI * (clampf(time, first - gap * 0.5, last) - first + gap * 0.5) / gap)
	var radius := _reach(attack) * lerpf(0.97, 0.66, absf(side)) * smoothstep(-0.06, attack.hitbox_start_time, time)
	var out := _drawn_in(time, attack)
	return _around(side * 105.0, lerpf(1.2, radius, out), 0.45 + 1.9 * side * side * out)


## Goes round with the body, two whole turns to the left.
func _whip_spin(time: float, attack: PlayerAttackData) -> Vector3:
	var turned := clampf((time - 0.20) / 0.42, 0.0, 1.0)
	var radius := lerpf(1.3, _reach(attack) * 0.97, smoothstep(0.05, attack.hitbox_start_time, time))
	return _around(lerpf(150.0, -660.0, turned), lerpf(1.4, radius, _drawn_in(time, attack)), 0.65 + 0.5 * sin(PI * turned) + 0.12 * sin(time * 40.0))


## Drags over the ground behind, skims past the foot and whips up in front.
func _whip_under(time: float, attack: PlayerAttackData) -> Vector3:
	var swung := clampf(time / (attack.hitbox_start_time + 0.03), 0.0, 1.0)
	var after := clampf((time - attack.hitbox_start_time - 0.03) / 0.16, 0.0, 1.0)
	var radius := lerpf(2.0, _reach(attack) * 0.97, swung * swung)
	var angle := lerpf(-165.0, 4.0, swung * swung) + 62.0 * smoothstep(0.0, 1.0, after)
	var out := _drawn_in(time, attack)
	return _upright(angle, lerpf(1.2, radius * (1.0 - 0.25 * after), out), 0.85, 0.15) * Vector3(1.0, out, 1.0)


## Round and round overhead, to the left, where the clip has the hand.
func _whip_round(time: float) -> Vector3:
	var turns := (time - _player.stats.heavy_charge_start_duration) / WHIP_ROUND
	var grown := smoothstep(0.0, 0.30, time)
	return _around(-80.0 - 360.0 * turns, lerpf(0.9, 2.3, grown), lerpf(0.5, 2.35, grown) + 0.14 * sin(time * 9.0))


# --- The guard behind the Gate --------------------------------------------

func _make_guard_clips() -> void:
	var animations := _player.visuals.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var library := animations.get_animation_library(&"")
	if library.has_animation(&"Tank_Heavy_GuardWalk"):
		return
	var brace := library.get_animation(&"Tank_Hit_Heavy")
	var guard_loop := _braced(brace, brace, false)
	library.add_animation(&"Tank_Heavy_GuardLoop", guard_loop)
	library.add_animation(&"Tank_Heavy_GuardStart", guard_loop)
	library.add_animation(&"Tank_Heavy_GuardWalk", _braced(brace, library.get_animation(&"Tank_Heavy_ChargeWalk"), true))


## The pose of `brace`, held, with the legs of `walk`.
static func _braced(brace: Animation, walk: Animation, walking: bool) -> Animation:
	var made := Animation.new()
	made.length = walk.length
	made.loop_mode = Animation.LOOP_LINEAR
	for track in brace.get_track_count():
		if walking and _is_leg(brace.track_get_path(track)):
			continue
		var fresh := made.add_track(brace.track_get_type(track))
		made.track_set_path(fresh, brace.track_get_path(track))
		var at := brace.length * BRACE_AT
		match brace.track_get_type(track):
			Animation.TYPE_POSITION_3D:
				made.position_track_insert_key(fresh, 0.0, brace.position_track_interpolate(track, at))
			Animation.TYPE_ROTATION_3D:
				made.rotation_track_insert_key(fresh, 0.0, brace.rotation_track_interpolate(track, at))
			Animation.TYPE_SCALE_3D:
				made.scale_track_insert_key(fresh, 0.0, brace.scale_track_interpolate(track, at))
	if walking:
		for track in walk.get_track_count():
			if _is_leg(walk.track_get_path(track)):
				walk.copy_track(track, made)
	return made


static func _is_leg(path: NodePath) -> bool:
	var bone := path.get_concatenated_subnames()
	return LEGS.any(func(leg: String) -> bool: return bone.begins_with(leg))
