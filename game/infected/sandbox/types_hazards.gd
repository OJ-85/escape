extends Sandbox
## Gas on the left and acid on the right, with somebody standing in each.

const PLACES: Array[Vector2] = [Vector2(150, 150), Vector2(400, 150)]


func _ready() -> void:
	super()
	GasCloud.release(get_tree(), PLACES[0], Layers.Level.STREET)
	AcidPool.spill(get_tree(), PLACES[1], Layers.Level.STREET)
	for place: Vector2 in PLACES:
		var rig: ArtRig = (load("res://game/art/rig/player_rig.tscn") as PackedScene).instantiate()
		rig.position = place
		world.level_container(Layers.Level.STREET).add_child(rig)
