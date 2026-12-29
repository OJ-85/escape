class_name CantorFervour
extends Node
## What the hum of a Cantor does to another infected. It wears off soon after the hum stops.

const NAME: String = "CantorFervour"
## How the body shows it, as a factor on its colours.
const GLOW: Color = Color(1.28, 1.16, 1.02)

var seconds_left: float = 0.0
var speed: float = 1.0
var damage_taken: float = 1.0

var _infected: Infected = null


static func of(infected: Infected) -> CantorFervour:
	return infected.get_node_or_null(NAME) as CantorFervour


## Starts it, or makes it last longer. `cantor` is the definition of who hums.
static func give(infected: Infected, cantor: EnemyDef) -> void:
	var fervour: CantorFervour = of(infected)
	if fervour == null:
		fervour = CantorFervour.new()
		fervour.name = NAME
		fervour._infected = infected
		fervour.speed = cantor.param("fervour_speed")
		fervour.damage_taken = cantor.param("fervour_damage_taken")
		infected.add_child(fervour)
	fervour.seconds_left = cantor.param("fervour_seconds")


func _enter_tree() -> void:
	_infected.speed_modifiers.append(_speed_factor)
	HealthComponent.of(_infected).modifiers.append(_soften)
	_show(GLOW)


func _exit_tree() -> void:
	_infected.speed_modifiers.erase(_speed_factor)
	var health: HealthComponent = HealthComponent.of(_infected)
	if health != null:
		health.modifiers.erase(_soften)
	_show(Color.WHITE)


func _physics_process(delta: float) -> void:
	seconds_left -= delta
	if seconds_left <= 0.0 or _infected.state == Infected.State.DEAD:
		queue_free()


func _speed_factor() -> float:
	return speed


func _soften(info: DamageInfo) -> void:
	info.amount *= damage_taken


## The colours only, because the transparency belongs to the rig.
func _show(colour: Color) -> void:
	for child: Node in _infected.get_children():
		var rig: ArtRig = child as ArtRig
		if rig != null:
			rig.modulate = Color(colour, rig.modulate.a)
