class_name Layers
extends RefCounted
## Physics, navigation and light layers. See docs/contracts/layers.md.
##
## Every physics category exists once per height level, so things on different levels never
## touch. Always build layers and masks with these functions, never with raw numbers.

enum Level { BELOW = 0, STREET = 1, ROOF = 2 }

enum Category {
	SOLID,  ## Walls. Blocks movement, sight, light and projectiles.
	LOW,  ## Fences, cars. Blocks movement only. Can be vaulted.
	VEIL,  ## Smoke, tall crops. Blocks sight only.
	GAP,  ## Roof edges and holes. Blocks walking, crossed by traversal moves.
	PLAYER,
	NPC,  ## Infected, humans and animals.
	PROP,  ## Thrown and pushed objects, projectiles.
	HURTBOX,
	INTERACTABLE,
	ZONE,  ## Areas with rules, such as den air, gas or safe light.
}

enum NavKind {
	WALK,
	VAULT,  ## Links across LOW obstacles.
	CLIMB,  ## Links that change level.
}

const LEVEL_COUNT: int = 3
const CATEGORY_COUNT: int = 10
const LEVEL_NAMES: Array[StringName] = [&"below", &"street", &"roof"]
## Drawing order. Children of a level may use z_index offsets of up to 49 either way.
const Z_PER_LEVEL: int = 100


static func bit(category: Category, level: Level) -> int:
	return 1 << (level * CATEGORY_COUNT + category)


static func mask(categories: Array[Category], level: Level) -> int:
	var result: int = 0
	for category: Category in categories:
		result |= bit(category, level)
	return result


## Navigation layer bit for regions, links and agents.
static func nav_bit(kind: NavKind, level: Level) -> int:
	return 1 << (level * NavKind.size() + kind)


## Bit for CanvasItem.light_mask, both cull masks of Light2D, and occluder masks.
## The street has the first bit, because that is what the engine gives every new node.
static func light_bit(level: Level) -> int:
	match level:
		Level.BELOW:
			return 2
		Level.ROOF:
			return 4
	return 1


static func z_for(level: Level) -> int:
	return (level - Level.STREET) * Z_PER_LEVEL


static func level_from_name(level_name: StringName) -> Level:
	var index: int = LEVEL_NAMES.find(level_name)
	if index < 0:
		push_error("Unknown height level: %s" % level_name)
		return Level.STREET
	return index as Level
