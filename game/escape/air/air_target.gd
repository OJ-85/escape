class_name AirTarget
extends Node2D
## A place on the helicopter that the infected tear at. They look for prey among people, so it
## counts as one for as long as the night lasts.

const RADIUS: float = 30.0

## `func(amount: float) -> void`
var on_hit: Callable = Callable()


func _init() -> void:
	add_to_group(Groups.ENTITY)
	add_child(LevelBody.new())
	var health: HealthComponent = HealthComponent.new()
	health.modifiers.append(_pass_on)
	add_child(health)
	var box: Hurtbox = Hurtbox.new()
	box.team = Groups.PLAYER
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = RADIUS
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = circle
	box.add_child(shape)
	add_child(box)


func set_active(active: bool) -> void:
	if active and not is_in_group(Groups.HUMAN):
		add_to_group(Groups.HUMAN)
	elif not active and is_in_group(Groups.HUMAN):
		remove_from_group(Groups.HUMAN)


## The hull is one, whichever part of it is hit, so nothing is lost here.
func _pass_on(info: DamageInfo) -> void:
	if info.amount > 0.0 and on_hit.is_valid() and is_in_group(Groups.HUMAN):
		on_hit.call(info.amount)
	info.amount = 0.0
