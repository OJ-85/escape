class_name PhotoSandbox
extends Sandbox
## A yard with some of the Pale in it, for taking pictures of them.


func _ready() -> void:
	super()
	var system: InfectedSystem = InfectedSystem.current(get_tree())
	for at: Vector2 in [Vector2(3.0, -1.0), Vector2(4.5, 1.5), Vector2(-3.5, 2.0)]:
		system.spawn(&"enemy.husk", at * Units.m(1.0), Layers.Level.STREET, &"", true)


## Goes through the pause menu, as a player does.
func open_photo() -> PhotoScreen:
	var menu: UiPauseMenu = world.find_children("*", "UiPauseMenu", true, false)[0]
	menu.open()
	for button: Node in menu.screen.find_children("*", "Button", true, false):
		if (button as Button).text == "photo.title":
			(button as Button).pressed.emit()
	return menu.screen.top() as PhotoScreen


## `params.look`, `params.frame`, `params.zoom` and `params.tilt` in degrees.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	super(params)
	Debug.execute("glyphs keyboard")
	# The sandbox has to have been drawn once, as before any pause.
	for _frame: int in 10:
		await get_tree().process_frame
	var screen: PhotoScreen = open_photo()
	screen.choose(&"photo.look", StringName(params.get("look", "plain") as String))
	screen.choose(&"photo.frame", StringName(params.get("frame", "none") as String))
	screen.choose(&"photo.tilt", int(params.get("tilt", 0.0) as float))
	screen.choose(&"photo.edges", params.get("edges", false))
	screen.view.zoom_by(params.get("zoom", 1.0) as float)
	screen.view.pan(Vector2(params.get("pan", 0.0) as float, 0.0))
