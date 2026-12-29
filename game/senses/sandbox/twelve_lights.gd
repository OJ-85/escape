extends SensesSandbox
## Worst allowed case for lighting: 12 shadow-casting lights on one screen among 40 walls,
## plus 150 creatures with light sensors. Runs as a golden case and as a frame time check.

const WALL: PackedScene = preload("res://game/core/sandbox/wall.tscn")
const LIGHTS: int = 14
## Shaders compile and the world settles during the first frames.
const WARM_UP: int = 10

var _budget_ms: float = 0.0
var _frame_times: Array[float] = []
var _last_frame: int = 0


func _ready() -> void:
	super()
	for index: int in 40:
		var wall: SandboxWall = WALL.instantiate() as SandboxWall
		wall.size = Vector2(32, 32)
		var place: Vector2 = Vector2(index % 8, floori(index / 8.0))
		world.spawn(wall, Vector2(-455, -260) + place * Vector2(130, 130), Layers.Level.STREET)
	# Two more than the budget, to show that the furthest lose their shadows.
	for index: int in LIGHTS:
		var light: WorldLight = WorldLight.new()
		light.name = "Light%d" % index
		light.radius_m = 7.0
		light.brightness = 0.7
		light.color = Color.from_hsv(index / float(LIGHTS), 0.45, 1.0)
		light.position = Vector2(-390 + (index % 5) * 195, -195 + floori(index / 5.0) * 195)
		world.add_child(light)
	for index: int in 150:
		var place: Vector2 = Vector2(index % 25, floori(index / 25.0))
		world.spawn(
			SensesDummy.new(), Vector2(-440, -240) + place * Vector2(36, 90), Layers.Level.STREET
		)


## With `budget_ms`, the case fails when drawing takes longer. See docs/features/senses.md.
func golden_setup(params: Dictionary) -> void:
	super(params)
	_budget_ms = params.get("budget_ms", 0.0)


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	_frame_times.append((now - _last_frame) / 1000.0)
	_last_frame = now


func _exit_tree() -> void:
	var times: Array[float] = _frame_times.slice(WARM_UP)
	if _budget_ms <= 0.0 or times.is_empty():
		return
	# The quicker quarter, because other checks share the processor.
	times.sort()
	var typical: float = times[floori(times.size() / 4.0)]
	print("Twelve lights: %.1f ms a frame, %.0f allowed" % [typical, _budget_ms])
	if typical > _budget_ms:
		push_error("Twelve shadow lights take too long to draw")
