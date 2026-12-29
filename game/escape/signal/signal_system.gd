class_name SignalSystem
extends Node
## The last night of the Signal route: the broadcast from the mast of Channel 9 and the siege
## that it brings. A world system, saved as `signal`. See docs/features/signal.md.
##
## The quest of the last step says how far things are. This runs what happens in its stages.

## Why nothing goes out, the most urgent first.
enum Trouble { NONE, BROKEN, POWER, FEED, NOBODY, REEL }

const GROUP: StringName = &"signal_system"
const SECTION: StringName = &"signal"
const FINALE: StringName = &"quest.signal.finale"
const READY: StringName = &"ready"
const HOLD: StringName = &"hold"
## Flags of the story. The quest of the last step waits for them.
const POWERED: StringName = &"signal.power"
const ON_AIR: StringName = &"signal.on_air"
const CORRIDOR: StringName = &"signal.corridor"
const LOST: StringName = &"signal.lost"
const LOAD_ID: StringName = &"signal_transmitter"
const NEVER: float = -1.0
## More minutes than this at once are a jump of the clock and not time on the air.
const LEAP: float = 10.0
const SLOW_TICK_SECONDS: float = 1.0

var broadcast: SignalBroadcast = SignalBroadcast.new()
var mast: SignalMast = null
## The waves of the siege, in minutes since nightfall. Null while there is none.
var plan: NightPlan = null

var _nightfall: float = 0.0
var _minutes: float = NEVER
## Those of a wave that have not appeared yet.
var _queue: Array[StringName] = []
var _queue_from: Vector2 = NightEntry.NOWHERE
var _until_spawn: float = 0.0
var _until_slow_tick: float = 0.0
var _has_music: bool = false
var _tuning: TuningTable = Content.tuning(&"signal")


static func current(tree: SceneTree) -> SignalSystem:
	return tree.get_first_node_in_group(GROUP) as SignalSystem


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	broadcast.reel_sent.connect(_on_reel_sent)
	broadcast.feed_tripped.connect(_on_feed_tripped)
	Events.player.respawned.connect(func(_body: Node2D) -> void: lose())
	Services.save.register_section(SECTION, save_state, load_state)


func _physics_process(delta: float) -> void:
	_until_slow_tick -= delta
	if _until_slow_tick <= 0.0:
		_until_slow_tick = SLOW_TICK_SECONDS
		_slow_tick()
	var now: float = GameClock.total_minutes()
	var passed: float = now - _minutes if _minutes != NEVER else 0.0
	_minutes = now
	if not is_siege() or _is_player_dead():
		return
	if passed > 0.0 and passed <= LEAP and is_on_air():
		broadcast.advance(passed)
	_release_waves()
	_spawn_next(delta)
	if _is_time_to_open() and is_on_air():
		_open_corridor()
	elif GameClock.phase() == GameClock.DAY:
		lose()


# --- How things are


func stage() -> StringName:
	var quests: QuestLog = QuestLog.current(get_tree())
	return quests.stage_of(FINALE) if quests != null else &""


func is_siege() -> bool:
	return stage() == HOLD


func waits_for_start() -> bool:
	return stage() == READY and mast != null


func has_power() -> bool:
	return mast != null and mast.home().power.is_powered()


## Whether the carrier stands. Between two reels it does not.
func is_on_air() -> bool:
	return is_siege() and trouble() == Trouble.NONE


func trouble() -> Trouble:
	var transmitter: SignalTransmitter = SignalTransmitter.current(get_tree())
	if transmitter != null and transmitter.health.is_dead():
		return Trouble.BROKEN
	if mast == null or not mast.home().power.feeds(LOAD_ID):
		return Trouble.POWER
	if not broadcast.is_feed_up:
		return Trouble.FEED
	if _player() == null or not mast.covers(_player().global_position):
		return Trouble.NOBODY
	if not broadcast.is_loaded and not broadcast.is_sent():
		return Trouble.REEL
	return Trouble.NONE


## Why it cannot start now, as a text key, or empty.
func start_problem() -> StringName:
	if not GameClock.is_night():
		return &"signal.toast.too_light"
	if _minutes_to_day() < broadcast.minutes_left() + _tuning.number("broadcast.spare_minutes"):
		return &"signal.toast.too_late"
	if not has_power():
		return &"signal.toast.no_power"
	return &""


# --- What the player does


func start() -> bool:
	broadcast.load_state(SignalBroadcast.new().save_state())
	var problem: StringName = start_problem()
	if (
		problem == &""
		and not mast.home().power.connect_load(LOAD_ID, _tuning.number("power.load_w"))
	):
		problem = &"hideout.power.overload"
	if problem != &"":
		Events.ui.toast_requested.emit(problem, {})
		return false
	SignalTransmitter.current(get_tree()).restore()
	_begin_siege()
	QuestLog.current(get_tree()).set_flag(ON_AIR)
	QuestLog.current(get_tree()).refresh()
	Services.audio.play_ui(&"sfx.signal.on_air")
	load_reel()
	return true


func load_reel() -> void:
	if not broadcast.load_reel():
		return
	var name_of_reel: StringName = SignalBroadcast.REELS[broadcast.reel]
	_say(StringName("dialogue.signal.reel_%s" % name_of_reel))
	Services.audio.play_ui(&"sfx.signal.reel")
	_play_music()
	if broadcast.reel == _tuning.integer("decoy.troops_at_reel"):
		_land_troops()


## The Authority follows the siren back to whoever set it off.
func _land_troops() -> void:
	if not QuestLog.current(get_tree()).has_flag(SignalNight.DECOY):
		return
	for _one: int in _tuning.integer("decoy.troopers"):
		var from: Vector2 = _entry()
		if from != NightEntry.NOWHERE:
			var system: HumanSystem = HumanSystem.current(get_tree())
			var unit: HumanUnit = system.spawn(&"enemy.fca_trooper", from, Layers.Level.STREET)
			unit.provoke()
			unit.warn(_player(), _player().global_position)
	Events.ui.toast_requested.emit(&"heists.signal.troops", {})


## The night is over and the Line is still shut. The quest fails, and the route goes back to
## the board.
func lose() -> void:
	if is_siege():
		_end_siege()
		QuestLog.current(get_tree()).set_flag(LOST)


# --- Saving


func save_state() -> Dictionary:
	var planned: Variant = null
	if plan != null:
		planned = plan.to_dict()
	return {"broadcast": broadcast.save_state(), "plan": planned, "nightfall": _nightfall}


func load_state(state: Dictionary) -> void:
	broadcast.load_state(state["broadcast"] as Dictionary)
	_nightfall = state["nightfall"] as float
	plan = null
	if state["plan"] is Dictionary:
		plan = NightPlan.from_dict(state["plan"] as Dictionary)
	_queue.clear()
	_minutes = NEVER
	_has_music = false


# --- The mast


## False while the player is in a region without the mast.
func find_mast() -> bool:
	if mast == null:
		var location: MapLocation = SignalMast.in_world(get_tree())
		if location != null:
			mast = SignalMast.create(location)
			add_child(mast)
	return mast != null


func _slow_tick() -> void:
	if not find_mast():
		return
	var quests: QuestLog = QuestLog.current(get_tree())
	if quests.has_flag(POWERED):
		mast.open_up()
	if not is_siege():
		return
	if not _has_music:
		_play_music()
	if StoryRules.all_met([{"if": "companion_skill", "skill": "repair"}]):
		_help_mend()
	var director: NightDirector = NightDirector.current(get_tree())
	# The director would send its own night on top, also after a save was loaded.
	if director != null and GameClock.is_night():
		if director.plan == null or not director.plan.waves.is_empty():
			director.begin_night(SignalNight.quiet(director.conditions()))


## A companion who knows machines keeps the transmitter going, but cannot rebuild it.
func _help_mend() -> void:
	var transmitter: SignalTransmitter = SignalTransmitter.current(get_tree())
	if transmitter != null:
		transmitter.health.heal(_tuning.number("transmitter.companion_per_second"))


# --- The siege


func _begin_siege() -> void:
	var director: NightDirector = NightDirector.current(get_tree())
	var clock: TuningTable = Content.tuning(&"clock")
	var since: float = fposmod(
		GameClock.hour() - clock.number("phase_start.night"), GameClock.HOURS
	)
	_nightfall = GameClock.total_minutes() - since * 60.0
	_queue.clear()
	if director == null:
		return
	var usual: NightConditions = director.conditions()
	var key: StringName = StringName("night_%d" % GameClock.day())
	plan = SignalNight.on(usual).plan(Rng.fixed(SECTION, key), since * 60.0)
	director.begin_night(SignalNight.quiet(usual))


func _end_siege() -> void:
	plan = null
	_queue.clear()
	if mast != null:
		mast.home().power.disconnect_load(LOAD_ID)
	if AudioWorld.current(get_tree()) != null:
		AudioWorld.current(get_tree()).let_go_music()
	_has_music = false


func _release_waves() -> void:
	if plan == null or not _queue.is_empty():
		return
	var minute: float = GameClock.total_minutes() - _nightfall
	for wave: Dictionary in plan.waves:
		if wave["done"] as bool or minute < (wave["minute"] as float):
			continue
		var from: Vector2 = _entry()
		if from == NightEntry.NOWHERE:
			return
		wave["done"] = true
		_queue_from = from
		var units: Dictionary = wave["units"]
		for id: String in units:
			var def: NightSpawnDef = (
				Content.registry(&"night_spawns").get_def(StringName(id)) as NightSpawnDef
			)
			for _unit: int in units[id] as int:
				_queue.append(def.enemy)
		return


func _spawn_next(delta: float) -> void:
	_until_spawn -= delta
	if _queue.is_empty() or _until_spawn > 0.0:
		return
	_until_spawn = _tuning.number("siege.gap_seconds")
	var director: NightDirector = NightDirector.current(get_tree())
	if director == null or director.attackers().size() >= _tuning.integer("siege.live_limit"):
		return
	# A wave comes from several sides once it is large, or when the player has seen where from.
	var is_new_side: bool = _queue.size() % _tuning.integer("siege.units_per_side") == 0
	if is_new_side or not director.entry_finder().is_hidden(_queue_from):
		var other: Vector2 = _entry()
		if other == NightEntry.NOWHERE:
			return
		_queue_from = other
	director.spawn(_queue.pop_front() as StringName, _queue_from, Layers.Level.STREET)


## A place around the building that the player does not see, or NOWHERE. The director looks for
## its own near the player and gives up at closed doors, which here are what it is all about.
func _entry() -> Vector2:
	var finder: NightEntry = NightDirector.current(get_tree()).entry_finder()
	var ring: Rect2 = mast.area.world_rect().grow(Units.m(_tuning.number("siege.ring_m")))
	var reach: float = Units.m(_tuning.number("siege.reach_m"))
	var step: float = Units.m(_tuning.number("siege.step_m"))
	var open: Array[Vector2] = []
	for side: int in 4:
		var from: Vector2 = [
			ring.position,
			Vector2(ring.end.x, ring.position.y),
			ring.end,
			Vector2(ring.position.x, ring.end.y),
		][side]
		var along: Vector2 = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][side]
		var length: float = ring.size.x if side % 2 == 0 else ring.size.y
		for index: int in floori(length / step):
			var at: Vector2 = from + along * step * index
			if at.distance_to(_player().global_position) <= reach and finder.is_hidden(at):
				open.append(at)
	if open.is_empty():
		return NightEntry.NOWHERE
	return open[Rng.stream(SECTION).randi_range(0, open.size() - 1)]


# --- The end of the night


## The Line opens at dawn, or an hour earlier when Captain Reyes holds the gate.
func _is_time_to_open() -> bool:
	if not broadcast.is_sent():
		return false
	var early: bool = QuestLog.current(get_tree()).has_flag(&"main.reyes_ally")
	var hour: float = _tuning.number("corridor.reyes_hour" if early else "corridor.hour")
	return GameClock.hour() >= hour and _minutes_to_day() <= GameClock.HOURS * 60.0 / 2.0


func _open_corridor() -> void:
	_end_siege()
	_say(&"dialogue.signal.corridor_open")
	QuestLog.current(get_tree()).set_flag(CORRIDOR)
	QuestLog.current(get_tree()).refresh()


## By day the wave does not carry over the hills.
func _minutes_to_day() -> float:
	var day_hour: float = Content.tuning(&"clock").number("phase_start.day")
	return fposmod(day_hour - GameClock.hour(), GameClock.HOURS) * 60.0


func _on_reel_sent(index: int) -> void:
	Services.audio.play_ui(&"sfx.signal.reel_out")
	_say(StringName("dialogue.signal.sent_%s" % SignalBroadcast.REELS[index]))
	_play_music()


func _on_feed_tripped() -> void:
	Services.audio.play_ui(&"sfx.signal.trip")
	Events.ui.toast_requested.emit(&"signal.toast.feed_down", {})
	_say(&"dialogue.signal.trip")


func _say(message: StringName) -> void:
	var radio: NpcRadio = NpcRadio.current(get_tree())
	if radio != null:
		radio.send(message)


## The siege of the region at first, and from the last reel on the music of the way out.
func _play_music() -> void:
	var world: AudioWorld = AudioWorld.current(get_tree())
	_has_music = true
	if world == null or broadcast.reel < SignalBroadcast.REELS.size() - 1:
		return
	var layers: Dictionary[StringName, float] = {&"tension": 1.0, &"siege": 0.7}
	if broadcast.is_sent():
		layers[&"chase"] = 0.8
	world.hold_music(&"music.way_out", layers)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D


func _is_player_dead() -> bool:
	return _player() == null or HealthComponent.of(_player()).is_dead()
