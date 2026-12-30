extends Node
## Plays one night at home in a real region, with a defender and the equipment that a run
## usually has by then. Use it through tools/balance/nights.sh.

const NIGHTS: String = "res://content/balance/nights.json"
const DEFAULTS: Dictionary[String, String] = {
	"night": "act1_early", "mode": "standard", "seed": "1", "skill": "0.6"
}
## Shortly before nightfall.
const HOUR: float = 22.9

var _spec: Dictionary = {}
var _bot: Bot = null
var _home: Hideout = null


func _ready() -> void:
	var options: Dictionary[String, String] = DEFAULTS.duplicate()
	for argument: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2 or not DEFAULTS.has(parts[0]):
			_stop("Unknown option %s" % argument)
			return
		options[parts[0]] = parts[1]
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NIGHTS))
	if not all.has(options["night"]):
		_stop("No such night. Known: %s" % ", ".join(all.keys()))
		return
	_spec = all[options["night"]]
	await _open(options)
	_place()
	await _bot.frames(30)
	_prepare_home()
	_equip()
	var day: int = _spec["day"] as int
	GameClock.set_time(day, HOUR)
	var director: NightDirector = NightDirector.current(get_tree())
	Events.hideout.heat_changed.emit(_home.area.id, _spec["heat"] as float)
	for _try: int in 8:
		# The Viral Load asks for a mutation, which pauses the game.
		if get_tree().paused:
			await HomeDefender.leave_menu(_bot)
		await _bot.wait_until(func() -> bool: return director.plan != null, 5.0)
	if director.plan == null:
		_stop("No night began: %s" % GameFlow.STATE_NAMES[GameFlow.state])
		return
	var melee: StringName = StringName("item." + (_spec["melee"] as String))
	var gun: String = _spec["gun"]
	var defender: HomeDefender = HomeDefender.new(
		_bot,
		_home,
		options["skill"].to_float(),
		melee,
		&"" if gun == "" else StringName("item." + gun)
	)
	var units: int = director.plan.units()
	var budget: float = director.plan.budget
	var has_survived: bool = await defender.run()
	var inventory: InventoryComponent = InventoryComponent.of(_bot.player)
	print(
		(
			"NIGHT,%s,%s,%s,%s,%.2f,%.0f,%d,%d,%d,%.2f,%.0f,%d,%.2f,%s"
			% [
				options["night"],
				options["mode"],
				options["seed"],
				options["skill"],
				RunMode.current().damage_taken(),
				budget,
				units,
				int(has_survived),
				defender.kills,
				defender.least_health,
				defender.damage,
				_medicine(inventory),
				GameClock.hour(),
				defender.worst()
			]
		)
	)
	Bot.let_go()
	(Services.other(&"flow") as FlowService).autosave.stop()
	get_tree().quit()


func _open(options: Dictionary[String, String]) -> void:
	(Services.save as SaveFiles).folder = "user://balance"
	ProjectSettings.set_setting("navigation/world/region_use_async_iterations", false)
	Content.tuning(&"senses").override("sight.cone_rays", 2)
	Content.tuning(&"senses").override("sight.near_rays", 1)
	get_tree().current_scene = null
	GameFlow.force(GameFlow.State.MENU)
	RegionPlay.play_instead(StringName("region." + (_spec["region"] as String)))
	RunMode.current().next_id = StringName(options["mode"])
	var flow: FlowService = Services.other(&"flow") as FlowService
	await flow.new_game(&"slot_1", options["seed"].to_int())
	flow.autosave.stop()
	_bot = Bot.new(get_tree())


func _place() -> void:
	var id: String = "location.%s.%s" % [_spec["region"], _spec["home"]]
	for node: Node in get_tree().get_nodes_in_group(MapLocation.GROUP):
		var location: MapLocation = node as MapLocation
		if location.location_id != StringName(id):
			continue
		var at: Vector2 = location.markers(&"rest")[0].global_position() + Vector2(0, 32)
		WorldStreamer.current(get_tree()).load_now(at)
		(_bot.player as PlayerController).place(at, Layers.Level.STREET)


func _prepare_home() -> void:
	var here: Vector2 = _bot.player.global_position
	for node: Node in get_tree().root.find_children("*", "Hideout", true, false):
		if (node as Hideout).area.world_rect().has_point(here):
			_home = node as Hideout
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		if (node as Node2D).global_position.distance_to(here) < Units.m(25):
			node.queue_free()
	_home.state.claim(_home.area)
	var windows: int = 0
	var share: float = _spec["windows"]
	for place: HideoutBarricade in HideoutSystem.current(get_tree()).barricades(_home.area.id):
		var door: MapDoor = place.host as MapDoor
		if door != null and door.is_open:
			door.close()
		if door == null:
			windows += 1
		# Of the windows a share, spread evenly.
		if door != null or floori(windows * share) > floori((windows - 1) * share):
			place.load_state({"built": true, "health": 400.0})


func _equip() -> void:
	Debug.execute("inventory clear")
	# What the mode takes from the containers is missing in the pockets too.
	var plenty: float = Content.tuning(&"loot").number("abundance")
	_give("bandage", roundi((_spec["bandages"] as float) * plenty))
	_give("first_aid_kit", roundi((_spec["kits"] as float) * plenty))
	_give("wood", roundi((_spec["wood"] as float) * plenty))
	for item: String in _spec["wear"]:
		_give(item, 1)
		Debug.execute("equip item." + item)
	var gun: String = _spec["gun"]
	if gun != "":
		_give(gun, 1)
		var ammo: String = "shells" if gun == "shotgun" else "pistol_rounds"
		_give(ammo, roundi((_spec["rounds"] as float) * plenty))
	_give(_spec["melee"] as String, 1)
	Debug.execute("equip item." + (_spec["melee"] as String))
	MeterComponent.of(_bot.player, MeterComponent.VIRAL_LOAD).value = _spec["viral"] as float
	var health: HealthComponent = HealthComponent.of(_bot.player)
	health.revive(health.max_health)


func _give(item: String, count: int) -> void:
	var inventory: InventoryComponent = InventoryComponent.of(_bot.player)
	var id: StringName = StringName("item." + item)
	var most: int = maxi((Content.items.get_def(id) as ItemDef).stack_max, 1)
	while count > 0:
		inventory.give(ItemStack.create(id, mini(count, most)))
		count -= most


func _medicine(inventory: InventoryComponent) -> int:
	return inventory.count_of(&"item.bandage") + inventory.count_of(&"item.first_aid_kit")


func _stop(message: String) -> void:
	printerr(message)
	get_tree().quit(2)
