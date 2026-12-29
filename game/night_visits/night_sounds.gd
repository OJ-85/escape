extends NightEvent
## Something can be heard and not seen. It may draw the infected away, hold the next waves back,
## or bring somebody at the end.
##
## Params: `sounds`, `times`, `every_seconds`, `away_m`, and optional: `line_key` for the player,
## `lures`, `noise`, `hold_minutes`, `enemies`.

var _at: Vector2 = Vector2.ZERO
var _times: int = 0
var _until_next: float = 0.0


func begin() -> bool:
	var angle: float = director.random().randf() * TAU
	var away: Vector2 = Vector2.from_angle(angle) * Units.m(def.param("away_m"))
	_at = director.player().global_position + away
	if def.params.has("line_key"):
		var line: StringName = StringName(def.params["line_key"] as String)
		Events.ui.subtitle_requested.emit(&"", line, NpcRadio.reading_seconds(line))
	if def.params.has("hold_minutes"):
		_hold_waves(def.param("hold_minutes"))
	return true


func tick(delta: float) -> void:
	_until_next -= delta
	if _until_next > 0.0:
		return
	if _times >= roundi(def.param("times")):
		_bring_enemies()
		end()
		return
	var sounds: Array = def.params["sounds"]
	if not sounds.is_empty():
		var sound: StringName = StringName(sounds[_times % sounds.size()] as String)
		Services.audio.play_at(sound, _at, Layers.Level.STREET)
	_times += 1
	_until_next = def.param("every_seconds")
	if def.params.get("lures", false):
		for infected: Infected in director.attackers():
			if (
				infected.state == Infected.State.IDLE
				or infected.state == Infected.State.INVESTIGATE
			):
				infected.behaviour.investigate(_at)
	if def.params.has("noise"):
		var noise: StringName = StringName(def.params["noise"] as String)
		EncounterStage.noise_at(WorldRoot.current(director.get_tree()), noise, _at)


## Waves that have not come yet come later, but still during the night.
func _hold_waves(minutes: float) -> void:
	for wave: Dictionary in director.plan.waves if director.plan != null else []:
		if not wave["done"] as bool:
			var latest: float = maxf(wave["minute"] as float, def.param("latest_minute"))
			wave["minute"] = minf((wave["minute"] as float) + minutes, latest)


func _bring_enemies() -> void:
	var enemies: Array[StringName] = []
	for id: String in def.params.get("enemies", []):
		enemies.append(StringName(id))
	if not enemies.is_empty():
		director.send(enemies)
