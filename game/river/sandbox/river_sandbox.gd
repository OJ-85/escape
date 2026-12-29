class_name RiverSandbox
extends Sandbox
## A jetty, and a trip on the river that begins at once. The console command `river` starts
## the others.

@export var course: StringName = &"night"
@export var blackout: bool = false
@export var storm: bool = false


func _ready() -> void:
	super()
	if blackout:
		Debug.execute("river blackout")
	if storm:
		Debug.execute("river storm")
	elif RiverStorms.is_storm(GameClock.day()):
		GameClock.set_time(GameClock.day() + 1, start_hour)
	# A run brings its own weather. A sandbox has to ask for it.
	world.add_child(WeatherSystem.new())
	RiverRun.current(get_tree()).start(course)


## `at` is a place on the course in metres from its corner, and `look` a heading in degrees.
func golden_setup(params: Dictionary) -> void:
	super(params)
	var run: RiverRun = RiverRun.current(get_tree())
	var at: Array = params["at"]
	var place: Vector2 = Vector2(at[0] as float, at[1] as float) * Units.PER_METRE
	run.boat.global_position = run.course.bounds().position + place
	run.boat.motor.heading = deg_to_rad(params.get("look", 0.0) as float)
	player.global_position = run.boat.global_position
	WorldStreamer.current(get_tree()).load_now(player.global_position)
	(player as PlayerController).camera.reset_smoothing()
