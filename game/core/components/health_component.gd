class_name HealthComponent
extends Node
## Health of an entity. Damage arrives as DamageInfo, usually through a Hurtbox.

signal changed(health: float, max_health: float)
signal damaged(info: DamageInfo)
signal died(info: DamageInfo)

const KEY: StringName = &"health"

@export var max_health: float = 100.0:
	set = _set_max_health
@export var invulnerable: bool = false

var health: float = 0.0
## Called in order with the DamageInfo before it is applied. Armour, block and perks go here.
var modifiers: Array[Callable] = []


static func of(node: Node) -> HealthComponent:
	return Components.find(node, KEY) as HealthComponent


func _init() -> void:
	health = max_health


func _enter_tree() -> void:
	Components.register(self, KEY)


func _exit_tree() -> void:
	Components.unregister(self, KEY)


func is_dead() -> bool:
	return health <= 0.0


## Returns the health really lost.
func apply_damage(info: DamageInfo) -> float:
	if invulnerable or is_dead():
		return 0.0
	for modifier: Callable in modifiers:
		modifier.call(info)
	var lost: float = clampf(info.amount, 0.0, health)
	info.amount = lost
	if lost <= 0.0:
		return 0.0
	health -= lost
	changed.emit(health, max_health)
	damaged.emit(info)
	var entity: Node = Components.entity_of(self)
	Events.combat.entity_damaged.emit(entity, info)
	if is_dead():
		died.emit(info)
		Events.combat.entity_died.emit(entity, info)
	return lost


## Does nothing for the dead. Use revive for that.
func heal(amount: float) -> void:
	if is_dead() or amount <= 0.0:
		return
	var gained: float = minf(amount, max_health - health)
	health += gained
	changed.emit(health, max_health)
	Events.combat.entity_healed.emit(Components.entity_of(self), gained)


func revive(to_health: float) -> void:
	health = clampf(to_health, 1.0, max_health)
	changed.emit(health, max_health)


func save_state() -> Dictionary:
	return {"health": health, "max_health": max_health}


func load_state(state: Dictionary) -> void:
	max_health = state["max_health"] as float
	health = state["health"] as float
	changed.emit(health, max_health)


## Keeps the share of health, so raising the maximum never leaves the entity wounded.
func _set_max_health(value: float) -> void:
	var share: float = health / max_health if max_health > 0.0 else 1.0
	max_health = maxf(value, 1.0)
	health = max_health * share
	changed.emit(health, max_health)
