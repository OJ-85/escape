extends "res://game/viral/sandbox/viral.gd"
## The yard as in a real run, with visions, screen effects and a mutation to pick.


func _ready() -> void:
	super()
	Extensions.attach(&"play_systems", self)
	Debug.execute("glyphs keyboard")
	Debug.execute("viral 30")


func golden_setup(params: Dictionary) -> void:
	super(params)
	# The next picture must not start paused.
	tree_exiting.connect(GameFlow.force.bind(GameFlow.State.PLAYING))
	ViralLoad.of(player).refresh()
	for node: Node in get_children():
		if node is ViralScreen:
			(node as ViralScreen).snap()
		if node is ViralChoiceLayer:
			(node as ViralChoiceLayer).open()
