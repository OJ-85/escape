class_name MilitaryPost
extends HumanSpawn
## A `post` marker: like `spawn`, for machines whose direction matters. `facing` is the middle
## of the sweep in degrees, where 0 is right and 90 is down.


func _ready() -> void:
	var is_known: bool = Services.save.has_state(_marker.save_id)
	super()
	var unit: HumanUnit = _find_unit()
	if unit != null and not is_known and _marker.props.has("facing"):
		unit.global_rotation = deg_to_rad(_marker.text("facing").to_float())
