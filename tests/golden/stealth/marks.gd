extends HumansSandbox
## Every kind of mark at once: suspicious, searching, hunting, one behind the player's back, and
## the eye of a crouching player.

const AWARE: float = 0.55

var _guards: Array[Node2D] = []


func golden_setup(params: Dictionary) -> void:
	super(params)
	add_to_group(&"senses_presented")
	_guards = [
		add_enemy(&"enemy.husk", Vector2(-5, -2)),
		add_enemy(&"enemy.husk", Vector2(-4, 0)),
		add_enemy(&"enemy.husk", Vector2(-5, 2)),
		add_enemy(&"enemy.husk", Vector2(-15, 1)),
	]
	InfectedSystem.current(get_tree()).set_physics_process(false)
	Input.action_press(&"crouch")
	# The view would still be on its way closer, and how far depends on what was drawn before.
	Settings.set_value(CombatCamera.SETTING, false)


func _exit_tree() -> void:
	Input.action_release(&"crouch")
	Settings.reset_to_default(CombatCamera.SETTING)


func _physics_process(_delta: float) -> void:
	for guard: Node2D in _guards:
		var infected: Infected = guard as Infected
		infected.perception.target = player
		infected.perception.awareness = AWARE
		infected.perception.sees_target = true
	if _guards.is_empty():
		return
	var system: StealthSystem = StealthSystem.current(get_tree())
	if system.watcher_of(_guards[1]) != null and (_guards[1] as Infected).state == 1:
		(_guards[1] as Infected).set_state(Infected.State.INVESTIGATE)
		system.watcher_of(_guards[1]).wary_seconds = 99.0
		(_guards[2] as Infected).set_state(Infected.State.CHASE)
