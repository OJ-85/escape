class_name FirstPlayable
extends PlayScene
## Gate A12: one block where every core system works together, with a goal to reach.
## The radio names the goal, two keys lead to the gate, and walking out of it ends the run.

const LOCATION: StringName = &"location.millrace.first_playable"
const ENDING: StringName = &"first_playable"
const SPEAKER: StringName = &"first_playable.radio"
const PLAYER_SAVE: StringName = &"player"
const HINTS: Dictionary[StringName, StringName] = {
	&"item.shop_key": &"first_playable.hint.shop_key",
	&"item.gate_key": &"first_playable.hint.gate_key",
}

var _tuning: TuningTable = Content.tuning(&"first_playable")
var _exit: Vector2 = Vector2.INF
var _is_over: bool = false

@onready var _map: MapLocation = $Map


func prepare(report: Callable) -> void:
	var is_new: bool = not Services.save.has_state(PLAYER_SAVE)
	if is_new:
		GameClock.set_time(_tuning.integer("start.day"), _tuning.number("start.hour"))
	_exit = _map.markers(&"exit")[0].global_position()
	var streamer: WorldStreamer = WorldStreamer.current(get_tree())
	streamer.load_now(player_position)
	report.call(0.7)
	super(report)
	# A loaded run may start somewhere else.
	streamer.load_now(player.global_position)
	Events.items.picked_up.connect(_on_picked_up)
	if is_new:
		_introduce()


func _physics_process(_delta: float) -> void:
	if _is_over or player == null or HealthComponent.of(player).is_dead():
		return
	if player.global_position.distance_to(_exit) <= Units.m(_tuning.number("exit_reach_m")):
		_is_over = true
		Events.progress.ending_reached.emit(ENDING)


func _introduce() -> void:
	var seconds: float = _tuning.number("radio.line_seconds")
	await get_tree().create_timer(_tuning.number("radio.first_delay_seconds"), false).timeout
	for line: StringName in [&"first_playable.hint.start", &"first_playable.hint.search"]:
		# The player may have left for the menu while the radio was talking.
		if not is_inside_tree():
			return
		_say(line)
		await get_tree().create_timer(seconds + 0.5, false).timeout


func _on_picked_up(entity: Node, stack: ItemStack) -> void:
	if entity == player and HINTS.has(stack.item_id):
		_say(HINTS[stack.item_id])


func _say(line: StringName) -> void:
	Events.ui.subtitle_requested.emit(SPEAKER, line, _tuning.number("radio.line_seconds"))
