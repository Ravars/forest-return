class_name BossGuard
extends Node3D
## Keeps a boss from being chained from one stagger into the next.
## After a stagger its poise cannot be hurt for a while, and as soon as it stands again (or when it has just
## lost a lot of health) it answers whoever is still close: a gold shell goes up, most damage glances off,
## and its own push-back attack follows. Gold shell = stop hitting and get out.

signal raised(seconds: float)

const COLOR := Color("#FFC94D")
const COLOR_CORE := Color("#FFF1C2")
## Seconds after a stagger ends in which poise damage does nothing.
const POISE_REST := 6.0
const DAMAGE_SCALE := 0.25
## Share of its health lost in a short time that makes it push back without a stagger.
const BURST_SHARE := 0.10
const BURST_FADE_PER_SECOND := 0.025
const BURST_REST := 14.0
## It only gives up on answering a stagger when nobody has been close for this long.
const PATIENCE := 3.0

var _boss: EnemyBase = null
var _reach: float = 5.0
var _guard_left: float = 0.0
var _poise_rest: float = 0.0
var _patience: float = 0.0
var _burst: float = 0.0
var _burst_rest: float = 0.0
var _shell: MeshInstance3D = null
var _material: ShaderMaterial = null


## `reach`: how close a player has to be to get pushed back. `size`: the shell's half extents.
static func attach(boss: EnemyBase, reach: float, size: Vector3) -> BossGuard:
	var guard := BossGuard.new()
	guard.name = "BossGuard"
	guard._boss = boss
	guard._reach = reach
	guard._shell = make_shell(size, COLOR, COLOR_CORE)
	guard._material = guard._shell.material_override as ShaderMaterial
	guard.add_child(guard._shell)
	boss.add_child(guard)
	boss.health.damaged.connect(guard._on_damaged)
	boss.hurtbox.hit_received.connect(guard._on_hit)
	return guard


## The leaf-cell shell of the coil shield, as a full bubble around a boss. Hidden until opened.
static func make_shell(size: Vector3, color: Color, core: Color) -> MeshInstance3D:
	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 32
	ball.rings = 16
	shell.mesh = ball
	shell.scale = size
	shell.position.y = size.y * 0.55
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := ShaderMaterial.new()
	look.shader = CentipedeFx.SHIELD_SHADER
	look.set_shader_parameter(&"color", color)
	look.set_shader_parameter(&"core", core)
	shell.material_override = look
	shell.visible = false
	return shell


func _process(delta: float) -> void:
	_poise_rest = maxf(_poise_rest - delta, 0.0)
	_patience = maxf(_patience - delta, 0.0)
	_burst_rest = maxf(_burst_rest - delta, 0.0)
	_burst = maxf(_burst - BURST_FADE_PER_SECOND * delta, 0.0)
	if _guard_left > 0.0:
		_guard_left -= delta
		if _guard_left <= 0.0 or _boss.health.is_dead:
			lower()


func is_up() -> bool:
	return _guard_left > 0.0


func blocks_poise() -> bool:
	return _poise_rest > 0.0 or is_up()


## Call when a stagger of `seconds` begins.
func on_staggered(seconds: float) -> void:
	_poise_rest = seconds + POISE_REST
	_patience = seconds + PATIENCE
	_burst = 0.0


## Asked by the AI before it picks an attack: true when its push-back attack is due. `distance` is to the target.
func wants_room(distance: float) -> bool:
	if distance > _reach:
		return false
	return _patience > 0.0 or (_burst >= BURST_SHARE and _burst_rest <= 0.0)


## Raises the shell for `seconds`, normally the warning time of the push-back attack.
func raise_for(seconds: float) -> void:
	_patience = 0.0
	_burst = 0.0
	_burst_rest = BURST_REST
	_guard_left = seconds
	_boss.health.set_damage_modifier(self, &"boss_guard", DAMAGE_SCALE)
	_shell.visible = true
	_material.set_shader_parameter(&"shatter", 0.0)
	_material.set_shader_parameter(&"hit", 0.0)
	SharedFx.tween_param(create_tween(), _material, &"power", 0.0, 1.0, 0.22)
	raised.emit(seconds)
	if _boss.get_parent() != null:
		FloatingDamageNumber3D.spawn_text(_boss.get_parent(), _boss.global_position + Vector3.UP * (_shell.scale.y * 1.6 + 0.6), "GUARD", COLOR, 1.2)


func lower() -> void:
	_guard_left = 0.0
	_boss.health.clear_damage_modifier(self)
	var tw := create_tween()
	SharedFx.tween_param(tw, _material, &"shatter", 0.0, 1.0, 0.3)
	tw.tween_callback(func() -> void: _shell.visible = is_up())


func _on_damaged(amount: float, _hit: HitData) -> void:
	_burst += amount / maxf(_boss.health.max_health, 1.0)


func _on_hit(_hit: HitData) -> void:
	if is_up():
		SharedFx.tween_param(create_tween(), _material, &"hit", 1.0, 0.0, 0.2)
