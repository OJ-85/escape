class_name AirFlightCourse
extends RefCounted
## What lies between Tanner Field and the far side of the Line, in metres: x is the way out,
## y goes from one edge to the other. The same seed gives the same course.


## A searchlight on the ground. Its beam wanders until it finds the helicopter, then follows.
class Beam:
	var site: Vector2 = Vector2.ZERO
	var reach: float = 0.0
	var phase: float = 0.0
	var pace: float = 1.0
	var spot: Vector2 = Vector2.ZERO
	var is_on_prey: bool = false

	func wanted(seconds: float) -> Vector2:
		var turn: float = seconds * pace + phase
		return site + Vector2(cos(turn), sin(turn * 1.37 + phase)) * reach


const EDGE_M: float = 8.0
const FIRST_M: float = 190.0

var length: float = 0.0
var half_width: float = 0.0
var line: float = 0.0
var masts: PackedVector2Array = []
var smokes: PackedVector2Array = []
var smoke_radii: PackedFloat32Array = []
var beams: Array[Beam] = []
## Where along the way drones join in, and how many.
var drone_waves: Array[Vector2i] = []


static func make(random: RandomNumberGenerator) -> AirFlightCourse:
	var tuning: TuningTable = Content.tuning(&"air")
	var course: AirFlightCourse = AirFlightCourse.new()
	course.length = tuning.number("flight.course.length_m")
	course.half_width = tuning.number("flight.course.half_width_m")
	course.line = tuning.number("flight.course.line_m")
	course._place_masts(random, tuning)
	course._place_smokes(random, tuning)
	course._place_beams(random, tuning)
	var counts: Array[float] = tuning.numbers("flight.course.drones_per_wave")
	var places: Array[float] = tuning.numbers("flight.course.drone_waves_m")
	for index: int in places.size():
		course.drone_waves.append(Vector2i(roundi(places[index]), roundi(counts[index])))
	return course


func is_smoke(at: Vector2) -> bool:
	for index: int in smokes.size():
		if smokes[index].distance_to(at) < smoke_radii[index]:
			return true
	return false


## Never two so close together that there is no way between them.
func _place_masts(random: RandomNumberGenerator, tuning: TuningTable) -> void:
	var apart: float = tuning.number("flight.course.mast_apart_m")
	for index: int in tuning.integer("flight.course.masts"):
		for _try: int in 20:
			var at: Vector2 = _spread(random, index, tuning.integer("flight.course.masts"))
			var is_free: bool = true
			for other: Vector2 in masts:
				is_free = is_free and other.distance_to(at) >= apart
			if is_free:
				masts.append(at)
				break


func _place_smokes(random: RandomNumberGenerator, tuning: TuningTable) -> void:
	var sizes: Array[float] = tuning.numbers("flight.course.smoke_radius_m")
	var count: int = tuning.integer("flight.course.smokes")
	for index: int in count:
		smokes.append(_spread(random, index, count))
		smoke_radii.append(random.randf_range(sizes[0], sizes[1]))


func _place_beams(random: RandomNumberGenerator, tuning: TuningTable) -> void:
	var reaches: Array[float] = tuning.numbers("flight.course.light_reach_m")
	var count: int = tuning.integer("flight.course.lights")
	for index: int in count:
		var beam: Beam = Beam.new()
		beam.site = _spread(random, index, count)
		beam.reach = random.randf_range(reaches[0], reaches[1])
		beam.phase = random.randf() * TAU
		beam.pace = random.randf_range(0.22, 0.4) * (1.0 if random.randf() < 0.5 else -1.0)
		beam.spot = beam.wanted(0.0)
		beams.append(beam)


## One of `count` things spread evenly along the way up to the Line.
func _spread(random: RandomNumberGenerator, index: int, count: int) -> Vector2:
	var step: float = (line - FIRST_M) / count
	return Vector2(
		FIRST_M + (index + random.randf()) * step,
		random.randf_range(-half_width + EDGE_M, half_width - EDGE_M)
	)
