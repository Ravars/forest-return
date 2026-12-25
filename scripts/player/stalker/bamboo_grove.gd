class_name BambooGrove
extends Node3D
## The ring of bamboo a Grove Burst leaves behind. It blocks nobody, but whips whoever comes near it away from the
## middle, so the Stalker can fight from inside.

const RADIUS := 2.5
const WIDTH := 0.9
const TICK := 0.55
const DAMAGE := 5.0
const STALKS := 13

var _stalker: PlayerStalker = null
var _life: float = 0.0
var _next_tick: float = 0.45
var _stalks: Array[Node3D] = []


static func grow(host: Node, at: Vector3, stalker: PlayerStalker, life: float) -> BambooGrove:
	var grove := BambooGrove.new()
	grove._stalker = stalker
	grove._life = life
	host.add_child(grove)
	grove.global_position = at
	var phase := randf() * TAU
	for i in STALKS:
		var a := phase + TAU * i / STALKS
		var out := Vector3(cos(a), 0.0, sin(a))
		var stalk := StalkerFx.stalk(grove, at + out * RADIUS * randf_range(0.94, 1.06), out, randf_range(0.85, 1.1), 0.012 * i, life)
		grove._stalks.append(stalk)
	return grove


func wither() -> void:
	set_physics_process(false)
	for stalk in _stalks:
		if is_instance_valid(stalk):
			StalkerFx.sink(stalk)
	CentipedeFx.free_after(self, 0.5)


func _physics_process(delta: float) -> void:
	_life -= delta
	_next_tick -= delta
	if _life <= 0.0 or not is_instance_valid(_stalker) or not _stalker.is_inside_tree():
		wither()
		return
	if _next_tick > 0.0:
		return
	_next_tick = TICK
	for enemy in _stalker._living_enemies():
		var offset := enemy.global_position - global_position
		var height := absf(offset.y)
		offset.y = 0.0
		if height > 2.0 or absf(offset.length() - RADIUS) > WIDTH:
			continue
		var out := offset.normalized()
		var hit := HitData.create(DAMAGE * _stalker.damage_bonus(), HitData.HitStrength.LIGHT, 6.5, out, _stalker, DAMAGE)
		hit.hit_position = enemy.global_position
		if enemy.hurtbox.receive_hit(hit):
			_whip(out)


func _whip(out: Vector3) -> void:
	var at := global_position + out * RADIUS
	if is_instance_valid(_stalker):
		_stalker.emit_vfx_event(&"stalker_grove_whip", {"position": at})
	StalkerFx.leaves(self, at + Vector3.UP * 0.9, 5, 3.5, out)
	for stalk in _stalks:
		if is_instance_valid(stalk) and stalk.global_position.distance_to(at) < 0.9:
			var rest := stalk.rotation
			var bend := stalk.create_tween()
			bend.tween_property(stalk, ^"rotation", rest + Vector3(out.z, 0.0, -out.x) * 0.5, 0.07)
			bend.tween_property(stalk, ^"rotation", rest, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
