class_name GasCloud
extends InfectedHazard
## Gas from a burst infected. It raises the Viral Load of everybody who breathes it. A respirator
## keeps it out. Anything may release one: `GasCloud.release(tree, position, level)`.

const RESPIRATOR: StringName = &"item.respirator"
const DEFAULT: float = -1.0


## The size and the time come from the tuning file unless they are given.
static func release(
	tree: SceneTree,
	at: Vector2,
	level: Layers.Level,
	size_m: float = DEFAULT,
	for_seconds: float = DEFAULT
) -> GasCloud:
	var world: WorldRoot = WorldRoot.current(tree)
	if world == null:
		return null
	var numbers: TuningTable = Content.tuning(&"infected_types")
	var cloud: GasCloud = GasCloud.new()
	cloud.radius_m = size_m if size_m > 0.0 else numbers.number("gas.radius_m")
	cloud.seconds_left = for_seconds if for_seconds > 0.0 else numbers.number("gas.seconds")
	world.spawn(cloud, at, level)
	return cloud


static func is_protected(entity: Node) -> bool:
	var inventory: InventoryComponent = InventoryComponent.of(entity)
	var mask: ItemStack = inventory.worn(&"head") if inventory != null else null
	return mask != null and mask.item_id == RESPIRATOR


func _ready() -> void:
	_voice = Services.audio.play_on(&"sfx.infected.gas", self)
	_add_cloud(Color(0.62, 0.62, 0.3, 0.34), 46, 2.2, 3.2, 44)
	_add_cloud(Color(0.42, 0.44, 0.22, 0.4), 26, 1.5, 2.4, DRAW_ORDER)


func _touch(box: Hurtbox, seconds: float) -> void:
	var meter: MeterComponent = MeterComponent.of(box, MeterComponent.VIRAL_LOAD)
	if meter != null and not is_protected(box):
		meter.value += _tuning.number("gas.viral_load_per_second") * seconds
