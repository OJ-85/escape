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
var type: StringName = DamageInfo.BLUNT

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
	return MeleeMoveset.new(tuning, StringName(values["type"] as String), "movesets.%s." % id)


func number(move: StringName, key: String) -> float:
	return _table.number("%s%s.%s" % [_prefix, move, key])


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
	return info
