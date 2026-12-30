class_name MeleeMoveset
extends RefCounted
## The moves of one melee weapon. Reads a tuning table, so a weapon definition can bring its
## own: `MeleeMoveset.new(TuningTable.new(&"weapon.axe", values))`.

const LIGHT: StringName = &"light"
const LIGHT_FINISHER: StringName = &"light_finisher"
const HEAVY: StringName = &"heavy"
const CHARGED: StringName = &"charged"
const SHOVE: StringName = &"shove"

const MOVES: Array[StringName] = [LIGHT, LIGHT_FINISHER, HEAVY, CHARGED, SHOVE]

## Multiplies the damage of every move. For perks and worn weapons.
var damage_scale: float = 1.0
## Extra share of damage against somebody who is off balance. For perks.
var stagger_bonus: float = 0.0
var type: StringName = DamageInfo.BLUNT
## Factors on the numbers of every move but the shove, by key, such as {"reach_m": 1.2}. `shape`
## is what the weapon itself is like, `extra` what mods and perks do to it.
var shape: Dictionary[String, float] = {}
var extra: Dictionary[String, float] = {}

## What is true of the whole weapon and not of one move. See docs/features/combat.md.
var traits: Dictionary = {}

var _table: TuningTable = null
var _prefix: String = ""


func _init(table: TuningTable, damage_type: StringName, prefix: String = "") -> void:
	_table = table
	type = damage_type
	_prefix = prefix


## A moveset from content/tuning/combat.json.
static func tuned(id: StringName) -> MeleeMoveset:
	var tuning: TuningTable = CombatDamage.tuning()
	var values: Dictionary = tuning.table("movesets.%s" % id)
	if values.is_empty():
		return null
	var result: MeleeMoveset = MeleeMoveset.new(
		tuning, StringName(values["type"] as String), "movesets.%s." % id
	)
	result.traits = values.get("traits", {})
	return result


func trait_number(key: String, otherwise: float) -> float:
	return traits.get(key, otherwise) as float


func number(move: StringName, key: String) -> float:
	var value: float = _table.number("%s%s.%s" % [_prefix, move, key])
	if move == SHOVE:
		return value
	return value * (shape.get(key, 1.0) as float) * (extra.get(key, 1.0) as float)


func seconds_after_blow(move: StringName) -> float:
	return number(move, "active_seconds") + number(move, "recovery_seconds")


func damage_info(move: StringName, attacker: Node, team: StringName) -> DamageInfo:
	var is_shove: bool = move == SHOVE
	var info: DamageInfo = DamageInfo.create(
		number(move, "damage") * damage_scale,
		DamageInfo.BLUNT if is_shove else type,
		attacker,
		team
	)
	info.stagger = number(move, "stagger")
	info.knockback = number(move, "knockback_m")
	info.meta[CombatDamage.META_MOVE] = move
	if is_shove:
		info.meta[CombatDamage.META_DOWN] = CombatDamage.tuning().number("shove.down")
	else:
		_add_traits(info)
	if stagger_bonus > 0.0:
		info.meta[CombatDamage.META_STAGGER_BONUS] = stagger_bonus
	return info


func _add_traits(info: DamageInfo) -> void:
	if traits.has("delay_seconds"):
		info.meta[CombatDamage.META_DELAY] = trait_number("delay_seconds", 0.0)
	if traits.has("down"):
		info.meta[CombatDamage.META_DOWN] = trait_number("down", 1.0)
	if traits.has("pin_seconds"):
		info.meta[CombatDamage.META_PIN] = trait_number("pin_seconds", 0.0)
