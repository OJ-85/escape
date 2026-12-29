extends Sandbox
## The test region, laid out from `run_seed`, with the player at its start.

@export var region_id: StringName = &"region.sandbox.town"

var plan: RegionPlan = null
var fill: RegionFill = null


func _ready() -> void:
	plan = RegionGenerator.generate(RegionDef.find(region_id), run_seed)
	fill = RegionFill.new(plan, run_seed)
	RegionBuilder.build(fill, self)
	player_position = plan.cell_to_world(plan.start_cell())
	super()
	WorldStreamer.current(get_tree()).load_now(player_position)
