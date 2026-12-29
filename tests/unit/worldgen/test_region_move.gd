extends GutTest
## A saved run after an update has changed the ground plan of its region.

const TOWN: StringName = &"region.sandbox.town"
const CABIN: StringName = &"location.worldgen.cabin"
const DEPOT: StringName = &"location.worldgen.depot"

var _before: RegionPlan = null
var _after: RegionPlan = null
var _move: RegionMove = null


func before_each() -> void:
	_before = RegionGenerator.generate(RegionDef.find(TOWN), 1)
	for run_seed: int in range(2, 40):
		_after = RegionGenerator.generate(RegionDef.find(TOWN), run_seed)
		if _after.place(CABIN).cell != _before.place(CABIN).cell:
			break
	_move = RegionMove.new(_before.to_dict(), _after)


func _in(plan: RegionPlan, id: StringName, cell: Vector2i) -> Vector2:
	return plan.cell_to_world(plan.place(id).cell + cell)


func _player(at: Vector2, level: Layers.Level = Layers.Level.STREET) -> Dictionary:
	return {"state": {"position": [at.x, at.y], "level": level}}


func _at(state: Dictionary, key: String = "position") -> Vector2:
	return Vector2(state[key][0] as float, state[key][1] as float)


func _open_cell(id: StringName) -> Vector2i:
	var info: RegionPlaceInfo = RegionPlaceInfo.of(id)
	var index: int = info.open.find(1, info.open.size() >> 1)
	return Vector2i(index % info.size.x, floori(index / float(info.size.x)))


func test_what_is_inside_moves_with_its_place() -> void:
	var cell: Vector2i = _open_cell(CABIN)
	var old: Vector2 = _in(_before, CABIN, cell)
	var new: Vector2 = _in(_after, CABIN, cell)
	assert_ne(old, new)
	var item: Dictionary = {"scene": "x", "position": [old.x, old.y], "level": 1, "state": {}}
	var records: Dictionary = {&"player": _player(old), &"drop.1": item}
	var sections: Dictionary = {&"death": {"wake_at": [old.x, old.y], "pack_at": []}}
	_move.apply(records, sections)
	assert_almost_eq(_at(records[&"player"]["state"] as Dictionary), new, Vector2.ONE)
	assert_almost_eq(_at(item), new, Vector2.ONE)
	assert_almost_eq(_at(sections[&"death"] as Dictionary, "wake_at"), new, Vector2.ONE)


func test_the_street_leads_to_the_nearest_exit() -> void:
	var exit: Vector2i = RegionPlaceInfo.of(DEPOT).exits[0]
	var street: Vector2 = _in(_before, DEPOT, exit)
	for _step: int in 40:
		if _move.place_at(street) == &"":
			break
		street += Vector2(0.0, Units.m(1.0))
	var records: Dictionary = {&"player": _player(street)}
	_move.apply(records, {})
	var cell: Vector2i = _after.world_to_cell(_at(records[&"player"]["state"] as Dictionary))
	assert_true(
		_after.places.any(
			func(place: RegionPlace) -> bool: return cell - place.cell in place.info().exits
		)
	)


func test_whoever_is_in_a_den_stays_below_its_door() -> void:
	var door: Vector2 = _in(_before, CABIN, _open_cell(CABIN))
	var below: Vector2 = door + Vector2(Units.m(50.0), 0.0)
	var records: Dictionary = {&"player": _player(below, Layers.Level.BELOW)}
	var sections: Dictionary = {&"dens": {"inside": "den.x", "door": [door.x, door.y]}}
	_move.apply(records, sections)
	var new_door: Vector2 = _at(sections[&"dens"] as Dictionary, "door")
	assert_ne(new_door, door)
	var player: Vector2 = _at(records[&"player"]["state"] as Dictionary)
	assert_almost_eq(player - new_door, below - door, Vector2.ONE)


func test_enemies_of_a_place_move_and_those_of_the_street_go() -> void:
	var home: Vector2 = _in(_before, CABIN, _open_cell(CABIN))
	var far: Vector2 = _before.def.corner() + Vector2.ONE * 40.0
	var state: Dictionary = {
		"def": "enemy.husk", "position": [far.x, far.y], "home": [home.x, home.y]
	}
	var roamer: Dictionary = {
		"scene": "x", "position": [far.x, far.y], "level": 1, "state": state.duplicate(true)
	}
	var records: Dictionary = {
		&"worldgen.cabin.street.3_3": {"state": state}, &"infected.1": roamer
	}
	_move.apply(records, {})
	assert_eq(records.size(), 1)
	assert_almost_eq(_at(state), _in(_after, CABIN, _open_cell(CABIN)), Vector2.ONE)


func test_other_regions_are_left_alone() -> void:
	var elsewhere: Vector2 = _before.def.corner() + Vector2(Units.m(900.0), 0.0)
	var records: Dictionary = {&"player": _player(elsewhere)}
	_move.apply(records, {})
	assert_eq(_at(records[&"player"]["state"] as Dictionary), elsewhere)


func test_notes_move_with_their_place() -> void:
	var cell: Vector2 = Vector2(_before.place(CABIN).cell) + Vector2(2.5, 2.5)
	var notes: Array = _move.moved_notes([[cell.x, cell.y, "loot", "a"], [1.0, 1.0, "loot", "b"]])
	assert_eq(notes.size(), 1)
	assert_almost_eq(notes[0][0] as float, _after.place(CABIN).cell.x + 2.5, 0.01)
	assert_eq(notes[0][3], "a")


func test_a_plan_of_another_layout_is_not_used() -> void:
	var def: RegionDef = RegionDef.find(TOWN)
	var saved: Dictionary = _before.to_dict()
	assert_not_null(RegionPlan.from_dict(def, saved))
	def.layout = 2
	assert_null(RegionPlan.from_dict(def, saved))
	assert_not_null(RegionPlan.from_dict(def, _after.to_dict()), "saved with its number")
	def.layout = 1
