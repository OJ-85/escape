class_name PlaythroughLog
extends RefCounted
## What happened in a playthrough: one row of numbers for each day, and the first thing that
## stopped it.

const COLUMNS: Array[String] = [
	"kills", "bites", "damage", "healed", "deaths", "searched", "crafted", "waves", "boards_lost"
]

## The first thing the bot could not get past, or empty.
var problem: String = ""

var _rows: Dictionary[int, Dictionary] = {}
var _ends: Dictionary[int, Dictionary] = {}


func _init() -> void:
	Events.combat.entity_died.connect(_on_died)
	Events.combat.entity_damaged.connect(_on_damaged)
	Events.player.died.connect(func(_info: DamageInfo) -> void: count("deaths"))
	Events.items.container_opened.connect(_on_container_opened)
	Events.items.used.connect(_on_used)
	Events.items.crafted.connect(func(_who: Node, _stack: ItemStack) -> void: count("crafted"))
	NightDirector.events().wave_released.connect(_on_wave)


func count(column: String, amount: float = 1.0) -> void:
	var row: Dictionary = _rows.get_or_add(GameClock.day(), {})
	row[column] = (row.get(column, 0.0) as float) + amount


## Prints a line with the time in the game and where the player is.
func say(text: String, player: Node2D = null) -> void:
	var hour: float = GameClock.hour()
	var place: String = ""
	if is_instance_valid(player):
		place = "  %3d health" % roundi(HealthComponent.of(player).health)
	print(
		(
			"%4ds day %d %02d:%02d%s  %s"
			% [
				roundi(Time.get_ticks_msec() / 1000.0),
				GameClock.day(),
				floori(hour),
				floori(fmod(hour, 1.0) * 60.0),
				place,
				text
			]
		)
	)


func fail(text: String, player: Node2D = null) -> void:
	if problem == "":
		problem = text
	say("PROBLEM: " + text, player)


## Notes what the player has at the end of a day.
func close_day(day: int, player: Node2D) -> void:
	if player == null:
		return
	var inventory: InventoryComponent = InventoryComponent.of(player)
	if inventory == null:
		return
	var medicine: int = 0
	for grid: ItemGrid in [inventory.hotbar, inventory.backpack]:
		for index: int in grid.size():
			var def: ItemDef = ItemDef.of(grid.at(index))
			if def != null and def.has_tag(InventoryComponent.HEALING_TAG):
				medicine += grid.at(index).count
	_ends[day] = {
		"health": roundi(HealthComponent.of(player).health),
		"viral_load": roundi(MeterComponent.of(player, MeterComponent.VIRAL_LOAD).value),
		"medicine": medicine,
		"wood": inventory.count_of(&"item.wood"),
	}


func to_csv(run_seed: int) -> String:
	var lines: Array[String] = [
		"seed,day," + ",".join(COLUMNS) + ",health,viral_load,medicine,wood"
	]
	for day: int in _days():
		var cells: Array[String] = [str(run_seed), str(day)]
		for column: String in COLUMNS:
			cells.append(str(roundi(_rows.get(day, {}).get(column, 0.0) as float)))
		for column: String in ["health", "viral_load", "medicine", "wood"]:
			cells.append(str(_ends.get(day, {}).get(column, "")))
		lines.append(",".join(cells))
	return "\n".join(lines) + "\n"


func summary(run_seed: int) -> String:
	return "\n" + to_csv(run_seed).replace(",", "\t")


func _days() -> Array[int]:
	var days: Array[int] = []
	for day: int in _rows:
		days.append(day)
	for day: int in _ends:
		if day not in days:
			days.append(day)
	days.sort()
	return days


func _on_died(entity: Node, _info: DamageInfo) -> void:
	if entity is Infected or entity is HumanUnit:
		count("kills")
	elif entity is HideoutBarricade:
		count("boards_lost")


func _on_damaged(entity: Node, info: DamageInfo) -> void:
	if entity.is_in_group(Groups.PLAYER):
		count("damage", info.amount)
		if is_instance_valid(info.source) and info.amount >= 5.0:
			say(
				"  hit by %s for %d" % [_name_of(info.source), roundi(info.amount)],
				entity as Node2D
			)
		if info.type == DamageInfo.BITE:
			count("bites")


func _name_of(attacker: Node) -> String:
	var infected: Infected = attacker as Infected
	return String(infected.def_id) if infected != null else String(attacker.name)


func _on_container_opened(_actor: Node, _container: Node) -> void:
	count("searched")


func _on_used(_actor: Node, stack: ItemStack) -> void:
	if ItemDef.of(stack).has_tag(InventoryComponent.HEALING_TAG):
		count("healed")


func _on_wave(_index: int, _units: int) -> void:
	count("waves")
