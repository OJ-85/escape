class_name UiStatusTag
extends Control
## Health, stamina and Viral Load, drawn as a quarantine tag in the corner. By default it only
## shows when something changes or is critical.

const MODE: StringName = &"setting.interface.status_tag"
const THEME_TYPE: StringName = &"StatusTag"
const TAG_SIZE: Vector2 = Vector2(404.0, 116.0)
const MARGIN: float = 40.0
const CUT: float = 22.0
const HOLE: Vector2 = Vector2(22.0, 58.0)
const SPLIT: float = 158.0
const BAR_LEFT: float = 178.0
const BAR_WIDTH: float = 204.0
## Marks where Viral Load changes what the infection does to the player.
const STAGES: Array[float] = [0.25, 0.5, 0.75]

var model: UiStatusModel = UiStatusModel.new()

var _player: Node = null


func _ready() -> void:
	add_to_group(UiHudShell.CORNER)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = TAG_SIZE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE)
	position += Vector2(MARGIN, -MARGIN)
	modulate.a = 0.0
	Events.player.spawned.connect(_follow)
	(Events.domain(&"melee") as MeleeEvents).refused.connect(_on_refused)
	_follow(get_tree().get_first_node_in_group(Groups.PLAYER))


func _process(delta: float) -> void:
	if is_instance_valid(_player):
		model.update(_health(), _meter(MeterComponent.STAMINA), _meter(MeterComponent.VIRAL_LOAD))
	model.advance(delta, StringName(Settings.value(MODE) as String))
	modulate.a = model.opacity if is_instance_valid(_player) else 0.0
	if modulate.a > 0.0:
		queue_redraw()


func _follow(player: Node) -> void:
	_player = player
	if player != null:
		model.start(_health(), _meter(MeterComponent.STAMINA), _meter(MeterComponent.VIRAL_LOAD))


func _on_refused(entity: Node) -> void:
	if entity == _player:
		model.refuse()


func _health() -> float:
	var health: HealthComponent = HealthComponent.of(_player)
	return health.health / health.max_health if health != null else 1.0


func _meter(id: StringName) -> float:
	var meter: MeterComponent = MeterComponent.of(_player, id)
	return meter.value / meter.maximum if meter != null else 0.0


# --- Drawing


func _draw() -> void:
	var line: Color = _colour(&"line")
	var outline: PackedVector2Array = [
		Vector2(CUT, 0.0),
		Vector2(TAG_SIZE.x, 0.0),
		TAG_SIZE,
		Vector2(CUT, TAG_SIZE.y),
		Vector2(0.0, TAG_SIZE.y - CUT),
		Vector2(0.0, CUT),
	]
	draw_colored_polygon(
		outline, Color(_colour(&"backdrop"), 1. if Settings.is_on(UiContrast.SETTING) else .91)
	)
	outline.append(outline[0])
	draw_polyline(outline, line, 2.0, true)
	draw_circle(HOLE, 9.0, line, false, 2.0, true)
	var gold := _colour(&"accent")
	for side: float in [-1., 1.]:
		var start := HOLE + Vector2(-13., side * 19.)
		draw_line(start, start + Vector2(18., side * 18.), gold, 3., true)
	if model.is_viral_load_critical():
		draw_circle(HOLE, 5., _colour(&"infection"))
	if model.is_health_critical():
		draw_rect(Rect2(367, 21, 14, 4), gold)
		draw_rect(Rect2(372, 16, 4, 14), gold)
	draw_line(Vector2(SPLIT, 16.0), Vector2(SPLIT, TAG_SIZE.y - 16.0), line, 2.0)
	_draw_viral_load()
	var health_colour: Color = _colour(&"danger" if model.is_health_critical() else &"steel")
	_draw_bar(18.0, 14.0, &"ui.tag.health", model.health, health_colour, model.trail)
	if model.is_health_critical():
		var left: Rect2 = Rect2(BAR_LEFT, 38.0, BAR_WIDTH * model.health, 14.0)
		AccessStripes.draw_on(self, left, _colour(&"backdrop"))
	var tired: bool = model.is_stamina_critical()
	var stamina_colour: Color = Color(_colour(&"accent"), 0.55 if tired else 1.0)
	_draw_bar(66.0, 8.0, &"ui.tag.stamina", model.stamina, stamina_colour, 0.0)
	if tired:
		AccessStripes.draw_on(self, Rect2(BAR_LEFT, 86, BAR_WIDTH, 8), _colour(&"backdrop"))
	if model.refusal > 0.0:
		var frame: Rect2 = Rect2(BAR_LEFT, 86.0, BAR_WIDTH, 8.0).grow(4.0)
		var warning: Color = Color(_colour(&"danger"), model.refusal)
		draw_rect(frame, Color(warning, model.refusal * 0.5))
		draw_rect(frame, warning, false, 3.0)


func _draw_viral_load() -> void:
	var bone: Color = _colour(&"infection")
	_caption(Vector2(42.0, 30.0), &"ui.tag.viral_load")
	var number: String = "%d%%" % roundi(model.viral_load * 100.0)
	var font: Font = get_theme_font(&"number", THEME_TYPE)
	var font_size: int = get_theme_font_size(&"number", THEME_TYPE)
	var at: Vector2 = Vector2(42.0, 80.0)
	draw_string(font, at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, bone)
	var track: Rect2 = Rect2(42.0, 94.0, 98.0, 5.0)
	draw_rect(track, _colour(&"line"))
	draw_rect(Rect2(track.position, track.size * Vector2(model.viral_load, 1.0)), bone)
	for stage: float in STAGES:
		var x: float = track.position.x + track.size.x * stage
		draw_rect(Rect2(x - 1.0, track.position.y, 2.0, track.size.y), _colour(&"backdrop"))


func _draw_bar(
	top: float, height: float, key: StringName, share: float, colour: Color, trail: float
) -> void:
	_caption(Vector2(BAR_LEFT, top + 12.0), key)
	var at: Vector2 = Vector2(BAR_LEFT, top + 20.0)
	draw_rect(Rect2(at, Vector2(BAR_WIDTH, height)), _colour(&"line"))
	if trail > share:
		# Paler than the bar itself, which is just as red when health is critical.
		var lost: Color = _colour(&"line").lerp(_colour(&"danger"), 0.5)
		draw_rect(Rect2(at, Vector2(BAR_WIDTH * trail, height)), lost)
	draw_rect(Rect2(at, Vector2(BAR_WIDTH * share, height)), colour)
	for i: int in range(1, 5):
		var pos := at + Vector2(BAR_WIDTH * i * .2, 0)
		draw_line(pos, pos + Vector2(0, height), _colour(&"backdrop"), 2.)
	var tick := at + Vector2(BAR_WIDTH * share, 0)
	draw_line(tick - Vector2(0, 2), tick + Vector2(0, height + 2), _colour(&"text"), 2.)


func _caption(at: Vector2, key: StringName) -> void:
	var font: Font = get_theme_font(&"caption", THEME_TYPE)
	var font_size: int = get_theme_font_size(&"caption", THEME_TYPE)
	var text: String = Localization.text(key)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _colour(&"muted"))


func _colour(id: StringName) -> Color:
	return get_theme_color(id, &"Palette")
