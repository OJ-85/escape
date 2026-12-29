extends Sandbox
## A yard with a fence, a dark shed and a sleeper, to try the hints of the tutorial.


func _ready() -> void:
	super()
	world.add_child(TutorialSystem.new())
