class_name ArsenalEffects
extends Node
## What the player's worn gear does, and supplies that work for a while. In the `player` slot,
## after SkillBody, which carries out most of it.

const KEY: StringName = &"arsenal_effects"
## The source of these factors in RunRules.
const RULES: StringName = &"gear"
const LIGHT_SLOT: StringName = &"light"

## Seconds left of each buff at work, by its name in content/tuning/arsenal.json.
var _buffs: Dictionary[StringName, float] = {}
## What the worn items and buffs do now, ready for SkillBody.
var _effects: Dictionary = {}
var _charge: float = 1.0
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
	refresh()


func _physics_process(delta: float) -> void:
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
	return _charge if _lamp().has("seconds") else -1.0


func _lamp() -> Dictionary:
	var def: ItemDef = ItemDef.of(_inventory.worn(LIGHT_SLOT))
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


func _run_lamp(delta: float) -> void:
	var seconds: float = _lamp().get("seconds", 0.0) as float
	if _torch == null or seconds <= 0.0 or not _torch.enabled:
		var pace: float = tuning().number("lamp.refill_per_second")
		_charge = minf(_charge + pace * delta, 1.0)
		return
	_charge = maxf(_charge - delta / seconds, 0.0)
	if _charge <= 0.0:
		_torch.switch(false)
		Events.ui.toast_requested.emit(&"arsenal.toast.lamp_empty", {})


# --- Saving


func save_state() -> Dictionary:
	var left: Dictionary = {}
	for buff: StringName in _buffs:
		left[String(buff)] = _buffs[buff]
	return {"buffs": left, "charge": _charge}


func load_state(state: Dictionary) -> void:
	_buffs.clear()
	var left: Dictionary = state["buffs"]
	for buff: String in left:
		if tuning().table("buffs").has(buff):
			_buffs[StringName(buff)] = left[buff] as float
	_charge = state["charge"] as float
	refresh()
