class_name ArsenalEffects
extends Node
## What the player's worn gear does, and supplies that work for a while. In the `player` slot,
## after SkillBody, which carries out most of it.

const KEY: StringName = &"arsenal_effects"
## The source of these factors in RunRules.
const RULES: StringName = &"gear"
const LIGHT_SLOT: StringName = &"light"
const TORCH: StringName = &"item.torch"
## Where a lamp keeps its charge in the state of its stack.
const CHARGE: String = "charge"

## Seconds left of each buff at work, by its name in content/tuning/arsenal.json.
var _buffs: Dictionary[StringName, float] = {}
## What the worn items and buffs do now, ready for SkillBody.
var _effects: Dictionary = {}
## The run was saved before lights had to be found.
var _owes_torch: bool = false
var _saveable: Saveable = Saveable.new()

@onready var _player: Node = Components.entity_of(self)
@onready var _inventory: InventoryComponent = InventoryComponent.of(self)
@onready var _skills: SkillBody = SkillBody.of(self)
@onready var _torch: TorchLight = TorchLight.of(_player)


static func of(node: Node) -> ArsenalEffects:
	return Components.find(node, KEY) as ArsenalEffects


static func tuning() -> TuningTable:
	return Content.tuning(&"arsenal")


func _init() -> void:
	_saveable.save_id = &"player.arsenal"
	add_child(_saveable)


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	RunRules.current().set_factors(RULES, {})
	Components.unregister(self, KEY)


func _ready() -> void:
	_skills.extra_sources.append(func() -> Dictionary: return _effects)
	Events.items.equipped.connect(_on_equipped)
	_inventory.changed.connect(_find_lamp)
	if _torch != null:
		_torch.may_light = _may_light
	refresh()


func _physics_process(delta: float) -> void:
	if _owes_torch:
		_give_torch()
	_run_lamp(delta)
	for buff: StringName in _buffs.keys():
		_buffs[buff] -= delta
		if _buffs[buff] <= 0.0:
			_buffs.erase(buff)
			Events.ui.toast_requested.emit(&"arsenal.toast.over", {"item": name_of(buff)})
			refresh()


# --- Buffs


func start(buff: StringName, seconds: float) -> void:
	_buffs[buff] = maxf(seconds, seconds_left(buff))
	refresh()


func seconds_left(buff: StringName) -> float:
	return _buffs.get(buff, 0.0)


func active() -> Array[StringName]:
	return _buffs.keys()


## A buff is called like the item that gives it.
static func name_of(buff: StringName) -> String:
	return Localization.text(StringName("arsenal.%s.name" % buff))


# --- Gear


## Adds up everything that is worn or at work.
func refresh() -> void:
	var sources: Array[Dictionary] = []
	var factors: Dictionary = {}
	for slot: StringName in InventoryComponent.EQUIPMENT_SLOTS:
		var def: ItemDef = ItemDef.of(_inventory.worn(slot))
		if def != null:
			sources.append(def.worn_effects)
			_multiply(factors, def.worn_tuning)
	for buff: StringName in _buffs:
		var data: Dictionary = tuning().table("buffs.%s" % buff)
		sources.append(data.get("effects", {}) as Dictionary)
		_multiply(factors, data.get("tuning", {}) as Dictionary)
	_effects = _add_up(sources)
	RunRules.current().set_factors(RULES, factors)
	_skills.refresh()
	_set_lamp()


func _add_up(sources: Array[Dictionary]) -> Dictionary:
	var result: Dictionary = {}
	for source: Dictionary in sources:
		for effect: String in source:
			result[effect] = PerkDef.combined(sources, StringName(effect))
	return result


func _multiply(into: Dictionary, factors: Dictionary) -> void:
	for path: String in factors:
		into[path] = (into.get(path, 1.0) as float) * (factors[path] as float)


func _on_equipped(entity: Node, slot: StringName, _stack: ItemStack) -> void:
	if entity == _player and slot in InventoryComponent.EQUIPMENT_SLOTS:
		refresh()


# --- The lamp


## How full the battery of the worn lamp is, from 0 to 1, or -1 when it needs none.
func charge() -> float:
	return charge_of(_worn_lamp()) if _lamp().has("seconds") else -1.0


## Each lamp keeps its own charge.
static func charge_of(lamp: ItemStack) -> float:
	return lamp.state.get(CHARGE, 1.0) as float


func _worn_lamp() -> ItemStack:
	return _inventory.worn(LIGHT_SLOT)


func _lamp() -> Dictionary:
	var def: ItemDef = ItemDef.of(_worn_lamp())
	return def.lamp if def != null else {}


func _set_lamp() -> void:
	if _torch == null:
		return
	var lamp: Dictionary = _lamp()
	var senses: TuningTable = Content.tuning(&"senses")
	_torch.radius_m = senses.number("torch.radius_m") * (lamp.get("radius", 1.0) as float)
	_torch.cone_degrees = senses.number("torch.cone_degrees") * (lamp.get("cone", 1.0) as float)
	_torch.brightness = senses.number("torch.brightness") * (lamp.get("brightness", 1.0) as float)
	_torch.carrier_exposure = (
		senses.number("torch.carrier_exposure") * (lamp.get("carrier_exposure", 1.0) as float)
	)
	_torch.uv = lamp.get("uv", 0.0) as float
	var colour: String = lamp.get("color", "") as String
	_torch.set_colour(Color(colour) if colour != "" else TorchLight.COLOUR)
	_torch.refresh()
	_find_lamp()


## A light in the backpack counts, because switching it on puts it on.
func _find_lamp() -> void:
	if _torch != null:
		_torch.available = _worn_lamp() != null or _carried_lamp() >= 0


## The place in the backpack of the first thing that gives light, or -1.
func _carried_lamp() -> int:
	for index: int in _inventory.backpack.size():
		var def: ItemDef = ItemDef.of(_inventory.backpack.at(index))
		if def != null and def.equip_slot == LIGHT_SLOT:
			return index
	return -1


## Puts on a lamp and gives it a battery, if that is what it takes to have light.
func _may_light() -> bool:
	if _worn_lamp() == null:
		var place: int = _carried_lamp()
		if place < 0 or not _inventory.equip(_inventory.backpack, place):
			_say(&"arsenal.toast.no_lamp")
			return false
	return charge() != 0.0 or _load_battery()


func _run_lamp(delta: float) -> void:
	var lamp: Dictionary = _lamp()
	var seconds: float = lamp.get("seconds", 0.0) as float
	if _torch == null or seconds <= 0.0:
		return
	if not _torch.enabled:
		if not lamp.has("battery"):
			_set_charge(charge() + tuning().number("lamp.refill_per_second") * delta)
		return
	_set_charge(charge() - delta / seconds)
	if charge() <= 0.0 and not _load_battery():
		_torch.switch(false)


func _set_charge(share: float) -> void:
	_worn_lamp().state[CHARGE] = clampf(share, 0.0, 1.0)


## Puts a carried battery into the empty worn lamp.
func _load_battery() -> bool:
	var battery: StringName = StringName(_lamp().get("battery", "") as String)
	if battery == &"":
		_say(&"arsenal.toast.lamp_empty")
		return false
	if not _inventory.spend(battery, 1):
		_say(&"arsenal.toast.no_battery")
		return false
	_set_charge(1.0)
	_say(&"arsenal.toast.new_battery", {"count": _inventory.count_of(battery)})
	return true


func _say(key: StringName, values: Dictionary = {}) -> void:
	Events.ui.toast_requested.emit(key, values)


## A run from before lights had to be found keeps its light.
func _give_torch() -> void:
	_owes_torch = false
	if _worn_lamp() == null and _carried_lamp() < 0:
		_inventory.equipment.add(ItemStack.create(TORCH))


# --- Saving


func save_state() -> Dictionary:
	var left: Dictionary = {}
	for buff: StringName in _buffs:
		left[String(buff)] = _buffs[buff]
	return {"buffs": left}


func load_state(state: Dictionary) -> void:
	_buffs.clear()
	var left: Dictionary = state["buffs"]
	for buff: String in left:
		if tuning().table("buffs").has(buff):
			_buffs[StringName(buff)] = left[buff] as float
	# The charge was kept here when everybody still had a light from the start.
	_owes_torch = state.has("charge")
	refresh()
