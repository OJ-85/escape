class_name AudioWorld
extends Node
## One per world. Chooses background beds and music from what is going on.

const WIND: StringName = &"sfx.ambience.wind"
const NIGHT: StringName = &"sfx.ambience.night"
const DAWN: StringName = &"sfx.ambience.dawn"
const DAY: StringName = &"sfx.ambience.day"
const RAIN: StringName = &"sfx.ambience.rain"
const DEN: StringName = &"sfx.ambience.den"
const HEART: StringName = &"sfx.player.heartbeat_loop"
const INTERIOR: StringName = &"sfx.ambience.interior"
const SEWER: StringName = &"sfx.ambience.sewer"
const MINE: StringName = &"sfx.ambience.mine"
const ROOFTOP: StringName = &"sfx.ambience.rooftop"
const RAIN_ROOF: StringName = &"sfx.ambience.rain_roof"
const BED_PREFIX: String = "sfx.ambience."
const GROUP: StringName = &"audio_world"
const SUITE_PREFIX: String = "music."
const DEFAULT_SUITE: StringName = &"music.millrace"
const DEN_SUITE: StringName = &"music.den"

var _tuning: TuningTable = Content.tuning(&"audio")
## By instance ID, because a hunter can be freed without a word. True once the player knows of
## it. Music that starts before that would give away what the dark hides.
var _hunters: Dictionary[int, bool] = {}
var _besieged: bool = false
var _uneasy_seconds: float = 0.0
var _until_check: float = 0.0
## The boss that is in the fight, by instance ID, and its suite. It keeps its music for a while
## after it has lost the player.
var _boss: int = 0
var _boss_suite: StringName = &""
## What a set piece asked for with hold_music. Empty most of the time.
var _held_suite: StringName = &""
var _region_bed: StringName = &""
var _held_layers: Dictionary[StringName, float] = {}
var _passes: AudioPasses = AudioPasses.new()
var _last_suite: StringName = &""
## Places the player has been to since the world opened.
var _visited: Dictionary[StringName, bool] = {}


## The one of the open world, or null in menus.
static func current(tree: SceneTree) -> AudioWorld:
	var world: WorldRoot = WorldRoot.current(tree)
	for node: Node in tree.get_nodes_in_group(GROUP):
		if world != null and world.is_ancestor_of(node):
			return node as AudioWorld
	return null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	Events.senses.player_noticed.connect(_on_noticed)
	Events.senses.player_lost.connect(_on_lost)
	Events.combat.entity_died.connect(_on_died)
	Events.hideout.siege_started.connect(_on_siege.bind(true))
	Events.hideout.siege_ended.connect(_on_siege.bind(false))
	Events.world.location_entered.connect(_on_location_entered)
	Events.world.phase_changed.connect(_on_phase_changed)
	_audio().set_music_suite(suite())
	add_child(AudioCalls.new())
	add_child(AudioIdle.new())


func _exit_tree() -> void:
	var audio: AudioSystem = _audio()
	audio.stop_world()
	# When the next world is already there, the music and beds are its business.
	if get_tree().get_nodes_in_group(Groups.WORLD_ROOT).size() > 1:
		return
	audio.ambience.silence()
	audio.set_music_suite(&"")
	for layer: StringName in AudioMusic.LAYERS:
		audio.set_music_layer(layer, 0.0)


func _physics_process(delta: float) -> void:
	_uneasy_seconds = maxf(_uneasy_seconds - delta, 0.0)
	_follow_passes(delta)
	_until_check -= delta
	if _until_check <= 0.0:
		_until_check = _tuning.number("ambience.check_seconds")
		_choose_beds()
		_choose_music()


## Whether anything is after the player.
func is_hunted() -> bool:
	for hunter: int in _hunters.keys():
		if not is_instance_id_valid(hunter):
			_hunters.erase(hunter)
	return not _hunters.is_empty()


## Whether the player knows that something is after them.
func is_chased() -> bool:
	return is_hunted() and _hunters.values().has(true)


func hunts(who: Node) -> bool:
	return _hunters.has(who.get_instance_id())


## The name of the open region without its domain, such as &"stacks". Empty elsewhere.
static func region() -> StringName:
	var regions: RegionService = RegionService.current()
	return StringName(String(regions.region_id).get_slice(".", 1)) if regions != null else &""


## Gives the music to a set piece, such as the run for a way out, until let_go_music. Layers that
## are not named are silent. Call it again to change the layers.
func hold_music(suite_id: StringName, layers: Dictionary[StringName, float]) -> void:
	_held_suite = suite_id
	_held_layers = layers
	_choose_music()


func let_go_music() -> void:
	_held_suite = &""
	_choose_music()


## A set piece comes first, then a boss, then a den, then the region. Regions and bosses find
## their suite by name: `region.stacks` has `music.stacks`, `enemy.gavel` has `music.gavel`.
func suite() -> StringName:
	if _held_suite != &"":
		return _held_suite
	if _boss_suite != &"":
		return _boss_suite
	if _is_in_den():
		return DEN_SUITE
	var own: StringName = _suite_of(region())
	return own if own != &"" else DEFAULT_SUITE


## The suite with the name of a region or an enemy, or &"" when there is none.
static func _suite_of(id: StringName) -> StringName:
	var wanted: String = SUITE_PREFIX + id
	for layer: StringName in AudioMusic.LAYERS:
		if Assets.has(StringName("%s.%s" % [wanted, layer])):
			return StringName(wanted)
	return &""


static func _short(id: StringName) -> StringName:
	return StringName(String(id).get_slice(".", 1))


func _is_in_den() -> bool:
	var dens: DenSystem = DenSystem.current(get_tree())
	return dens != null and dens.is_open()


func _choose_beds() -> void:
	var space: StringName = &""
	var ears: Node2D = _audio().listener()
	if ears != null:
		space = AudioPath.space_at(ears, ears.global_position, LevelBody.level_of(ears))
	var outside: float = 1.0 if space == &"" else _tuning.number("ambience.outside_heard_inside")
	if space == &"sewer" or space == &"mine":
		outside = 0.0
	var night: float = 1.0 if GameClock.is_night() else 0.0
	var beds: AudioAmbience = _audio().ambience
	beds.set_bed(WIND, outside * lerpf(1.0, _tuning.number("ambience.night_wind"), night))
	beds.set_bed(NIGHT, outside * night)
	beds.set_bed(DAWN, outside if GameClock.phase() == &"dawn" else 0.0)
	beds.set_bed(DAY, outside if GameClock.phase() == &"day" else 0.0)
	var lighting: LightingSystem = LightingSystem.current(get_tree())
	var rain: float = lighting.rain if lighting != null else 0.0
	beds.set_bed(RAIN, outside * rain)
	beds.set_bed(RAIN_ROOF, rain if space == &"interior" else 0.0)
	_choose_region_bed(outside)
	var is_high: bool = ears != null and LevelBody.level_of(ears) == Layers.Level.ROOF
	beds.set_bed(ROOFTOP, outside if is_high and space == &"" else 0.0)
	beds.set_bed(INTERIOR, 1.0 if space == &"interior" else 0.0)
	var in_den: bool = _is_in_den()
	beds.set_bed(DEN, 1.0 if in_den else 0.0)
	beds.set_bed(SEWER, 1.0 if space == &"sewer" and not in_den else 0.0)
	beds.set_bed(MINE, 1.0 if space == &"mine" and not in_den else 0.0)
	beds.set_bed(HEART, _heart(ears))


## A region has a bed of its own when there is one with its name.
func _choose_region_bed(amount: float) -> void:
	var bed: StringName = StringName(BED_PREFIX + region()) if region() != &"" else &""
	if bed != _region_bed and _region_bed != &"":
		_audio().ambience.set_bed(_region_bed, 0.0)
	_region_bed = bed if Assets.has(bed) else &""
	if _region_bed != &"":
		_audio().ambience.set_bed(_region_bed, amount)


## How loud the player's own heart is: only when little health is left.
func _heart(player: Node2D) -> float:
	var health: HealthComponent = HealthComponent.of(player) if player != null else null
	if health == null or health.is_dead():
		return 0.0
	var share: float = health.health / health.max_health
	return clampf(1.0 - share / _tuning.number("cues.heart_below"), 0.0, 1.0)


func _choose_music() -> void:
	_find_out()
	if is_chased():
		_uneasy_seconds = _tuning.number("music.uneasy_seconds")
	_follow_boss()
	var layers: Dictionary[StringName, float] = _held_layers if _held_suite != &"" else _layers()
	_audio().set_music_suite(suite())
	for layer: StringName in AudioMusic.LAYERS:
		_audio().set_music_layer(layer, layers.get(layer, 0.0))


func _layers() -> Dictionary[StringName, float]:
	if _besieged:
		var phase: float = _tuning.number("music.tension.%s" % GameClock.phase())
		return {&"siege": 1.0, &"tension": 1.0 if _uneasy_seconds > 0.0 else phase}
	if _uneasy_seconds > 0.0:
		var layers: Dictionary[StringName, float] = {&"tension": 1.0}
		layers[&"chase"] = 1.0 if is_chased() else 0.0
		layers[&"siege"] = 1.0 if is_chased() and _is_boss_furious() else 0.0
		return layers
	var place: StringName = _place()
	if not _passes.is_playing():
		return {}
	return {
		&"explore": _tuning.number("music.explore.%s" % place),
		&"tension": _tuning.number("music.tension.%s" % place)
	}


## What decides which music fits when nothing hunts the player.
func _place() -> StringName:
	return &"den" if _is_in_den() else GameClock.phase()


## Danger ends a calm piece, and after it the player has earned some silence. So do the last
## minutes before night: everything holds its breath.
func _follow_passes(delta: float) -> void:
	var place: StringName = _place()
	if suite() != _last_suite:
		# Another region or a den: an arrival.
		_last_suite = suite()
		_passes.ask()
	if _besieged or _uneasy_seconds > 0.0 or _held_suite != &"" or _is_before_night(place):
		_passes.fall_silent(place)
	elif _passes.advance(delta, place):
		_audio().music.next_piece()


func _is_before_night(place: StringName) -> bool:
	if place != GameClock.DUSK:
		return false
	var night: float = Content.tuning(&"clock").number("phase_start.night")
	return (night - GameClock.hour()) * 60.0 <= _tuning.number("music.passes.hush_minutes")


## Finds a boss among the hunters, and lets go of one that has lost the player for good.
func _follow_boss() -> void:
	if _uneasy_seconds <= 0.0 or not is_instance_id_valid(_boss):
		_boss = 0
		_boss_suite = &""
	if _boss != 0:
		return
	for id: int in _hunters:
		if not _hunters[id]:
			continue
		var def: EnemyDef = instance_from_id(id).get(&"def") as EnemyDef
		if def != null and def.has_tag(&"boss") and _suite_of(_short(def.id)) != &"":
			_boss = id
			_boss_suite = _suite_of(_short(def.id))
			return


## The second half of a boss fight.
func _is_boss_furious() -> bool:
	if not is_instance_id_valid(_boss):
		return false
	var health: HealthComponent = HealthComponent.of(instance_from_id(_boss) as Node)
	return health != null and health.health < health.max_health * _tuning.number("music.fury_below")


func _on_location_entered(location: StringName) -> void:
	if not _visited.has(location):
		_visited[location] = true
		_passes.ask()


func _on_phase_changed(_from: StringName, to: StringName) -> void:
	if to == GameClock.DAWN:
		_passes.ask()


func _on_noticed(by: Node) -> void:
	var id: int = by.get_instance_id()
	_hunters[id] = _hunters.get(id, false)


## The player finds out about a hunter by seeing it, or when it is close enough to feel.
func _find_out() -> void:
	if not is_hunted():
		return
	var was_chased: bool = is_chased()
	for id: int in _hunters:
		_hunters[id] = _hunters[id] or _is_known(instance_from_id(id) as Node2D)
	# Once for each hunt, not for everyone who joins it.
	if not was_chased and is_chased() and _uneasy_seconds <= 0.0:
		Services.audio.play_ui(&"sfx.progress.noticed")


func _is_known(hunter: Node2D) -> bool:
	var ears: Node2D = _audio().listener()
	var senses: SensesSystem = SensesSystem.current(get_tree())
	if hunter == null or ears == null or senses == null:
		return true
	var away: float = Units.to_metres(hunter.global_position.distance_to(ears.global_position))
	return away <= _tuning.number("music.felt_m") or senses.player_sees(hunter)


func _on_lost(by: Node) -> void:
	_hunters.erase(by.get_instance_id())


func _on_died(entity: Node, _info: DamageInfo) -> void:
	_hunters.erase(entity.get_instance_id())
	if entity.get_instance_id() == _boss:
		# Relief at once, unless something else is still hunting.
		_boss = 0
		_boss_suite = &""
		_uneasy_seconds = 0.0


func _on_siege(_hideout_id: StringName, active: bool) -> void:
	_besieged = active


func _audio() -> AudioSystem:
	return Services.audio as AudioSystem
