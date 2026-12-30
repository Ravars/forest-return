class_name PlayerTank
extends PlayerBase
## Playable Form #1: The Tank ("Strong Form" — Rootbound Maul Bruiser).

## Enemies at or below this much max health are popped off the ground by the dash uppercut.
const LAUNCH_MAX_HEALTH := 90.0
## Test: the artist's model on the same skeleton and clips. Built by ArtSource/01_Playable_Characters/Tank_Artist_Test.
const ARTIST_MODEL := "res://assets/player/tank/Player_Tank_Artist.glb"

## Tanks that appear from now on wear the artist's model. Lasts until the game closes; set by the dev console.
static var use_artist_model: bool = false


func _ready() -> void:
	if use_artist_model:
		_wear(load(ARTIST_MODEL) as PackedScene)
	super()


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
