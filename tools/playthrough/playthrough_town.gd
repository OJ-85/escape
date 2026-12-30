class_name PlaythroughTown
extends RefCounted
## Getting around a region for the playthrough: homes and nights, places, dens and people.
## What to do there, and in which order, is up to PlaythroughAct1.

const CLINIC: StringName = &"den.millrace.clinic"
const SCHOOL: StringName = &"den.millrace.school"
const GO_HOME_HOUR: float = 19.0
const MORNING_HOUR: float = 7.0
const LAST_DEN_HOUR: float = 14.0
const WANTED_MEDICINE: int = 3
## Where medicine and cloth are likely, nearest first.
const SUPPLIES: Array[String] = [
	"pharmacy",
	"police_post",
	"house_cedar",
	"house_dogwood",
	"laundromat",
	"house_alder",
	"house_birch",
	"gas_station",
	"auto_shop",
	"park",
	"strip_mall",
	"diner",
	"duplex",
	"construction",
	"storage",
	"station",
	"burnt_house",
	"line_depot",
	"allotments",
	"garage_sale",
	"potting_shed",
	"smokehouse",
	"mail_van",
	"wash_line",
	"tinker",
	"camper",
	"school_run"
]
const WANTED_WOOD: int = 8
const SEARCHES_A_DAY: int = 3
const GOODBYES: Array[String] = [
	"act1.calloway.hub_c4",
	"act1.dunn.hub_c3",
	"act1.haddad.hub_c3",
	"act1.marsh.hub_c5",
	"millrace.pruitt.bye"
]

## The place that the bot goes back to before dark.
var base: String = "firehouse"

var _me: PlaythroughBot = null
var _log: PlaythroughLog = null
var _tree: SceneTree = null
var _quests: QuestLog = null
## Places that were searched today or before.
var _searched: Array[String] = []


func _init(survivor: PlaythroughBot, book: PlaythroughLog) -> void:
	_me = survivor
	_log = book
	_tree = survivor.tree


# --- Home and the night


func _home_id() -> StringName:
	return StringName("hideout.%s.%s" % [_me.region(), base])


func _go_home() -> bool:
	if LevelBody.level_of(_me.player()) == Layers.Level.ROOF and not await _come_down():
		return false
	var bed: MapMarker = _me.location(base).markers(&"rest")[0]
	return await _me.go(bed.global_position() + Vector2(0, Units.m(1.2)), 2.0)


func _claim(place: String) -> bool:
	var board: MapMarker = _me.location(place).markers(&"hideout")[0]
	if not await _me.go(board.global_position() + Vector2(0, Units.m(1)), 1.5):
		return false
	var house: Hideout = null
	for node: Node in _me.things("Hideout"):
		if (node as Hideout).area.location == _me.location(place):
			house = node as Hideout
	if house.state.is_claimed:
		return true
	if not await _clear_house(house.area.world_rect()):
		return false
	await _me.loot(12, 24.0)
	if not is_instance_valid(house):
		return false  # Died, and woke up in another region.
	await _shut_doors(house.area.id)
	if house.claim_problem() != &"":
		_log.say("cannot claim: %s" % house.claim_problem(), _me.player())
		return false
	# The home itself is the middle of the building, and the board to claim it hangs on a wall.
	if not await _me.go(board.global_position() + Vector2(0, Units.m(1)), 0.5):
		return false
	# Close enough that nothing else is nearer, such as a shelf that would get the key instead.
	await _me.bot.go_to(board.global_position(), Units.m(0.3), 3.0)
	await _me.bot.use(house, 4.0)
	return house.state.is_claimed


## Finds the sleepers in a house and kills them.
func _clear_house(house: Rect2) -> bool:
	for _round: int in 12:
		var sleeper: Infected = null
		for node: Node in _tree.get_nodes_in_group(Groups.INFECTED):
			var infected: Infected = node as Infected
			var is_here: bool = house.has_point(infected.global_position)
			if is_here and LevelBody.level_of(infected) == Layers.Level.STREET:
				if not HealthComponent.of(infected).is_dead():
					sleeper = infected
		if sleeper == null:
			return true
		if not await _me.cope() or not await _me.go(sleeper.global_position, 1.6):
			return false
		if is_instance_valid(sleeper):
			_me.hold_best_weapon()
			await _me.bot.fight(sleeper, 10.0, _me.skill)
	return false


## Closes the outer doors from the inside.
func _shut_doors(hideout: StringName) -> void:
	for place: HideoutBarricade in HideoutSystem.current(_tree).barricades(hideout):
		for _try: int in 4:
			if not is_instance_valid(place) or not place.is_way_in():
				break
			var door: MapDoor = place.host as MapDoor
			if door == null or door.is_broken:
				break
			await _step_inside(place)
			await _me.bot.use(door, 5.0)


## A step into the house from one of its doors, so that nobody stands in the doorway.
func _step_inside(place: HideoutBarricade, metres: float = 1.1, aside_m: float = 0.0) -> void:
	var home: HideoutState = HideoutSystem.current(_tree).state_of(place.hideout_id)
	var middle: Vector2 = home.bounds.get_center()
	for node: Node in _me.things("Hideout"):
		if (node as Hideout).area.id == place.hideout_id:
			middle = (node as Node2D).global_position
	var inwards: Vector2 = Vector2.UP.rotated(place.global_rotation)
	if inwards.dot(middle - place.global_position) < 0.0:
		inwards = -inwards
	var aside: Vector2 = Vector2.RIGHT.rotated(place.global_rotation) * Units.m(aside_m)
	var point: Vector2 = place.global_position + aside + inwards * Units.m(metres)
	await _me.bot.go_to(point, Units.m(0.2), 5.0)


## Boards the doors, as far as the wood goes, and then the windows.
func _board_up() -> void:
	var places: Array[HideoutBarricade] = HideoutSystem.current(_tree).barricades(_home_id())
	var is_door: Callable = func(place: HideoutBarricade) -> bool: return place.host is MapDoor
	var doors: Array[HideoutBarricade] = places.filter(is_door)
	await _build(doors, "doors")
	if doors.all(func(place: HideoutBarricade) -> bool: return place.is_built):
		places = places.filter(func(place: HideoutBarricade) -> bool: return not place in doors)
		await _build(places, "windows")


func _build(places: Array[HideoutBarricade], what: String) -> void:
	var built: int = 0
	for place: HideoutBarricade in places:
		if not place.is_built:
			if _me.spare_wood() < 4:
				continue
			# In a large building the next door is a longer walk than a step.
			if not await _me.go(place.global_position, 3.0):
				continue
			# From the middle of the door, the door itself would be used.
			place._choose_side()
			await _step_inside(place, 0.8, 0.45 * signf(place._interactable.position.x))
			await _me.bot.use(place._interactable, 6.0)
		if place.is_built:
			built += 1
	_log.say("%d of %d %s are boarded up" % [built, places.size(), what], _me.player())


func _night() -> void:
	var day: int = GameClock.day()
	if GameClock.hour() < MORNING_HOUR:
		# It is the end of a night already.
		day -= 1
	if not HideoutSystem.current(_tree).state_of(_home_id()).is_claimed:
		await _claim(base)
	if await _go_home():
		await _shut_doors(_home_id())
		await _board_up()
		await _go_home()
	_log.close_day(GameClock.day(), _me.player())
	_log.say("the night begins", _me.player())
	var said: StringName = &""
	while not _is_morning(day) and not _me.is_over():
		if not await _me.cope():
			if _me.is_over() or _log.problem != "":
				return
			continue
		var bed: HideoutBed = _me.nearest("HideoutBed", 6.0) as HideoutBed
		if bed == null:
			if not await _go_home():
				await _me.bot.seconds(1.0)
			continue
		var why: StringName = bed.problem()
		if why != said:
			said = why
			_log.say("sleep: %s" % (why if why != &"" else &"possible"), _me.player())
		if why == &"":
			await _me.bot.use(bed, 6.0)
			await _me.bot.wait_until(
				func() -> bool: return not is_instance_valid(bed) or not bed.is_sleeping, 10.0
			)
		await _me.bot.seconds(1.0)
	_log.say("the morning comes", _me.player())


## Somebody badly hurt and out of medicine sleeps it off.
func _recover() -> void:
	if _me.health_share() >= 0.8 or _is_late() or not await _go_home():
		return
	var bed: HideoutBed = _me.nearest("HideoutBed", 6.0) as HideoutBed
	if bed == null or bed.problem() != &"":
		return
	_log.say("rests by day, too hurt to go on", _me.player())
	await _me.bot.use(bed, 6.0)
	await _me.bot.wait_until(
		func() -> bool: return not is_instance_valid(bed) or not bed.is_sleeping, 15.0
	)


func _is_morning(evening_of: int) -> bool:
	var hour: float = GameClock.hour()
	return GameClock.day() > evening_of and hour >= MORNING_HOUR and hour < GO_HOME_HOUR


## Dark, dead or badly hurt: time to be at home.
func _has_had_enough() -> bool:
	return _is_late() or _me.has_died or _me.health_share() < 0.5


func _is_late() -> bool:
	return GameClock.hour() >= GO_HOME_HOUR or GameClock.hour() < MORNING_HOUR


# --- Places


func _go_to_church() -> bool:
	return await _me.go(_me.location("church").cell_to_world(Vector2i(26, 13)), 2.0)


func _go_to_place(place: String) -> bool:
	return await _me.go(_me.location(place).markers(&"exit")[0].global_position(), 2.0)


func _search_place(place: String) -> bool:
	_searched.append(place)
	var map: MapLocation = _me.location(place)
	if map == null:
		return true
	if not await _go_to_place(place):
		return false
	var middle: MapMarker = null
	for marker: MapMarker in map.markers(&"container"):
		if marker.level != Layers.Level.STREET or middle != null:
			continue
		if _is_open_way(marker.global_position()):
			middle = marker
	if middle != null:
		if not await _me.go(middle.global_position(), 2.5):
			return false
		await _me.loot(8, 16.0)
	_log.say("  searched %s" % place, _me.player())
	return not _me.has_died


func _is_open_way(to: Vector2) -> bool:
	return _me.can_reach(to)


## Up a ladder or pipe of a place, onto its roof. A place can have several roofs, so `goal`
## is what the way up should be close to.
func _climb(place: String, goal: Vector2 = Vector2.INF) -> bool:
	if LevelBody.level_of(_me.player()) == Layers.Level.ROOF:
		return true
	var foot: MapMarker = null
	for marker: MapMarker in _me.location(place).markers(&"link"):
		if marker.level != Layers.Level.STREET or marker.text("to") != "roof":
			continue
		var is_closer: bool = (
			foot == null
			or not goal.is_finite()
			or (
				marker.global_position().distance_to(goal)
				< foot.global_position().distance_to(goal)
			)
		)
		if is_closer:
			foot = marker
	if not await _me.go(foot.global_position(), 1.5):
		return false
	return await _take_link(foot.global_position(), Layers.Level.ROOF)


func _come_down() -> bool:
	var link: TraversalLink = null
	var best: float = Units.m(60)
	for node: Node in _tree.get_nodes_in_group(TraversalLink.GROUP):
		var other: TraversalLink = node as TraversalLink
		var distance: float = other.global_position.distance_to(_me.here_now())
		# Cables and planks lead from this roof to others.
		if other.target_level() != Layers.Level.STREET or distance >= best:
			continue
		if LevelBody.level_of(other) == Layers.Level.ROOF:
			link = other
			best = distance
	if link == null:
		_log.say("no way down from the roof", _me.player())
		return false
	if not await _me.go(link.global_position, 1.5):
		return false
	return await _take_link(link.global_position, Layers.Level.STREET)


func _take_link(at: Vector2, to: Layers.Level) -> bool:
	for _try: int in 5:
		if not await _me.cope():
			return false
		# A slow climb may have ended only now, and another use would lead on from there.
		if LevelBody.level_of(_me.player()) == to:
			return true
		var link: TraversalLink = TraversalLink.nearest(
			_tree, at, LevelBody.level_of(_me.player()), Units.m(2)
		)
		if link != null:
			await _me.bot.use(link, 20.0)
		var is_there: Callable = func() -> bool: return LevelBody.level_of(_me.player()) == to
		if await _me.bot.wait_until(is_there, 4.0):
			await _me.bot.seconds(0.5)
			return true
	_log.say("the link at %s leads nowhere" % _me.describe(at), _me.player())
	return false


# --- Dens


func _den_state(id: StringName) -> DenState:
	return DenSystem.current(_tree).state_of(id)


func _enter_den(place: String) -> bool:
	var way_in: Vector2 = _me.location(place).markers(&"den")[0].global_position()
	if not await _me.go(way_in, 1.5):
		return false
	_me.hold_best_weapon()
	if not await _me.use(_me.nearest("DenEntrance", 4.0)):
		_log.say("found no way into the den from %s" % _me.describe(_me.here_now()), _me.player())
		return false
	await _me.bot.seconds(0.5)
	return DenSystem.current(_tree).is_open()


func _leave_den() -> bool:
	return await _take_link(_den_stairs(), Layers.Level.STREET)


func _den_stairs() -> Vector2:
	var link: TraversalLink = TraversalLink.nearest(
		_tree, _me.here_now(), Layers.Level.BELOW, Units.m(80)
	)
	return link.global_position if link != null else _me.here_now()


func _cut_heart() -> bool:
	var den: MapLocation = _tree.get_nodes_in_group(MapLocation.GROUP)[-1] as MapLocation
	# The seed decides where the heart lies and which passage is grown shut.
	for _part: int in 60:
		if _den_state(CLINIC).is_broken:
			break
		var goal: Vector2 = den.markers(&"den_heart")[0].global_position()
		var cells: Array[Vector2i] = DenRoute.new(_me.player(), den).to(goal)
		if cells.size() <= 1:
			break
		# In short parts, because the pack moves and far rooms may not be loaded yet.
		for cell: Vector2i in cells.slice(1, 7):
			if not await _sneak(den.cell_to_world(cell)):
				return false
	for _try: int in 10:
		if not await _me.cope():
			return false
		var heart: Node2D = _heart()
		if heart == null or _den_state(CLINIC).is_broken:
			break
		await _me.use(heart, 10.0)
	# Whoever is left has to be fought, also one that lost the trail and stands in a corner.
	for _try: int in 30:
		if _den_state(CLINIC).is_cleared:
			break
		if not await _me.cope():
			return false
		var last: Node2D = _me.threat(60.0)
		if last == null and not _pack().is_empty():
			last = _pack()[0]
		if last != null and await _me.bot.go_to_node(last, Units.m(1.5), 8.0):
			await _me.bot.fight(last, 6.0, _me.skill)
		await _me.bot.seconds(1.0)
	if not _den_state(CLINIC).is_cleared:
		_note_pack()
	return await _leave_den() and _den_state(CLINIC).is_cleared


func _heart() -> Node2D:
	for node: Node in _me.things("DenGrowth"):
		if (node as DenGrowth).is_heart:
			return node as Node2D
	return null


func _pack() -> Array[Infected]:
	var result: Array[Infected] = []
	for node: Node in _tree.get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected != null and LevelBody.level_of(infected) == Layers.Level.BELOW:
			if not HealthComponent.of(infected).is_dead():
				result.append(infected)
	return result


## Whoever is left keeps a den from being cleared, so the log has to say who and where.
func _note_pack() -> void:
	_log.say("the den is not cleared, broken: %s" % _den_state(CLINIC).is_broken, _me.player())
	for infected: Infected in _pack():
		var state: String = Infected.State.keys()[infected.state]
		var words: Array[String] = [infected.def_id, state, _me.describe(infected.global_position)]
		_log.say("  left: %s, %s, at %s" % words, _me.player())


## Slowly, unless somebody has already noticed.
func _sneak(goal: Vector2) -> bool:
	for _frame: int in roundi(40 * 60 / AccessSpeed.share()):
		var here: Vector2 = _me.here_now()
		if here.distance_to(goal) <= 14.0:
			_me.bot.steer(Vector2.ZERO)
			return true
		if _me.has_to_react():
			_me.bot.steer(Vector2.ZERO)
			if not await _me.cope():
				return false
		var next: Vector2 = goal
		for corner: Vector2 in _me.bot.path_to(goal):
			if corner.distance_to(here) > 6.0:
				next = corner
				break
		_me.bot.steer(here.direction_to(next) * 0.5)
		var door: MapDoor = _me.nearest("MapDoor", 1.4) as MapDoor
		if door != null and not door.is_open:
			await _me.bot.use(door, 3.0)
		await _me.bot.frames(1)
	return true


## A fight like this needs medicine and most of a day. A careful player searches for the one
## and waits for the other.
func _prepare() -> bool:
	for _day: int in 3:
		await _restock(WANTED_MEDICINE)
		if _me.has_died:
			return false
		while _me.count_healing() < WANTED_MEDICINE:
			if not await _me.craft_by_hand(&"recipe.bandage"):
				break
		# After a night at home, health has to be enough.
		var is_ready: bool = _me.count_healing() >= 2 or _day > 0
		if _me.health_share() < 0.8:
			await _recover()
		is_ready = is_ready and _me.health_share() >= 0.8
		if is_ready and GameClock.hour() < LAST_DEN_HOUR and not _is_late():
			break
		await _night()
	await _me.heal(0.9)
	_log.say("goes to the den with %d medicine" % _me.count_healing(), _me.player())
	return true


## Searches houses that nobody has searched yet until there is enough medicine and wood.
func _restock(wanted: int, wood: int = 0, most: int = 99) -> void:
	var left: int = most
	for place: String in SUPPLIES:
		var has_wood: bool = _me.inventory().count_of(&"item.wood") >= wood
		if left <= 0 or _me.count_healing() >= wanted and has_wood or _has_had_enough():
			return
		if place not in _searched:
			await _search_place(place)
			left -= 1


func _fight_mother() -> bool:
	var system: DenSystem = DenSystem.current(_tree)
	var mother: Infected = null
	for node: Node in _tree.get_nodes_in_group(Groups.INFECTED):
		if (node as Infected).def_id == &"enemy.den_mother":
			mother = node as Infected
	if mother == null:
		_log.fail("the Den Mother is not at home", _me.player())
		return false
	var began: float = GameClock.total_minutes()
	await DenMotherTactics.new(_me.bot, system, mother).run(240.0)
	_log.say("the fight took %d seconds" % roundi(GameClock.total_minutes() - began), _me.player())
	if not await _me.cope():
		return false
	await _me.bot.seconds(1.0)
	# Out in any case: from below no way leads home, and the next try starts at the stairs.
	var has_won: bool = _den_state(SCHOOL).is_cleared
	return await _leave_den() and has_won


# --- People and quests


func _call_wren(answers: Array[String]) -> bool:
	if not await _me.use(_me.nearest("NpcRadioSet")):
		return false
	return await _me.say(answers, GOODBYES)


func _talk(npc: StringName, answers: Array[String]) -> bool:
	var people: NpcSystem = NpcSystem.current(_tree)
	await _me.bot.wait_until(func() -> bool: return people.find(npc) != null, 5.0)
	if people.find(npc) == null:
		_log.say("%s is not here" % npc, _me.player())
		await _me.bot.seconds(20.0)
		return false
	if not await _me.use(people.find(npc)):
		return false
	return await _me.say(answers, GOODBYES)


func _place(id: StringName) -> StoryPlace:
	for node: Node in _tree.get_nodes_in_group(StoryPlace.GROUP):
		if (node as StoryPlace).place_id == id:
			return node as StoryPlace
	return null


func _id(quest: String) -> StringName:
	return StringName("quest.act1." + quest)


func _has_begun(quest: String) -> bool:
	return _quests.state_of(_id(quest)) in [QuestLog.ACTIVE, QuestLog.COMPLETED]


func _is_done(quest: String) -> bool:
	return _quests.state_of(_id(quest)) == QuestLog.COMPLETED


func _wait_done(quest: String) -> bool:
	return await _me.bot.wait_until(func() -> bool: return _is_done(quest), 3.0)


func _wait_stage(quest: String, stage: String) -> bool:
	return await _me.bot.wait_until(
		func() -> bool: return _quests.stage_of(_id(quest)) == StringName(stage), 3.0
	)
