class_name SignalSandbox
extends Sandbox
## Channel 9 in the last night of the Signal route, with everything prepared. Use the
## transmitter to go on the air. `signal` in the console steers the broadcast. A sandbox is not
## a run, so this also shows the ending, as the flow service would.

## Where the player stands: in the transmitter room.
const ROOM: Vector2i = Vector2i(34, 11)
## About when the evidence is together.
const DAY: int = 38
## About what somebody has who got as far as the evidence.
const GEAR: Array[String] = [
	"perk perk.thick_skin",
	"equip item.kevlar_vest",
	"equip item.riot_helmet",
	"equip item.fire_axe",
	"equip item.shotgun",
	"rounds",
	"give item.shells 80",
	"give item.wood 40",
	"give item.scrap 10",
	"give item.electronics 4",
	"give item.bandage 5",
	"give item.first_aid_kit 4",
]

## The ending screen, once there is one.
var ending: Node = null


func _ready() -> void:
	GameClock.set_time(DAY, start_hour)
	var mast: MapLocation = $Mast as MapLocation
	player_position = mast.cell_to_world(ROOM)
	super()
	Events.progress.ending_reached.connect(_on_ending_reached)
	for command: String in GEAR:
		Debug.execute(command)
	WorldStreamer.current(get_tree()).load_now(player_position)
	SignalSystem.current(get_tree()).find_mast()
	Debug.execute("signal ready")
	# Visitors of an ordinary night would come in before the siege begins.
	var director: NightDirector = NightDirector.current(get_tree())
	director.begin_night(SignalNight.quiet(director.conditions()))


func _on_ending_reached(ending_id: StringName) -> void:
	if ending != null:
		return
	GameFlow.force(GameFlow.State.ENDING)
	world.process_mode = Node.PROCESS_MODE_DISABLED
	ending = Extensions.pick(&"scenes", &"ending").create() as Node
	if ending.has_method(&"ending_setup"):
		ending.call(&"ending_setup", ending_id)
	add_child(ending)


## `start` puts the first reel on, so that the panel of the siege shows.
func golden_setup(params: Dictionary) -> void:
	UiGallery.stretch(get_viewport())
	super(params)
	if params.get("start", false):
		SignalSystem.current(get_tree()).start()
		SignalSystem.current(get_tree()).plan.waves.clear()
	# Lamps flicker from a random start, which would make every picture differ.
	for lamp: Node in find_children("*", "WorldLight", true, false):
		(lamp as WorldLight).flicker = 0.0
		(lamp as WorldLight).energy = (lamp as WorldLight).brightness
