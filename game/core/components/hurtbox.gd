class_name Hurtbox
extends Area2D
## The part of an entity that can be hit. Passes damage on to its HealthComponent.

signal hurt(info: DamageInfo)

@export var team: StringName = &""
## Body part, such as &"legs" or &"head". Empty means the torso.
@export var limb: StringName = &""
@export var damage_multiplier: float = 1.0
## Turned off during a dodge, for example.
@export var enabled: bool = true


func _ready() -> void:
	monitoring = false
	collision_mask = 0
	LevelBody.follow(self, _apply_level)


## Returns true when the hit was accepted, even if armour then removed all of its damage.
func receive(info: DamageInfo) -> bool:
	if not enabled or info.level != LevelBody.level_of(self):
		return false
	info.limb = limb
	info.amount *= damage_multiplier
	var health: HealthComponent = HealthComponent.of(self)
	if health != null:
		if health.is_dead():
			return false
		health.apply_damage(info)
	hurt.emit(info)
	return true


func _apply_level(level: Layers.Level) -> void:
	collision_layer = Layers.bit(Layers.Category.HURTBOX, level)
