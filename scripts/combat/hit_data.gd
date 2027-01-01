class_name HitData
extends Resource
## Payload passed from a Hitbox3D to a Hurtbox3D when a strike connects.
## Supports the three player form tiers (Fast/Light, Mid, Strong/Heavy).

enum HitStrength {
	LIGHT,
	MID,
	HEAVY,
}

@export var damage: float = 10.0
@export var poise_damage: float = 10.0
@export var knockback_force: float = 4.0
@export var hit_strength: HitStrength = HitStrength.LIGHT
@export var hit_stop_duration: float = 0.0
@export var can_break_armor: bool = false

## Runtime fields populated when a hit is constructed or delivered.
var knockback_direction: Vector3 = Vector3.ZERO
var source: Node = null
var hit_position: Vector3 = Vector3.ZERO
var is_fully_charged: bool = false
## The player's move behind this hit, also when it lands after the move is over. Null for everything else.
var attack: PlayerAttackData = null


## `p_source` may be gone already (a flask lands after its thrower was removed): the hit then has no source.
static func create(
	p_damage: float,
	p_strength: HitStrength = HitStrength.LIGHT,
	p_knockback_force: float = 4.0,
	p_knockback_direction: Vector3 = Vector3.ZERO,
	p_source: Variant = null,
	p_poise_damage: float = -1.0,
	p_can_break_armor: bool = false
) -> HitData:
	var data := HitData.new()
	data.damage = p_damage
	data.hit_strength = p_strength
	data.knockback_force = p_knockback_force
	data.knockback_direction = p_knockback_direction
	data.source = p_source if is_instance_valid(p_source) else null
	data.poise_damage = p_damage if p_poise_damage < 0.0 else p_poise_damage
	data.can_break_armor = p_can_break_armor or (p_strength == HitStrength.HEAVY)
	data.hit_stop_duration = 0.045 if p_strength == HitStrength.HEAVY else 0.0
	return data


func is_heavy() -> bool:
	return hit_strength == HitStrength.HEAVY or can_break_armor


func duplicate_for_delivery(p_direction: Vector3, p_source: Variant, p_hit_pos: Vector3) -> HitData:
	var copy := duplicate() as HitData
	copy.knockback_direction = p_direction
	copy.source = p_source if is_instance_valid(p_source) else null
	copy.hit_position = p_hit_pos
	copy.is_fully_charged = is_fully_charged
	copy.attack = attack
	return copy
