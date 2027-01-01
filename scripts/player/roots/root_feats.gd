class_name RootFeats
extends Node
## Watches a player for the feats that open their form's other weapon roots. Only runs count. PlayerBase adds one.

const COLOR := Color("#B8FF9E")
## As close as this, to the near side of the robot, is "right beside you".
const BESIDE := 1.2
const SCAN := 0.25

var _player: PlayerBase = null
var _swing: Array[int] = [] # who the current swing or blow has hit
var _was_hurt: bool = false # while charging
var _scan: float = 0.0


func _ready() -> void:
	_player = get_parent() as PlayerBase
	_player.combat_vfx_event.connect(_on_player_event)
	_player.attack_landed.connect(_on_attack_landed)
	_player.perfect_dodge_performed.connect(func() -> void: _note(WeaponRoots.HORNET_THORN, 1))
	_player.health.damaged.connect(_on_hurt)


func _process(delta: float) -> void:
	_scan -= delta
	if _scan > 0.0 or not _player is PlayerRose:
		return
	_scan = SCAN
	var budded := 0
	for node in get_tree().get_nodes_in_group(&"enemies"):
		budded += int(RoseBudMark.find(node as EnemyBase) != null)
	_note(WeaponRoots.BRAMBLE_WHIP, budded)


func _on_player_event(event: StringName, _payload: Dictionary) -> void:
	match event:
		&"combo_swing_start", &"timber_breaker_release":
			_swing.clear()
		&"heavy_charge_start":
			_was_hurt = false


func _on_hurt(_amount: float, _hit: HitData) -> void:
	if _player.state_machine.get_current_state_name() == &"Heavy_Charge":
		_was_hurt = true


func _on_attack_landed(hurtbox: Hurtbox3D, hit: HitData) -> void:
	var enemy := hurtbox.owner_entity as EnemyBase
	if enemy == null or hit == null or hit.attack == null or hit.attack == _player.special_attack:
		return
	var is_heavy := hit.attack == _player.heavy_attack
	if not enemy.get_instance_id() in _swing:
		_swing.append(enemy.get_instance_id())
	if _player is PlayerTank:
		_note(WeaponRoots.SWINGING_STUMP, _swing.size())
		if is_heavy and _was_hurt:
			_was_hurt = false
			_note(WeaponRoots.GATE, 1)
	elif _player is PlayerStalker:
		if is_heavy:
			_note(WeaponRoots.CROOK, _swing.size())
		if enemy.health.is_dead and (_player as PlayerStalker).gap_to(hurtbox) <= BESIDE:
			_note(WeaponRoots.SPLIT_CANE, 1)


func _note(root: StringName, amount: int) -> void:
	if WeaponRoots.INFO[root]["form"] != _player.stats.form_id or WeaponRoots.is_open(root) or not _player.get_parent() is RoomRunManager:
		return
	var before := WeaponRoots.progress(root)
	var opened := WeaponRoots.note_feat(root, amount)
	var now := WeaponRoots.progress(root)
	if now == before:
		return
	if opened:
		get_tree().call_group(&"game_ui", &"announce_weapon_root", root)
	elif now > 1 or not WeaponRoots.INFO[root]["at_once"]:
		FloatingDamageNumber3D.spawn_text(_player.get_parent(), _player.global_position + Vector3.UP * 2.9, "%s %d/%d" % [UITokens.as_name(WeaponRoots.INFO[root]["title"]), now, WeaponRoots.INFO[root]["goal"]], COLOR, 0.9)
