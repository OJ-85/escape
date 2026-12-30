class_name AirFlightLayer
extends UiLayer
## The flight on the screen, over a world that stands still. Reads the controls, plays the sounds
## and says when it is over. The rules are in AirFlight.

signal landed

const LAYER: int = 45
const FADE_SECONDS: float = 1.6
const TRANSPONDER: StringName = &"air.transponder"
const ROTOR_EVERY: float = 2.4

## Whether somebody aboard knows engines.
var is_helped: bool = false
var flight: AirFlight = null
## Steers instead of the player, for bots: `func(flight) -> Vector2`.
var autopilot: Callable = Callable()

var _view: AirFlightView = null
var _hud: AirFlightHud = null
var _pause: UiPauseScreen = null
var _shade: ColorRect = ColorRect.new()
var _fade_tween: Tween = null
var _until_rotor: float = 0.0
var _is_down: bool = false
## Buttons held when the pause page closes must not also burn a flare.
var _waits_for_release: bool = true


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	super()
	_shade.color = Color.BLACK
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameFlow.state == GameFlow.State.PLAYING:
		GameFlow.change_to(GameFlow.State.PAUSED)
	Events.app.flow_changed.connect(_on_flow_changed)
	_start()


func _physics_process(delta: float) -> void:
	if _pause != null or _is_down:
		return
	if flight.is_over:
		return
	if Input.is_action_just_pressed(&"pause"):
		_open_pause()
		return
	var steer: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if autopilot.is_valid():
		steer = autopilot.call(flight) as Vector2
	if _waits_for_release:
		_waits_for_release = Input.is_action_pressed(&"interact")
	elif Input.is_action_just_pressed(&"interact"):
		flight.burn_flare()
	# The world stands still meanwhile, so the chosen speed does not reach here by itself.
	flight.advance(delta * AccessSpeed.share(), steer)
	_until_rotor -= delta
	if _until_rotor <= 0.0:
		_until_rotor = ROTOR_EVERY
		Services.audio.play_ui(&"sfx.world.distant_helicopter")
	_view.refresh(delta)
	_hud.refresh(flight, delta)


## Skips the fade at the start. For pictures.
func show_now() -> void:
	_fade_tween.kill()
	_shade.modulate.a = 0.0


func _start() -> void:
	for child: Node in [_view, _hud]:
		if child != null:
			child.queue_free()
	_is_down = false
	_waits_for_release = true
	var course: AirFlightCourse = AirFlightCourse.make(Rng.fixed(&"air_flight", &"course"))
	var harm: float = RunMode.current().damage_taken()
	flight = AirFlight.new(course, Rng.stream(&"air_flight"), harm, is_helped)
	var quests: QuestLog = QuestLog.current(get_tree())
	flight.has_transponder = quests != null and quests.has_flag(TRANSPONDER)
	_view = AirFlightView.new()
	_view.flight = flight
	add_child(_view)
	move_child(_view, 0)
	_hud = AirFlightHud.new()
	_hud.again.connect(_start)
	root.add_child(_hud)
	root.add_child(_shade)
	root.move_child(_shade, -1)
	_connect_flight()
	_view.refresh(0.0)
	_hud.refresh(flight, 0.0)
	_hud.say(&"heists.air.say_box" if flight.has_transponder else &"air.flight.say_start")
	_fade(1.0, 0.0)


func _connect_flight() -> void:
	flight.seen.connect(_hud.say.bind(&"air.flight.say_seen"))
	flight.lost_sight.connect(_hud.say.bind(&"air.flight.say_lost"))
	flight.drones_came.connect(_on_drones_came)
	flight.line_ahead.connect(_hud.say.bind(&"air.flight.say_line"))
	flight.hit.connect(_on_hit)
	flight.shot_fired.connect(
		func(_at: Vector2) -> void: Services.audio.play_ui(&"sfx.machine.turret_shot")
	)
	flight.flare_burnt.connect(
		func(_at: Vector2) -> void: Services.audio.play_ui(&"sfx.weapon.flare")
	)
	flight.shell_burst.connect(_on_burst.bind(16.0))
	flight.drone_down.connect(_on_burst.bind(9.0))
	flight.crashed.connect(_on_crashed)
	flight.escaped.connect(_on_escaped)


func _on_drones_came() -> void:
	_hud.say(&"air.flight.say_drones")
	Services.audio.play_ui(&"sfx.machine.drone_notice")


func _on_hit(at: Vector2) -> void:
	_view.show_burst(at, 7.0)
	Services.audio.play_ui(&"sfx.combat.block")
	if flight.hull < flight.hull_max * 0.6 and flight.hull > 0.0:
		_hud.say(&"air.flight.say_hit")


func _on_burst(at: Vector2, size: float) -> void:
	_view.show_burst(at, size)
	Services.audio.play_ui(&"sfx.weapon.explosion")


func _on_crashed() -> void:
	Services.audio.play_ui(&"sfx.weapon.explosion")
	await _fade(0.0, 1.0).finished
	if RunMode.current().is_one_life():
		GameFlow.change_to(GameFlow.State.PLAYING)
		_kill_player()
		queue_free()
		return
	_is_down = true
	_hud.show_down()
	_fade(1.0, 0.0)


## The screen stays black until the ending takes over, which happens a moment later.
func _on_escaped() -> void:
	await _fade(0.0, 1.0).finished
	GameFlow.change_to(GameFlow.State.PLAYING)
	landed.emit()


func _kill_player() -> void:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	var health: HealthComponent = HealthComponent.of(player)
	health.apply_damage(DamageInfo.create(health.max_health * 100.0, DamageInfo.BLUNT))


func _fade(from: float, to: float) -> Tween:
	_shade.modulate.a = from
	if _fade_tween != null:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_shade, ^"modulate:a", to, FADE_SECONDS)
	return _fade_tween


func _open_pause() -> void:
	_pause = UiPauseScreen.new()
	_pause.closed.connect(_on_pause_closed)
	root.add_child(_pause)


func _on_pause_closed() -> void:
	_pause = null
	_waits_for_release = true


func _on_flow_changed(_from: StringName, _to: StringName) -> void:
	if GameFlow.state in [GameFlow.State.MENU, GameFlow.State.LOADING, GameFlow.State.ENDING]:
		queue_free()
