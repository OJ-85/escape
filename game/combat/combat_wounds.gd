class_name CombatWounds
extends Node
## Bleeding and fractures. Hits cause them by chance; treatment or time ends them.

const KEY: StringName = &"combat_wounds"
const BLEEDING: StringName = &"bleeding"
const FRACTURE: StringName = &"fracture"
const ALL: Array[StringName] = [BLEEDING, FRACTURE]

## Factor on the chance that a hit opens a wound. For perks and gear.
var chance_scale: float = 1.0
## Factor on the health lost to bleeding.
var bleed_scale: float = 1.0
## Who gets the credit when the bleeding kills.
var culprit: Node = null

var _active: Dictionary[StringName, bool] = {}
var _bleed_left: float = 0.0
var _until_tick: float = 0.0
var _health: HealthComponent = null


static func of(node: Node) -> CombatWounds:
	return Components.find(node, KEY) as CombatWounds


func _enter_tree() -> void:
	Components.register(self, KEY)


func _ready() -> void:
	_health = HealthComponent.of(self)
	if _health == null:
		push_error("%s needs a HealthComponent" % get_path())
		return
	_health.damaged.connect(_on_damaged)
	_health.died.connect(func(_info: DamageInfo) -> void: treat_all())
	CombatBody.add_speed_modifier(Components.entity_of(self), speed_multiplier)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func _physics_process(delta: float) -> void:
	if not has(BLEEDING):
		return
	_bleed_left -= delta
	_until_tick -= delta
	if _until_tick <= 0.0:
		var tick: float = _number("bleeding.tick_seconds")
		_until_tick += tick
		var amount: float = _number("bleeding.damage_per_second") * tick * bleed_scale
		var info: DamageInfo = DamageInfo.create(amount, CombatDamage.BLEED)
		# Named only at the end, or every drop would tell it where the culprit is.
		if amount >= _health.health and is_instance_valid(culprit):
			info.source = culprit
			info.team = &"player" if culprit.is_in_group(Groups.PLAYER) else &""
		_health.apply_damage(info)
	if _bleed_left <= 0.0:
		treat(BLEEDING)


func has(wound: StringName) -> bool:
	return _active.has(wound)


## A new cut on a bleeding body starts the time again but does not bleed faster.
func inflict(wound: StringName) -> void:
	if not wound in ALL:
		push_error("Unknown wound: %s" % wound)
		return
	if wound == BLEEDING:
		_bleed_left = _number("bleeding.seconds")
	if has(wound):
		return
	if wound == BLEEDING:
		_until_tick = _number("bleeding.tick_seconds")
	_active[wound] = true
	Events.combat.wound_changed.emit(Components.entity_of(self), wound, true)


## Returns false when there was nothing to treat, so that no bandage is wasted.
func treat(wound: StringName) -> bool:
	if not _active.erase(wound):
		return false
	Events.combat.wound_changed.emit(Components.entity_of(self), wound, false)
	return true


func treat_all() -> void:
	for wound: StringName in ALL:
		treat(wound)


func speed_multiplier() -> float:
	return _number("fracture.speed") if has(FRACTURE) else 1.0


func save_state() -> Dictionary:
	return {"bleeding_seconds": _bleed_left if has(BLEEDING) else 0.0, "fracture": has(FRACTURE)}


func load_state(state: Dictionary) -> void:
	treat_all()
	var bleeding_seconds: float = state["bleeding_seconds"] as float
	if bleeding_seconds > 0.0:
		inflict(BLEEDING)
		_bleed_left = bleeding_seconds
	if state["fracture"] as bool:
		inflict(FRACTURE)


func _on_damaged(info: DamageInfo) -> void:
	if _health.is_dead() or info.meta.has(CombatDamage.META_BLOCKED):
		return
	for wound: StringName in ALL:
		var chance: float = CombatDamage.wound_chance(info.type, wound, info.amount) * chance_scale
		if chance > 0.0 and Rng.stream(&"combat").randf() < chance:
			inflict(wound)


func _number(key: String) -> float:
	return CombatDamage.tuning().number("wounds." + key)
