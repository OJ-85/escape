class_name DamageInfo
extends RefCounted
## One hit. Created by the attacker, changed by modifiers on the way, applied by HealthComponent.

const BLUNT: StringName = &"blunt"
const SLASH: StringName = &"slash"
const PIERCE: StringName = &"pierce"
const FIRE: StringName = &"fire"
const SHOCK: StringName = &"shock"
const UV: StringName = &"uv"
const ACID: StringName = &"acid"
const BITE: StringName = &"bite"
const FALL: StringName = &"fall"

var amount: float = 0.0
var type: StringName = BLUNT
## The entity that caused the damage. May be null or already freed.
var source: Node = null
var team: StringName = &""
var level: Layers.Level = Layers.Level.STREET
var position: Vector2 = Vector2.ZERO
var direction: Vector2 = Vector2.ZERO
var knockback: float = 0.0
var stagger: float = 0.0
## Body part from the Hurtbox, such as &"legs". Empty means the torso.
var limb: StringName = &""
## Extra facts for modifiers, such as {"weapon": &"weapon.pipe_wrench", "charged": true}.
var meta: Dictionary[StringName, Variant] = {}


static func create(
	damage: float, damage_type: StringName, from: Node = null, from_team: StringName = &""
) -> DamageInfo:
	var info: DamageInfo = DamageInfo.new()
	info.amount = damage
	info.type = damage_type
	info.source = from
	info.team = from_team
	return info


## Each target gets its own copy, so one target's armour cannot affect another.
func copy() -> DamageInfo:
	var info: DamageInfo = DamageInfo.create(amount, type, source, team)
	info.level = level
	info.position = position
	info.direction = direction
	info.knockback = knockback
	info.stagger = stagger
	info.limb = limb
	info.meta = meta.duplicate()
	return info
