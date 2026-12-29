class_name ViralBites
extends Node
## Turns some blows of the infected into bites, and lets every bite that lands raise the load.

## A bite broke the skin. Emitted after the load has risen.
signal bitten

const INFECTED_TEAM: StringName = &"infected"
## Key in DamageInfo.meta that infected put their type under.
const META_ENEMY: StringName = &"enemy"

var _pause: float = 0.0

@onready var _load: ViralLoad = get_parent() as ViralLoad


func _ready() -> void:
	var health: HealthComponent = HealthComponent.of(self)
	# Last in line: guards, boards and armour have had their say.
	health.modifiers.append(_maybe_bite)
	health.damaged.connect(_on_damaged)


func _physics_process(delta: float) -> void:
	_pause = maxf(_pause - delta, 0.0)


## Changes the type of the hit, so that bites also bleed like bites.
func _maybe_bite(info: DamageInfo) -> void:
	if info.type == DamageInfo.BITE or not _breaks_skin(info):
		return
	var chances: Dictionary = ViralLoad.tuning().table("bite.chance_by_enemy")
	var enemy: String = String(info.meta.get(META_ENEMY, &"") as StringName)
	if chances.has(enemy) and Rng.stream(&"viral").randf() < (chances[enemy] as float):
		info.type = DamageInfo.BITE


func _on_damaged(info: DamageInfo) -> void:
	# A crawler that holds on bites again and again, but infects once per grip.
	if _pause > 0.0 or info.type != DamageInfo.BITE or not _breaks_skin(info):
		return
	_pause = ViralLoad.tuning().number("bite.repeat_seconds")
	_load.add(ViralLoad.tuning().number("bite.points"))
	bitten.emit()
	Events.ui.toast_requested.emit(&"viral.toast.bitten", {})


func _breaks_skin(info: DamageInfo) -> bool:
	var is_blocked: bool = info.meta.has(CombatDamage.META_BLOCKED)
	return info.team == INFECTED_TEAM and info.amount > 0.0 and not is_blocked
