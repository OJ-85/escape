extends HumansSandbox
## Open ground at night under two searchlights, with little to hide behind. A trooper stands by.
## To cross it, walk behind a beam and wait behind a wall when it comes back.

const LIGHTS_M: Array[Vector2] = [Vector2(-9, -13), Vector2(9, -13)]

var lights: Array[HumanMachine] = []


func _ready() -> void:
	super()
	for at_m: Vector2 in LIGHTS_M:
		var light: HumanMachine = add_enemy(&"enemy.line_searchlight", at_m) as HumanMachine
		light.global_rotation = PI / 2.0
		lights.append(light)
	add_enemy(&"enemy.fca_trooper", Vector2(0, -14)).global_rotation = -PI / 2.0
