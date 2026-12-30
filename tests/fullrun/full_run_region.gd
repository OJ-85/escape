class_name FullRunRegion
extends PlaythroughAct1
## What the bot of a whole run can do in any region: travel, visit people, use what a quest
## asks for, search for something it needs, and work at the board and the bench.

## Where it lives in each region.
const HOMES: Dictionary[StringName, String] = {
	&"region.millrace": "firehouse",
	&"region.brennock": "cannery_loft",
	&"region.stacks": "pilot_house",
	&"region.coldwater": "ranger_station",
	&"region.buffer": "last_house"
}
## The regions in the order of the way out, and the crossings between them.
const WAY: Array[StringName] = [
	&"region.millrace", &"region.brennock", &"region.stacks", &"region.coldwater", &"region.buffer"
]
const CROSSINGS: Array[StringName] = [
	&"crossing.millrace_brennock",
	&"crossing.brennock_stacks",
	&"crossing.stacks_coldwater",
	&"crossing.coldwater_buffer"
]
## Places of the story that no map names, and the marker each of them is beside.
const BESIDE: Dictionary[StringName, StringName] = {
	&"under.sheet": &"coldwater.company_row.graves",
	&"under.dynamo": &"coldwater.mine.gate",
	&"air.helicopter.look": &"coldwater.tanner.plane",
	&"air.helicopter.fit": &"coldwater.tanner.plane",
	&"air.helicopter.board": &"coldwater.tanner.plane",
	&"air.tank.pump": &"coldwater.tanner.plane",
	&"air.generator.mend": &"coldwater.tanner.plane",
	&"air.cot.rest": &"coldwater.tanner.hangar"
}
## Nobody searches a place with more enemies than this for a bandage.
const MOST_ENEMIES: int = 6
const PLACES_A_DAY: int = 5
## How much farther it goes for a place that may have what it looks for.
const WORTH_THE_WAY: float = 4.0

## Called with a name whenever a part of the run is done.
var note_checkpoint: Callable = Callable()
## Places searched, as region and name, because each region has its own.
var _seen: Dictionary[String, bool] = {}
var _trader: FullRunTrader = null
## Where the work goes on after waking up in a bed far away, or empty.
var _go_back_to: StringName = &""


func _init(survivor: FullRunBot, book: PlaythroughLog) -> void:
	super(survivor, book)
	_trader = FullRunTrader.new(self, survivor)
	survivor.woke_elsewhere = _wake_far_away


# --- Regions


func _here() -> StringName:
	return RegionService.current().region_id


func _wake_far_away() -> void:
	if _go_back_to == &"":
		_go_back_to = _me.deaths.region
	var is_there: Callable = func() -> bool:
		return GameFlow.state == GameFlow.State.PLAYING and is_instance_valid(_me.player())
	if not await _me.bot.wait_until(is_there, 30.0):
		_log.fail("the region of the bed did not open")
		return
	_log.say("woke up far from where it died", _me.player())
	await settle_in()


## Everything in a world is new after a journey or a load.
func settle_in() -> void:
	_quests = QuestLog.current(_tree)
	base = HOMES[_here()]
	await _me.calm_navigation()
	_log.say("is in %s, at %s" % [_here(), _me.describe(_me.here_now())], _me.player())


func _checkpoint(what: String) -> bool:
	if note_checkpoint.is_valid():
		note_checkpoint.call(what)
	return true


func _travel_to(region: StringName) -> bool:
	while _here() != region:
		var here: int = WAY.find(_here())
		var step: int = 1 if WAY.find(region) > here else -1
		var crossing: StringName = CROSSINGS[mini(here, here + step)]
		if not await _cross(crossing):
			return false
	return true


func _cross(crossing: StringName) -> bool:
	if _is_late() or GameClock.hour() > GO_HOME_HOUR - 3.0:
		await _night()
	var marker: MapMarker = _marker(&"crossing", "id", crossing)
	if marker == null or not await _me.go(marker.global_position(), 3.0):
		return false
	var from: StringName = _here()
	var gate: Node2D = _me.nearest("RegionCrossing", 8.0)
	if gate == null or not await _me.use(gate):
		_log.say("cannot use %s" % crossing, _me.player())
		return false
	var is_there: Callable = func() -> bool:
		return (
			_here() != from
			and GameFlow.state == GameFlow.State.PLAYING
			and is_instance_valid(_me.player())
		)
	if not await _me.bot.wait_until(is_there, 30.0):
		_log.say("the crossing leads nowhere", _me.player())
		return false
	await settle_in()
	return true


## Makes sure of a roof for the night. Whoever cannot get in tries again tomorrow.
func _settle_home() -> bool:
	return await _claim(base)


## Shuts and boards every way in, as far as the wood goes.
func _board_house(id: StringName) -> void:
	await _shut_doors(id)
	var places: Array[HideoutBarricade] = HideoutSystem.current(_tree).barricades(id)
	await _build(places, "ways in")


# --- Markers and people


func _marker(type: StringName, key: String, value: StringName) -> MapMarker:
	for node: Node in _tree.get_nodes_in_group(MapLocation.GROUP):
		for marker: MapMarker in (node as MapLocation).markers(type):
			if marker.text(key) == String(value):
				return marker
	_log.say("no %s with %s=%s in %s" % [type, key, value, _here()], _me.player())
	return null


## Goes to a marker, also on a roof.
func _reach(marker: MapMarker, reach_m: float = 2.0) -> bool:
	if marker == null:
		return false
	var is_other_house: bool = not marker.location.bounds().has_point(_me.here_now())
	if LevelBody.level_of(_me.player()) == Layers.Level.ROOF and is_other_house:
		if not await _come_down():
			return false
	var level: Layers.Level = LevelBody.level_of(_me.player())
	if marker.level == Layers.Level.ROOF and level != Layers.Level.ROOF:
		var place: String = String(marker.location.location_id).get_slice(".", 2)
		if not await _climb(place, marker.global_position()):
			return false
	elif marker.level == Layers.Level.STREET and level == Layers.Level.ROOF:
		if not await _come_down():
			return false
	return await _me.go(marker.global_position(), reach_m)


func _visit(npc: StringName, answers: Array[String] = []) -> bool:
	var marker: MapMarker = _whereabouts(npc)
	if marker == null:
		marker = _marker(&"spawn", "npc", npc)
	return await _reach(marker, 3.0) and await _talk(npc, answers)


## Where somebody's day has them now, or null for who always stays in one place.
func _whereabouts(npc: StringName) -> MapMarker:
	var def: NpcDef = Content.registry(&"npcs").get_def(npc) as NpcDef
	var place: String = def.entry_at(GameClock.hour()).get("place", "")
	return _marker(&"marker", "id", StringName(place)) if place != "" else null


## Uses a place of the story that a marker names.
func _use_place(id: StringName) -> bool:
	var marker: MapMarker = _marker(&"marker", "id", BESIDE.get(id, id) as StringName)
	return await _reach(marker, 4.0 if BESIDE.has(id) else 2.0) and await _use_story_place(id)


func _use_story_place(id: StringName) -> bool:
	var place: StoryPlace = _place(id)
	if place == null:
		_log.say("%s is not loaded" % id, _me.player())
		return false
	if not await _me.use(place):
		return false
	return await _me.say([], [])


## Wren answers in every home. `at` is the place of the radio when it is another one.
func _call(answers: Array[String], at: String = "") -> bool:
	var place: MapLocation = _me.location(at if at != "" else base)
	for marker: MapMarker in place.markers(&"marker"):
		if marker.text("radio") == "npc.act1.wren":
			if not await _reach(marker):
				return false
			return await _me.use(_me.nearest("NpcRadioSet", 6.0)) and await _me.say(answers, [])
	_log.say("no radio at %s" % place.location_id, _me.player())
	return false


# --- Quests


func _stage(quest: String) -> StringName:
	return _quests.stage_of(StringName("quest." + quest))


func _is_finished(quest: String) -> bool:
	return _quests.state_of(StringName("quest." + quest)) == QuestLog.COMPLETED


func _until_finished(quest: String) -> bool:
	return await _me.bot.wait_until(func() -> bool: return _is_finished(quest), 3.0)


func _until_stage(quest: String, stage: String) -> bool:
	return await _me.bot.wait_until(func() -> bool: return _stage(quest) == StringName(stage), 3.0)


func _until_left(quest: String, stage: String) -> bool:
	return await _me.bot.wait_until(func() -> bool: return _stage(quest) != StringName(stage), 3.0)


## Uses what an objective asks for, in whichever of its two places this run has it.
func _use_objective(quest: String, objective: StringName) -> bool:
	var progress: QuestProgress = _quests.progress_of(StringName("quest." + quest))
	if progress == null:
		_log.say("%s has not begun" % quest, _me.player())
		return false
	var data: Dictionary = progress.def.objective(progress.stage, objective)
	if data.is_empty():
		_log.say("%s is at %s, without %s" % [quest, progress.stage, objective], _me.player())
		return false
	if data.has("place"):
		return await _use_place(StringName(data["place"] as String))
	var location: MapLocation = _me.location(String(data["location"]).get_slice(".", 2))
	if location == null:
		_log.say("%s is not in %s" % [data["location"], _here()], _me.player())
		return false
	var at: Vector2 = location.cell_to_world(
		Vector2i(int(data["column"] as float), int(data["row"] as float))
	)
	return await _use_spot(at)


## The region that has what an objective asks for.
func _region_of(quest: String, objective: StringName) -> StringName:
	var progress: QuestProgress = _quests.progress_of(StringName("quest." + quest))
	if progress == null:
		return _here()
	var data: Dictionary = progress.def.objective(progress.stage, objective)
	return StringName("region." + String(data.get("at", "")).get_slice(".", 1))


func _use_spot(at: Vector2) -> bool:
	if LevelBody.level_of(_me.player()) == Layers.Level.ROOF and not await _come_down():
		return false
	if not await _me.go(at, 3.0):
		return false
	var spot: Node2D = _me.nearest("EncounterSpot", 5.0)
	if spot == null:
		_log.say("nothing to use at %s" % _me.describe(at), _me.player())
		return false
	return await _me.use(spot) and await _me.say([], [])


## A clue or cache of `content/side`, by its ID.
func _use_side_spot(id: StringName) -> bool:
	var def: SideSpotDef = Content.registry(&"side").get_def(id) as SideSpotDef
	var place: MapLocation = _me.location(String(def.location).get_slice(".", 2))
	return await _use_spot(place.cell_to_world(def.cell))


## Takes what a heist is about, and gets away from there. False when it was lost.
func _steal(quest: String, objective: StringName, heist: StringName) -> bool:
	if HeistSystem.current(_tree).state_of(heist) != HeistSystem.RUNNING:
		if not await _use_objective(quest, objective):
			return false
	_log.say("  took it, and runs", _me.player())
	if LevelBody.level_of(_me.player()) == Layers.Level.ROOF:
		await _come_down()
	await _go_home()
	await _get_away(HeistSystem.current(_tree))
	var is_over: Callable = func() -> bool:
		return HeistSystem.current(_tree).state_of(heist) != HeistSystem.RUNNING
	await _me.bot.wait_until(is_over, 20.0)
	await _me.bot.seconds(0.6)
	return HeistSystem.current(_tree).state_of(heist) == HeistSystem.WON


## Where the home is close to the scene, it runs on to the nearest place that is far enough.
func _get_away(system: HeistSystem) -> void:
	if system.running == null:
		return
	var scene: Vector2 = system._place
	var enough: float = Units.m(system.running.away_m + 15.0)
	if _me.here_now().distance_to(scene) >= enough:
		return
	var best: MapLocation = null
	for node: Node in _tree.get_nodes_in_group(MapLocation.GROUP):
		var map: MapLocation = node as MapLocation
		var at: Vector2 = map.bounds().get_center()
		if map.region() != _me.region() or map.markers(&"exit").is_empty():
			continue
		if at.distance_to(scene) < enough:
			continue
		if best == null or at.distance_to(scene) < best.bounds().get_center().distance_to(scene):
			best = map
	if best != null:
		await _go_to_place(String(best.location_id).get_slice(".", 2))


# --- Searching


## Everything within the region that stands open, nearest first.
func _supply_places() -> Array[String]:
	var places: Array[MapLocation] = []
	for node: Node in _tree.get_nodes_in_group(MapLocation.GROUP):
		var map: MapLocation = node as MapLocation
		if map.region() == _me.region() and not _seen.has(_key(map)) and _is_worth_it(map):
			places.append(map)
	var cost: Dictionary[MapLocation, float] = {}
	for map: MapLocation in places:
		cost[map] = map.bounds().get_center().distance_to(_me.here_now())
		if _may_have_wanted(map):
			cost[map] /= WORTH_THE_WAY
	places.sort_custom(func(a: MapLocation, b: MapLocation) -> bool: return cost[a] < cost[b])
	var names: Array[String] = []
	for map: MapLocation in places:
		names.append(String(map.location_id).get_slice(".", 2))
	return names


## A player knows as much from what kind of place it is: chemicals are in a workshop.
func _may_have_wanted(map: MapLocation) -> bool:
	for marker: MapMarker in map.markers(&"container"):
		var id: StringName = StringName(marker.text("loot"))
		if marker.level != Layers.Level.STREET or not Content.registry(&"loot").has(id):
			continue
		for roll: Dictionary in (Content.registry(&"loot").get_def(id) as LootTable).rolls:
			var item: StringName = StringName(roll.get("item", "") as String)
			if _me.wanted.has(item) and _me.count_with_worn(item) < _me.wanted[item]:
				return true
	return false


func _key(map: MapLocation) -> String:
	return String(map.location_id)


func _is_worth_it(map: MapLocation) -> bool:
	var is_open: Callable = func(marker: MapMarker) -> bool:
		return marker.level == Layers.Level.STREET
	if not map.markers(&"container").any(is_open) or map.markers(&"exit").is_empty():
		return false
	var enemies: Array[MapMarker] = map.markers(&"spawn").filter(
		func(marker: MapMarker) -> bool: return marker.text("enemy") != ""
	)
	var armed: Callable = func(marker: MapMarker) -> bool:
		return _team_of(marker.text("enemy")) != &"infected"
	return enemies.size() <= MOST_ENEMIES and not enemies.any(armed)


func _team_of(enemy: String) -> StringName:
	return (Content.registry(&"enemies").get_def(StringName(enemy)) as EnemyDef).team


func _search_place(place: String) -> bool:
	var map: MapLocation = _me.location(place)
	if map == null:
		return true
	_seen[_key(map)] = true
	var done: bool = await super(place)
	for id: StringName in _me.wanted:
		var has: int = _me.count_with_worn(id)
		if has < _me.wanted[id]:
			_log.say("    has %s %d of %d" % [id, has, _me.wanted[id]])
	return done


func _restock(wanted: int, wood: int = 0, most: int = 99) -> void:
	var is_enough: Callable = func() -> bool:
		return _me.count_healing() >= wanted and _me.inventory().count_of(&"item.wood") >= wood
	await _search_until(is_enough, most)


## Searches place after place until the condition is met. Returns whether it is.
func _search_until(is_enough: Callable, most: int = PLACES_A_DAY) -> bool:
	for _place_index: int in most:
		if is_enough.call() as bool or _has_had_enough():
			break
		var names: Array[String] = _supply_places()
		if names.is_empty():
			_log.say("  nothing is left to search in %s" % _here(), _me.player())
			break
		await _search_place(names[0])
	return is_enough.call() as bool


## Looks for things that the route needs. What is missing after a day is looked for again.
func _gather(list: Dictionary[StringName, int]) -> bool:
	_me.wanted.merge(list, true)
	if await _search_until(_me.has_all.bind(list)):
		return true
	if not _has_had_enough():
		await _trader.buy(list)
		if _me.has_all(list):
			return true
	var missing: Array[String] = []
	for id: StringName in list:
		if _me.count_with_worn(id) < list[id]:
			missing.append("%s %d of %d" % [id, _me.inventory().count_of(id), list[id]])
	_log.say("  still lacks %s, has %s" % [", ".join(missing), _me.carried()], _me.player())
	return false


## Gathering may take a few days, which is no dead end. After two in one region it goes back to
## the one before, and in the end returns to where it is needed.
func _gather_for_days(list: Dictionary[StringName, int], days: int = 8) -> bool:
	var home_region: StringName = _here()
	for day: int in days:
		if await _gather(list):
			return await _travel_to(home_region)
		if not _is_late() and _has_had_enough():
			# Hurt, or dead and awake again, before the day is over.
			_me.has_died = false
			await _me.fetch_backpack()
			await _recover()
			if await _gather(list):
				return await _travel_to(home_region)
		if _me.is_over() or _log.problem != "":
			return false
		await _night()
		# A death in the night does not spoil the day after it.
		_me.has_died = false
		await _me.fetch_backpack()
		if day % 2 == 1 and _here() != WAY[0]:
			await _travel_to(WAY[WAY.find(_here()) - 1])
	await _travel_to(home_region)
	return false


# --- The board and the bench


func _escape() -> EscapeSystem:
	return EscapeSystem.current(_tree)


func _open_the_board() -> bool:
	var marker: MapMarker = _me.location(base).markers(&"escape_board")[0]
	if not await _reach(marker) or not await _me.use(_me.nearest("EscapeBoard", 5.0)):
		return false
	return EscapeBoardLayer.current(_tree).is_open()


func _choose(route: StringName) -> bool:
	if _escape().chosen == route:
		return true
	if not await _open_the_board():
		return false
	EscapeBoardLayer.current(_tree).screen.close()
	if not _escape().choose(route):
		_log.say("%s is %s and cannot be chosen" % [route, _escape().state_of(route)], _me.player())
		return false
	await _me.bot.seconds(1.0)
	return true


func _pack_bag(route: StringName) -> bool:
	if not await _open_the_board():
		return false
	EscapeBoardLayer.current(_tree).screen.close()
	var packed: int = _escape().pack(route)
	_log.say("  packed %d things, the route is %s" % [packed, _escape().state_of(route)])
	await _me.bot.seconds(0.6)
	return true


func _set_out(route: StringName) -> bool:
	if _escape().state_of(route) == EscapeSystem.UNDERWAY:
		return true
	if not await _pack_bag(route):
		return false
	if _escape().state_of(route) != EscapeSystem.READY:
		for need: RouteRequirement in RouteDef.find(route).needs:
			if not _escape().is_met(route, need):
				_log.say("  %s lacks %s, of %s" % [route, need.id, _me.carried()], _me.player())
		return false
	_checkpoint("ready")
	return _escape().begin(route)


## Makes things at the workbench of the home, and waits for them.
func _craft_at_home(recipe_id: StringName, count: int) -> bool:
	var recipe: RecipeDef = Content.registry(&"recipes").get_def(recipe_id) as RecipeDef
	var place: MapLocation = _me.location(base)
	if not await _reach(place.markers(&"workbench")[0]):
		return false
	var crafting: CraftingSystem = CraftingSystem.current(_tree)
	var bench: CraftingBench = _me.nearest("CraftingBench", 5.0) as CraftingBench
	if bench == null:
		return false
	var station: CraftingStation = bench.station()
	if station.tier < recipe.tier:
		var cost: Dictionary[StringName, int] = station.upgrade_cost()
		if not _me.has_all(cost):
			# Gathering may lead to another region, and the bench does not outlast that.
			if not await _gather_for_days(cost):
				return false
		elif not crafting.upgrade(station, _me.inventory()):
			return false
		else:
			for id: StringName in cost:
				_me.wanted.erase(id)
		return await _craft_at_home(recipe_id, count)
	for _piece: int in count:
		if not crafting.start(station, recipe, _me.inventory()):
			_log.say(
				(
					"cannot make %s: %s"
					% [recipe_id, crafting.problem(station, recipe, _me.inventory())]
				),
				_me.player()
			)
			return false
	while station.minutes_left() > 0.0:
		if not await _me.cope():
			return false
		await _me.bot.seconds(2.0)
	return station.collect(_me.inventory())
