class_name UiInteractPrompt
extends PanelContainer
## Says what the interact button does, beside the thing it would be used on and away from the
## player, so that it covers neither. A bar fills while the button has to be held. In a fight
## only the button is left.

const SETTING: StringName = &"setting.interface.prompts"
## Between the middle of the thing and the prompt, in pixels of the game's own size.
const LIFT: float = 52.0
## How much more another side has to fit before the prompt jumps to it.
const STAY: float = 0.25
const SIDES: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
const EDGE: float = 16.0
const BAR_HEIGHT: float = 4.0

var target: Interactable = null

var _prompt: UiPrompt = null
var _side: Vector2 = Vector2.UP


func _ready() -> void:
	theme_type_variation = &"HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_prompt = UiPrompt.create(&"interact", &"")
	add_child(_prompt)
	Events.ui.interact_target_changed.connect(_on_target_changed)


func _process(_delta: float) -> void:
	visible = is_instance_valid(target) and target.is_inside_tree() and Settings.is_on(SETTING)
	if not visible:
		return
	_prompt.label.text = target.prompt_key
	_prompt.label.visible = not _is_in_fight()
	reset_size()
	var host: Control = get_parent_control()
	var to_host: Transform2D = host.get_global_transform().affine_inverse()
	var on_screen: Vector2 = target.get_global_transform_with_canvas().origin
	_choose_side(on_screen)
	# The world is not scaled with the interface, so the distance is not either.
	var gap: float = LIFT / host.get_global_transform().get_scale().x
	var centre: Vector2 = to_host * on_screen + _side * (Vector2(gap, gap) + size / 2.0)
	var limit: Vector2 = host.size - size - Vector2(EDGE, EDGE)
	position = (centre - size / 2.0).clamp(Vector2(EDGE, EDGE), limit).round()
	queue_redraw()


func _choose_side(on_screen: Vector2) -> void:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	if player == null:
		_side = Vector2.UP
		return
	var away: Vector2 = on_screen - player.get_global_transform_with_canvas().origin
	away = away.normalized()
	for side: Vector2 in SIDES:
		if away.dot(side) > away.dot(_side) + STAY:
			_side = side


func _is_in_fight() -> bool:
	var player: Node2D = get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D
	var stealth: StealthSystem = StealthSystem.current(get_tree())
	if player == null or stealth == null:
		return false
	var near: float = Content.tuning(&"ui").number("prompt.fight_m")
	return stealth.is_hunted(player.global_position, LevelBody.level_of(player), near)


func _draw() -> void:
	# The pointer keeps pointing at the target when the prompt switches sides.
	var root := size * .5 - _side * (size * .5)
	var wing := _side.orthogonal() * 7.
	draw_colored_polygon(
		[root - wing, root + wing, root - _side * 8.], get_theme_color(&"accent", &"Palette")
	)
	var progress: float = _hold_progress()
	if progress > 0.0:
		var bar: Rect2 = Rect2(0.0, size.y - BAR_HEIGHT, size.x * progress, BAR_HEIGHT)
		draw_rect(bar, get_theme_color(&"accent", &"Palette"))


func _hold_progress() -> float:
	var player: Node = get_tree().get_first_node_in_group(Groups.PLAYER)
	var interactor: Interactor = Interactor.of(player) if player != null else null
	return interactor.hold_progress if interactor != null else 0.0


func _on_target_changed(new_target: Interactable) -> void:
	target = new_target
