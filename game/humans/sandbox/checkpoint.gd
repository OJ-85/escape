extends HumansSandbox
## A Containment Authority checkpoint at night: a searchlight, a turret, a drone and troopers
## with torches. The player starts in the dark, outside.


func _ready() -> void:
	super()
	var light: HumanMachine = (
		add_enemy(&"enemy.fca_searchlight", Vector2(5.5, -3.5)) as HumanMachine
	)
	light.global_rotation = deg_to_rad(165.0)
	var turret: HumanUnit = add_enemy(&"enemy.fca_turret", Vector2(1.4, 0.4)) as HumanUnit
	turret.global_rotation = PI
	var drone: HumanUnit = add_enemy(&"enemy.fca_drone", Vector2(1.5, 2.6)) as HumanUnit
	drone.global_rotation = deg_to_rad(200.0)
	drone.route = [Vector2(0, 80), Vector2(-352, 192), Vector2(-352, -192), Vector2(-32, -160)]
	for at_m: Vector2 in [Vector2(1, -3), Vector2(4.5, 0)]:
		add_enemy(&"enemy.fca_trooper", at_m)
