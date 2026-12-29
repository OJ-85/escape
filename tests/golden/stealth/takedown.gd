extends HumansSandbox
## The offer to take down a husk that looks the other way.


func golden_setup(params: Dictionary) -> void:
	super(params)
	Debug.execute("glyphs keyboard")
	add_enemy(&"enemy.husk", Vector2(-4, 0)).global_rotation = 0.0
	InfectedSystem.current(get_tree()).set_physics_process(false)
	Input.action_press(&"crouch")


func _exit_tree() -> void:
	Input.action_release(&"crouch")
