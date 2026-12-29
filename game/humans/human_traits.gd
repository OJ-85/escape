class_name HumanTraits
extends RefCounted
## What sets a human type apart from an infected: the `params` of its definition, with types.
## Every field is explained in docs/features/humans.md.

static var _known: Dictionary[StringName, HumanTraits] = {}

## The side whose lines it speaks, see content/text/humans.csv.
var voice: StringName = &""
## Its clothes, see ArtRig.wear.
var look: StringName = &""
## The picture in its hand.
var holds: StringName = &""

## Carries a torch, see HumanTorch.
var torch: bool = false
## How hard it is to push.
var weight: float = 1.0
## Time from noticing a foe to calling the others, and how far the call reaches.
var call_seconds: float = 1.0
var call_m: float = 14.0

# --- Machines

## The light it carries: {"radius_m", "cone_degrees", "brightness"}. Only on while it is dark.
var lamp: Dictionary = {}
## Sees nothing but what its own lamp shows.
var needs_lamp: bool = false
## How far it turns to and fro, and how fast.
var sweep_degrees: float = 90.0
var sweep_dps: float = 22.0
## Share of each damage type that harms it. A type left out does all of its damage.
var resistance: Dictionary = {}

## A loop that is heard while it has power.
var hum: StringName = &""

# --- People

## Share of its health at which it gives up. 0 never does.
var break_share: float = 0.0
## Chance that it surrenders to the player instead of running.
var surrender_chance: float = 0.0
## What it leaves: {"item", "chance", "min", "max", "held"}. What it holds falls when it gives up.
var drops: Array = []
## Calls the infected this often. 0 never does.
var chant_rest_s: float = 0.0

# --- Hand to hand

## A moveset in content/tuning/humans.json. Everybody has one, for when a foe is close.
var moveset: StringName = &"club"
var damage_type: StringName = DamageInfo.BLUNT
var strike_range_m: float = 1.2
var strike_rest_s: float = 0.8
## Chance to raise the guard when its target swings.
var block_chance: float = 0.0

# --- Guns

## Fields of a WeaponDef that differ from the weapon named in `weapon`. Empty without a gun.
var gun: Dictionary = {}
var burst: int = 1
var burst_rest_s: float = 1.0
## Warning before the first shot: how long it must hold its aim.
var aim_seconds: float = 0.7
var spread_scale: float = 1.0
## Distance it likes to keep from its target.
var near_m: float = 4.0
var far_m: float = 9.0
var takes_cover: bool = false


static func of(def: EnemyDef) -> HumanTraits:
	if not _known.has(def.id):
		_known[def.id] = HumanTraits.new(def)
	return _known[def.id]


func _init(def: EnemyDef) -> void:
	for key: String in def.params:
		if not key in self:
			push_error("%s has an unknown param %s" % [def.id, key])
			continue
		set(key, type_convert(def.params[key], typeof(get(key))))


func has_gun() -> bool:
	return not gun.is_empty()


## The gun as a weapon definition: the player's weapon with this type's own numbers.
func weapon_def() -> WeaponDef:
	var base: WeaponDef = Content.weapons.get_def(StringName(gun["weapon"] as String)) as WeaponDef
	var result: WeaponDef = WeaponDef.new()
	for property: Dictionary in base.get_property_list():
		if (property["usage"] as int) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var field: String = property["name"]
			result.set(field, base.get(field))
	result.populate(gun)
	return result
