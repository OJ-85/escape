class_name UiInteractPrompt
extends PanelContainer
## Says what the interact button does, above the thing it would be used on. A bar fills while
## the button has to be held.

const SETTING: StringName = &"setting.interface.prompts"
const LIFT: float = 44.0
const EDGE: float = 16.0
const BAR_HEIGHT: float = 4.0

var target: Interactable = null

var _prompt: UiPrompt = null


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
	reset_size()
	var host: Control = get_parent_control()
	var on_screen: Vector2 = target.get_global_transform_with_canvas().origin
	var at: Vector2 = host.get_global_transform().affine_inverse() * on_screen
	at -= Vector2(size.x / 2.0, size.y + LIFT)
	var limit: Vector2 = host.size - size - Vector2(EDGE, EDGE)
	position = at.clamp(Vector2(EDGE, EDGE), limit).round()
	queue_redraw()


func _draw() -> void:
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
