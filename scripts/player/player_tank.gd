class_name PlayerTank
extends PlayerBase
## Playable Form #1: The Tank ("Strong Form" — Rootbound Maul Bruiser).

## Enemies at or below this much max health are popped off the ground by the dash uppercut.
const LAUNCH_MAX_HEALTH := 90.0
## Test: the artist's model on the same skeleton and clips. Built by ArtSource/01_Playable_Characters/Tank_Artist_Test.
const ARTIST_MODEL := "res://assets/player/tank/Player_Tank_Artist.glb"

## Tanks that appear from now on wear the artist's model. Lasts until the game closes; set by the dev console.
static var use_artist_model: bool = false

const FLUNG_MAUL := &"flung_maul"
const ROOT_HEDGE := &"root_hedge"
const ONE_GREAT_SWING := &"one_great_swing"
const MAUL_PARTS: Array[String] = ["Maul_Body", "Maul_Runes"]
## A flung maul hits on the way out and on the way back, so each hit is weaker than a slam.
const FLING_DAMAGE := 0.7
const FLING_SPEED := 24.0
const FLING_RADIUS := 1.15
const FLING_SHORT := 4.0
const FLING_LONG := 8.5
const HEDGE_DISTANCE := 2.8
## The great swing hits all around. One that lands makes the next one faster, step by step through this list.
const GREAT_SWING_DAMAGE := 1.35
const GREAT_SWING_PACE: Array[float] = [0.85, 0.76, 0.67, 0.58]
const GREAT_SWING_MEMORY := 1.6
const GREAT_SWING_REACH := 3.4
## The whirling stump makes the Tank walk faster than a raised maul does, but it gets away after a while.
const WHIRL_WALK := 0.6
const WHIRL_LIMIT := 2.6
const WHIRL_START := 0.22
## The Gate stops what comes from this far to either side, in degrees.
const GATE_ANGLE := 60.0
const GATE_WALK := 0.35
## What a blocked hit adds to the slam, and how many count. One blocked at the last moment counts twice.
const GATE_BONUS := 0.35
const GATE_MOST := 4
const GATE_PERFECT := 0.22
## This share of a blocked hit still gets through, and it pushes the Tank back. A heavy one costs more planks.
const GATE_LEAK := 0.3
const GATE_COST := 1
const GATE_HEAVY_COST := 2
const GATE_PUSH := 5.0
const GATE_SHOVE := 6.0
const GATE_SHOVE_REACH := 3.2

var _great_swings: Array[PlayerAttackData] = []
var _swing_step: int = 0
var _swing_memory: float = 0.0
var _hedge: RootHedge = null
var _next_whirl: float = 0.0
var _guard_time: float = -1.0 # how long the Gate has been up, or -1
var _blocked: int = 0
var gate: GateGuard = null


func _ready() -> void:
	if use_artist_model:
		_wear(load(ARTIST_MODEL) as PackedScene)
	super()
	if root == WeaponRoots.GATE:
		gate = GateGuard.new()
		add_child(gate)
		gate.broken.connect(_on_gate_broken)
		gate.regrown.connect(_on_gate_regrown)


func _wear(model: PackedScene) -> void:
	var old := visuals.get_node(^"Model") as Node3D
	var fresh := model.instantiate() as Node3D
	fresh.transform = old.transform
	visuals.remove_child(old)
	old.free()
	fresh.name = "Model"
	visuals.add_child(fresh)


func _supports_shockwave() -> bool:
	return true


## One Great Swing: the last swing of the combo is the only one.
func get_combo_attack(step_index: int) -> PlayerAttackData:
	if not has_graft(ONE_GREAT_SWING):
		return super(step_index)
	if step_index != 0:
		return null
	if _great_swings.is_empty():
		for pace in GREAT_SWING_PACE:
			_great_swings.append(_make_great_swing(pace))
	return _great_swings[_swing_step]


func _make_great_swing(pace: float) -> PlayerAttackData:
	var swing := combo_attacks.back().duplicate() as PlayerAttackData
	swing.damage *= GREAT_SWING_DAMAGE
	swing.has_super_armor = true
	if not swing.use_radial_hitbox:
		swing.use_radial_hitbox = true
		swing.hitbox_size = Vector3(GREAT_SWING_REACH * 2.0, swing.hitbox_size.y, GREAT_SWING_REACH * 2.0)
	swing.total_duration *= pace
	swing.hitbox_start_time *= pace
	swing.hitbox_end_time *= pace
	swing.dash_cancel_window_start *= pace
	swing.combo_chain_window_start = swing.dash_cancel_window_start
	return swing


func _process(delta: float) -> void:
	super(delta)
	_swing_memory = maxf(_swing_memory - delta, 0.0)
	if _swing_memory <= 0.0:
		_swing_step = 0


func _on_attack_hit_landed(target_hurtbox: Hurtbox3D, hit_data: HitData) -> void:
	super(target_hurtbox, hit_data)
	var step := _great_swings.find(hit_data.attack) if hit_data != null else -1
	if step >= 0:
		_swing_step = mini(step + 1, GREAT_SWING_PACE.size() - 1)
		_swing_memory = GREAT_SWING_MEMORY


func is_finisher(attack: PlayerAttackData) -> bool:
	return super(attack) or (attack != null and attack in _great_swings)


func on_finisher(direction: Vector3) -> void:
	if has_graft(ONE_GREAT_SWING):
		note_graft(ONE_GREAT_SWING)
		var heat := float(_swing_step) / (GREAT_SWING_PACE.size() - 1)
		var host := PlayerPowers.of(self).room_node()
		SharedFx.shockwave(host, global_position + Vector3.UP * 0.08, GREAT_SWING_REACH, TankFx.AMBER.lerp(TankFx.CYAN, heat), 0.3, 0.2)
		SharedFx.slash(host, Transform3D(visuals.global_basis.orthonormalized(), global_position + Vector3.UP * 0.9), 1.6, GREAT_SWING_REACH, 180.0, 360.0, TankFx.AMBER.lerp(TankFx.CYAN, heat), 0.2)
	if not has_graft(ROOT_HEDGE):
		return
	if is_instance_valid(_hedge):
		_hedge.queue_free()
	_hedge = RootHedge.grow(global_position + direction * HEDGE_DISTANCE, direction, PlayerPowers.of(self), PowerCatalog.find(ROOT_HEDGE).value_at(1))


# --- Roots ------------------------------------------------------------------

func charge_clip(part: StringName) -> StringName:
	return StringName("Heavy_Guard" + part) if gate != null and not gate.is_broken else super(part)


func charge_walk() -> float:
	match root:
		WeaponRoots.SWINGING_STUMP: return WHIRL_WALK
		WeaponRoots.GATE: return GATE_WALK
	return super()


func charge_limit() -> float:
	return WHIRL_LIMIT if root == WeaponRoots.SWINGING_STUMP else super()


func on_charge(elapsed: float, _delta: float) -> void:
	match root:
		WeaponRoots.SWINGING_STUMP:
			if elapsed >= _next_whirl + WHIRL_START:
				_next_whirl += root_hold_interval()
				_whirl()
		WeaponRoots.GATE:
			if gate.is_broken:
				return # Without planks it is a plain charge.
			if _guard_time < 0.0:
				_blocked = 0
				emit_vfx_event(&"gate_up", {})
			_guard_time = elapsed
			gate.hold()


func on_charge_end() -> void:
	if root == WeaponRoots.SWINGING_STUMP:
		_next_whirl = 0.0
		radial_slam_hitbox.deactivate()
		rest_hitbox()
		root_weapon.stop_whirl()
	_guard_time = -1.0


## One turn of the stump strikes everyone around once.
func _whirl() -> void:
	fit_hitbox(_moves.hold)
	radial_slam_hitbox.activate(_moves.hold.build_hit_data(Vector3.ZERO, self))
	emit_vfx_event(&"stump_whirl", {"reach": _moves.hold.hitbox_size.x * 0.5})


func is_guarding() -> bool:
	return _guard_time >= 0.0


func blocked_hits() -> int:
	return _blocked


func heavy_bonus() -> float:
	return 1.0 + GATE_BONUS * _blocked if root == WeaponRoots.GATE else 1.0


## Burns and puddles come from nowhere, so no gate stops them.
func _is_stopped_by_gate(hit: HitData) -> bool:
	if not is_guarding() or hit.damage >= LETHAL_DAMAGE:
		return false
	var from := -hit.knockback_direction
	from.y = 0.0
	if from.length_squared() < 0.01 and hit.source is Node3D:
		from = (hit.source as Node3D).global_position - global_position
		from.y = 0.0
	return from.length_squared() >= 0.01 and rad_to_deg(movement.get_forward().angle_to(from)) <= GATE_ANGLE


func _on_hurtbox_hit_received(hit_data: HitData) -> void:
	# What would not hurt the Tank right now does not hurt the Gate either.
	var is_safe := _spared_remaining > 0.0 or _mercy_remaining > 0.0
	if health.is_dead or is_safe or not _is_stopped_by_gate(hit_data):
		super(hit_data)
		return
	var perfect := _guard_time <= GATE_PERFECT
	_blocked = mini(_blocked + (2 if perfect else 1), GATE_MOST)
	emit_vfx_event(&"gate_block", {"perfect": perfect, "count": _blocked})
	if not perfect:
		var leak := rate_hit(hit_data)
		leak.damage *= GATE_LEAK * PlayerPowers.of(self).soften_hit()
		health.apply_damage(leak)
		if health.is_dead:
			return
		movement.apply_impulse(-movement.get_forward() * GATE_PUSH, 0.0, 22.0)
		if gate.chip(GATE_HEAVY_COST if hit_data.is_heavy() else GATE_COST):
			return
	var attacker := hit_data.source as EnemyBase
	if perfect and attacker != null and not attacker.health.is_dead and attacker.global_position.distance_to(global_position) <= GATE_SHOVE_REACH:
		var shove := HitData.create(GATE_SHOVE * damage_bonus(), HitData.HitStrength.HEAVY, 9.0, movement.get_forward(), self, 40.0)
		shove.hit_position = attacker.global_position
		attacker.hurtbox.receive_hit(shove)


## The Tank reels, and the blocks are lost.
func _on_gate_broken() -> void:
	_blocked = 0
	_guard_time = -1.0
	root_weapon.break_gate(true)
	emit_vfx_event(&"gate_broken", {})
	state_machine.transition_to(&"Hit_Heavy", {}, true)


func _on_gate_regrown() -> void:
	root_weapon.break_gate(false)
	emit_vfx_event(&"gate_regrown", {})


func apply_external_launch(direction: Vector3, force: float, friction: float = 9.0) -> void:
	if not (is_guarding() and movement.get_forward().dot(direction) < 0.0):
		super(direction, force, friction)


func fling_maul(direction: Vector3, charge: float, hit: HitData) -> void:
	hit.damage *= FLING_DAMAGE
	var maul := FlyingStrike.launch(self, hit, global_position, direction, lerpf(FLING_SHORT, FLING_LONG, charge), FLING_SPEED, FLING_RADIUS, true)
	maul.turn_speed = -26.0
	maul.hit_landed.connect(_on_attack_hit_landed)
	maul.add_child(_copy_maul())
	var trail := maul.create_tween().set_loops()
	trail.tween_callback(func() -> void:
		SharedFx.slash(maul.get_parent(), Transform3D(Basis.IDENTITY, maul.global_position), 0.6, 1.5, randf() * 360.0, 230.0, TankFx.GOLD, 0.16)
		TankFx.leaves(maul.get_parent(), maul.global_position, 2, 2.0))
	trail.tween_interval(0.08)
	_show_maul(false)
	maul.ended.connect(_catch_maul)
	emit_vfx_event(&"maul_flung", {})
	note_graft(FLUNG_MAUL)


func _catch_maul() -> void:
	_show_maul(true)
	if is_inside_tree() and not health.is_dead:
		emit_vfx_event(&"maul_caught", {})


func _show_maul(shown: bool) -> void:
	if root_weapon != null:
		root_weapon.show_weapon(shown)
		return
	for mesh in _thrown_pieces():
		mesh.visible = shown


func _thrown_pieces() -> Array[MeshInstance3D]:
	if root_weapon != null:
		return root_weapon.thrown_pieces()
	var found: Array[MeshInstance3D] = []
	for part in MAUL_PARTS:
		var mesh := visuals.find_child(part, true, false) as MeshInstance3D
		if mesh != null:
			found.append(mesh)
	return found


## The maul as it is modelled, lying flat and turning around its middle.
func _copy_maul() -> Node3D:
	var pivot := Node3D.new()
	pivot.rotation.z = PI * 0.5
	var middle := Vector3.INF
	for source in _thrown_pieces():
		if middle == Vector3.INF:
			middle = source.mesh.get_aabb().get_center()
		var copy := MeshInstance3D.new()
		copy.mesh = source.mesh
		copy.material_override = source.material_override
		for i in source.get_surface_override_material_count():
			copy.set_surface_override_material(i, source.get_surface_override_material(i))
		var size := source.global_basis.get_scale()
		copy.scale = size
		copy.position = -middle * size
		pivot.add_child(copy)
	return pivot


func _apply_hit_rewards(target_hurtbox: Hurtbox3D) -> void:
	var enemy := target_hurtbox.owner_entity as EnemyBase if target_hurtbox != null else null
	if state_machine.get_current_state_name() == &"Special_RootSlam":
		RootBindEffect.apply(enemy, stats.root_bind_duration)
		return
	super(target_hurtbox)

	var combo_state := state_machine.current_state as TankComboAttackState
	if combo_state == null or not combo_state.is_dash_attack() or enemy == null or enemy.health.is_dead:
		return
	if enemy.stats.max_health <= LAUNCH_MAX_HEALTH and enemy.is_on_floor():
		enemy.movement.apply_impulse(movement.get_forward() * 3.0, 6.0, 9.0)
