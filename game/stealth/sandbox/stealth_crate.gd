class_name StealthCrate
extends SandboxWall
## Something low that hides whoever crouches behind it. It blocks the way, but neither sight
## nor light.


func _ready() -> void:
	super()
	var body: LevelBody = LevelBody.of(self)
	body.category = Layers.Category.LOW
	collision_layer = Layers.bit(Layers.Category.LOW, body.level)
	_occluder.occluder = null
	_visual.color = Color(0.42, 0.36, 0.26)
