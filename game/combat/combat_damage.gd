class_name CombatDamage
extends RefCounted
## Damage arithmetic, without any nodes. Values come from content/tuning/combat.json.

## Health lost to an open wound. Not one of the core types, because nothing hits with it.
const BLEED: StringName = &"bleed"

const HEAD: StringName = &"head"
const ARMS: StringName = &"arms"
const LEGS: StringName = &"legs"

## Keys in DamageInfo.meta.
const META_AIM_LIMB: StringName = &"aim_limb"
const META_BLOCKED: StringName = &"blocked"
const META_PARRIED: StringName = &"parried"
## Extra share of damage of this hit against somebody who is off balance.
const META_STAGGER_BONUS: StringName = &"stagger_bonus"
const META_MOVE: StringName = &"move"
## Seconds by which this hit holds up a blow that is being wound up.
const META_DELAY: StringName = &"delay"
## Factor on the time that somebody it throws off balance stays so. Above 1 it knocks them down.
const META_DOWN: StringName = &"down"
## Seconds for which this hit keeps its target from coming closer.
const META_PIN: StringName = &"pin"


static func tuning() -> TuningTable:
	return Content.tuning(&"combat")


## Share of the damage that gets through a material. Types not listed get through whole.
static func resistance(material: StringName, type: StringName) -> float:
	var materials: Dictionary = tuning().table("damage.resistance")
	if not materials.has(String(material)):
		push_error("Unknown body material: %s" % material)
		return 1.0
	return (materials[String(material)] as Dictionary).get(String(type), 1.0) as float


## Bleeding and falls harm the body as a whole, so they ignore limbs and never break one.
static func ignores_limbs(type: StringName) -> bool:
	return String(type) in (tuning().table("damage")["pass_through"] as Array)


## Whether an attack from `from_direction` (attacker towards target) meets a guard that
## faces `facing`.
static func is_in_front(facing: Vector2, from_direction: Vector2, arc_degrees: float) -> bool:
	if from_direction == Vector2.ZERO:
		return false
	return absf(facing.angle_to(-from_direction)) <= deg_to_rad(arc_degrees) / 2.0


## Chance that a hit opens a wound of this kind.
static func wound_chance(type: StringName, wound: StringName, lost: float) -> float:
	var causes: Dictionary = tuning().table("wounds.chance_per_damage")
	var wounds: Dictionary = causes.get(String(type), {})
	return clampf((wounds.get(String(wound), 0.0) as float) * lost, 0.0, 1.0)
