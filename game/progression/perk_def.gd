class_name PerkDef
extends ContentDef
## One perk, from content/perks. See docs/features/progression.md.

const KIND: StringName = &"perks"
## These effects multiply and are 1 when nobody sets them. All others add up from 0.
const FACTORS: Array[StringName] = [
	&"stamina_cost", &"stamina_regen", &"damage_taken", &"melee_damage"
]

var tree: StringName = &""
## The level of the tree at which it can be chosen, instead of the others of that level.
var level: int = 1
var name_key: StringName = &""
var desc_key: StringName = &""
## Strength by effect ID, for what SkillBody carries out.
var effects: Dictionary = {}
## Factors on tuning values, such as {"loot.lock.zone": 1.35}.
var tuning: Dictionary = {}


static func by_id(perk_id: StringName) -> PerkDef:
	return Content.registry(KIND).get_def(perk_id) as PerkDef


## The perks of a tree that can be chosen at one level.
static func at(tree_id: StringName, at_level: int) -> Array[PerkDef]:
	var result: Array[PerkDef] = []
	for def: ContentDef in Content.registry(KIND).all():
		var perk: PerkDef = def as PerkDef
		if perk.tree == tree_id and perk.level == at_level:
			result.append(perk)
	result.sort_custom(func(a: PerkDef, b: PerkDef) -> bool: return String(a.id) < String(b.id))
	return result


## What several perks do together.
static func total(perks: Array[PerkDef], effect: StringName) -> float:
	var multiplies: bool = effect in FACTORS
	var result: float = 1.0 if multiplies else 0.0
	for perk: PerkDef in perks:
		if not perk.effects.has(String(effect)):
			continue
		var strength: float = perk.effects[String(effect)] as float
		result = result * strength if multiplies else result + strength
	return result
