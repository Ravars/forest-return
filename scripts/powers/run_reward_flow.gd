class_name RunRewardFlow
extends Node
## Hands out rewards: drops the pod, opens the choice screen for each player in turn, applies the pick.
## GameUIController creates one per scene. A pod left behind follows the players into the next room.

signal reward_finished(reward_id: StringName)
signal screen_toggled(open: bool)

const SCREEN_SCENE := preload("res://scenes/ui/screens/boon_liberation_screen.tscn")
const POD_DISTANCE := 2.8

var room_manager: RoomRunManager = null
var screen: BoonLiberationScreen = null
var is_choosing: bool = false

var _paused_by_us: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Puts back every pod that was earned but not opened, next to the players.
func respawn_unclaimed() -> void:
	for pod in get_tree().get_nodes_in_group(&"reward_pod"):
		pod.queue_free()
	for reward in RunPowers.unclaimed:
		_spawn_pod(reward)


func add_reward(reward_id: StringName, min_level: int = 1) -> void:
	var reward := {"id": reward_id, "min_level": min_level}
	RunPowers.unclaimed.append(reward)
	_spawn_pod(reward)


## Opens a reward straight away, without a pod.
func open_reward(reward: Dictionary) -> void:
	if is_choosing:
		return
	is_choosing = true
	for player in CoopPlayerSpawner.get_all_players(self):
		await _give(player, reward)
	is_choosing = false
	reward_finished.emit(reward["id"])


func _spawn_pod(reward: Dictionary) -> void:
	var players := CoopPlayerSpawner.get_all_players(self)
	if players.is_empty():
		return
	var host: Node = players[0].get_parent()
	if room_manager != null and is_instance_valid(room_manager.current_room_instance):
		host = room_manager.current_room_instance
	var pod := RewardPod.new()
	pod.reward = reward
	pod.add_to_group(&"reward_pod")
	host.add_child(pod)
	pod.global_position = _find_free_spot(players[0])
	pod.claimed.connect(_on_pod_claimed)


## Beside the player, on solid floor, not behind a wall and not on top of another pod.
func _find_free_spot(player: PlayerBase) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var from := player.global_position + Vector3.UP * 0.6
	var forward := player.movement.get_forward()
	for i in range(8):
		var dir := forward.rotated(Vector3.UP, TAU * float(i) / 8.0)
		var to := from + dir * (POD_DISTANCE + 0.8)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty():
			continue
		var at := from + dir * POD_DISTANCE
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 1.6, 1))
		if floor_hit.is_empty():
			continue
		var spot: Vector3 = floor_hit["position"]
		var taken := get_tree().get_nodes_in_group(&"reward_pod").any(func(pod: Node) -> bool:
			return not pod.is_queued_for_deletion() and (pod as Node3D).global_position.distance_to(spot) < 1.8)
		if not taken:
			return spot
	return player.global_position


func _on_pod_claimed(pod: RewardPod) -> void:
	RunPowers.unclaimed.erase(pod.reward)
	while is_choosing:
		await reward_finished
	open_reward(pod.reward)


func _give(player: PlayerBase, reward: Dictionary) -> void:
	var index := player.player_index
	var id: StringName = reward["id"]
	var info: Dictionary = RunRewards.INFO[id]
	var offers: Array[Dictionary] = []
	if id == RunRewards.GROWTH:
		offers = RunPowers.roll_upgrades(index)
	elif id == RunRewards.GRAFT:
		offers = RunPowers.roll_grafts(index, player.stats.form_id)
	var family := id if RunRewards.is_power(id) else &""
	var level := maxi(reward["min_level"], TreeRings.lowest_level(index))
	var are_new := id != RunRewards.HEARTWOOD and offers.is_empty()
	if are_new:
		offers = RunPowers.roll_offers(index, player.stats.form_id, family, level)
	if offers.is_empty():
		_give_heartwood(player)
		return

	_open_screen()
	var coop := CoopPlayerSpawner.get_all_players(self).size() > 1
	var picked := -1
	var seen: Array[PowerData] = []
	while picked < 0:
		screen.present(info, offers, RunPowers.get_owned(index), "PLAYER %d" % (index + 1) if coop else "", TreeRings.looks_left(index) if are_new else 0)
		picked = await screen.offer_chosen
		if picked == BoonLiberationScreen.LOOK_AGAIN:
			RunPowers.looks_used[index] += 1
			seen.assign(seen + offers.map(func(o: Dictionary) -> PowerData: return o["power"]))
			offers = RunPowers.roll_offers(index, player.stats.form_id, family, level, seen)
	RunPowers.set_level(index, offers[picked]["power"].id, offers[picked]["level"])
	# The press that chose the card must not also swing or dash.
	await get_tree().process_frame
	_close_screen()


func _give_heartwood(player: PlayerBase) -> void:
	RunPowers.add_heartwood(player.player_index)
	if player.health.is_dead:
		return
	player.health.max_health += RunPowers.HEARTWOOD_HEALTH
	player.health.heal(RunPowers.HEARTWOOD_HEALTH)
	FloatingDamageNumber3D.spawn_text(player.get_parent(), player.global_position + Vector3.UP * 2.3, "+%d MAX HP" % int(RunPowers.HEARTWOOD_HEALTH), RunRewards.INFO[RunRewards.HEARTWOOD]["color"], 1.2)


func _open_screen() -> void:
	if screen == null:
		screen = SCREEN_SCENE.instantiate() as BoonLiberationScreen
		screen.process_mode = Node.PROCESS_MODE_ALWAYS
		screen.layer = 45
		screen.visible = false
		add_child(screen)
	screen.visible = true
	screen_toggled.emit(true)
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_us = true


func _close_screen() -> void:
	screen.visible = false
	screen_toggled.emit(false)
	if _paused_by_us:
		get_tree().paused = false
		_paused_by_us = false


func _exit_tree() -> void:
	if _paused_by_us:
		get_tree().paused = false
