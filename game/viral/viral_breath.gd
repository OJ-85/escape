class_name ViralBreath
extends Node
## Breathing den air or gas: the load rises, or the filter of a worn respirator is used up
## instead. A GasCloud raises the load itself for those without a respirator, so this adds its
## share only once the filter is spent.

signal coughed

const RESPIRATOR: StringName = &"item.respirator"
## Seconds between two looks for gas.
const SNIFF_SECONDS: float = 0.25
const HEAD: StringName = &"head"
## Seconds of use left, in ItemStack.state. Missing means a new filter.
const FILTER: String = "filter_seconds"

## What is in the air where the player stands, in points per second.
var strength: float = 0.0

var _gas: float = 0.0
var _until_sniff: float = 0.0
var _warned: bool = false
var _until_cough: float = 0.0

@onready var _load: ViralLoad = get_parent() as ViralLoad
@onready var _player: Node2D = Components.entity_of(self) as Node2D
@onready var _health: HealthComponent = HealthComponent.of(self)


## The share of the filter that is left, from 0 to 1.
static func filter_left(stack: ItemStack) -> float:
	var full: float = ViralLoad.tuning().number("air.filter_seconds")
	return clampf((stack.state.get(FILTER, full) as float) / full, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_until_sniff -= delta
	if _until_sniff <= 0.0:
		_until_sniff = SNIFF_SECONDS
		_gas = _gas_strength()
	var place: Vector2 = _player.global_position
	var air: float = ViralAir.strength_at(get_tree(), place, LevelBody.level_of(self))
	strength = maxf(air, _gas)
	if strength <= 0.0 or _health.is_dead():
		_warned = false
		return
	var mask: ItemStack = respirator()
	if mask != null and strength <= _load.effect(&"light_air"):
		return
	if mask == null or filter_left(mask) <= 0.0:
		_cough(delta)
	if mask == null:
		_load.add(air * delta)
	elif filter_left(mask) <= 0.0:
		_load.add(strength * delta)
	else:
		_use_filter(mask, delta)


## The respirator on the player's face, or null.
func respirator() -> ItemStack:
	var inventory: InventoryComponent = InventoryComponent.of(self)
	var worn: ItemStack = inventory.worn(HEAD) if inventory != null else null
	return worn if worn != null and worn.item_id == RESPIRATOR else null


func is_protected() -> bool:
	var mask: ItemStack = respirator()
	return mask != null and filter_left(mask) > 0.0


## Only a sound. Infected do not hear it.
func _cough(delta: float) -> void:
	_until_cough -= delta
	if _until_cough <= 0.0:
		_until_cough = ViralLoad.tuning().number("air.cough_seconds") * randf_range(0.7, 1.5)
		coughed.emit()
		Services.audio.play_at(
			&"sfx.viral.cough", _player.global_position, LevelBody.level_of(self)
		)


func _use_filter(mask: ItemStack, delta: float) -> void:
	var tuning: TuningTable = ViralLoad.tuning()
	var full: float = tuning.number("air.filter_seconds")
	mask.state[FILTER] = maxf((mask.state.get(FILTER, full) as float) - delta, 0.0)
	var left: float = filter_left(mask)
	if left <= 0.0:
		Events.ui.toast_requested.emit(&"viral.toast.filter_spent", {})
	elif left <= tuning.number("air.filter_low_share") and not _warned:
		_warned = true
		Events.ui.toast_requested.emit(&"viral.toast.filter_low", {})


## Points per second of the gas around the player.
func _gas_strength() -> float:
	for node: Node in get_tree().get_nodes_in_group(Groups.ENTITY):
		if not node is GasCloud:
			continue
		for box: Hurtbox in (node as GasCloud).victims():
			if Components.entity_of(box) == _player:
				return Content.tuning(&"infected_types").number("gas.viral_load_per_second")
	return 0.0
