class_name DeathSandbox
extends Sandbox
## Shows the backpack of someone who fell, or with `params.screen` the screen after a death.


func _ready() -> void:
	super()
	var stacks: Array[ItemStack] = [ItemStack.create(&"item.scrap", 5)]
	LostBackpack.spawn(world, stacks, Vector2(80, 0), Layers.Level.STREET)


func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	super(params)
	if params.get("screen", false) as bool:
		add_child(DeathScreen.new())


func _exit_tree() -> void:
	RunMode.current().set_mode(RunMode.STANDARD)
