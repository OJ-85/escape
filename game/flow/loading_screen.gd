class_name LoadingScreen
extends CanvasLayer
## Covers the screen while a world opens, with a progress bar and a piece of advice.

const LAYER: int = 100
const BAR_HEIGHT: float = 6.0
const MARGIN: int = 96
const BACKGROUND: Color = Color(0.03, 0.033, 0.036)
const BAR: Color = Color(0.79, 0.64, 0.35)
const TITLE_SIZE: int = 40

var _journey := UiBackdropJourney.new()
var _region: StringName
var _picture := TextureRect.new()
var _place := Label.new()
var _checked := false
var _page: Control = Control.new()
var _bar: ColorRect = ColorRect.new()


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Nothing below may be clicked.
	_page.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_page)
	var background: ColorRect = ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.add_child(background)
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.add_child(_picture)
	_place.anchor_right = 1.
	_place.anchor_top = .62
	_place.anchor_bottom = .72
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place.add_theme_font_size_override(&"font_size", 32)
	_place.add_theme_color_override(&"font_color", BAR)
	_page.add_child(_place)
	_show_region(UiBackdropJourney.FIRST)
	(Events.domain(&"regions") as RegionEvents).region_entered.connect(_entered)

	var texts: VBoxContainer = VBoxContainer.new()
	texts.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, MARGIN
	)
	texts.alignment = BoxContainer.ALIGNMENT_END
	_page.add_child(texts)
	var title: Label = Label.new()
	title.text = &"flow.loading.title"
	title.add_theme_font_size_override(&"font_size", TITLE_SIZE)
	texts.add_child(title)
	var advice: Label = Label.new()
	var count: int = Content.tuning(&"flow").integer("loading.advice_count")
	advice.text = "flow.advice.%d" % randi_range(1, count)
	texts.add_child(advice)

	_bar.color = BAR
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.offset_top = -BAR_HEIGHT
	_page.add_child(_bar)
	(Services.other(&"flow") as FlowService).loading_progressed.connect(set_progress)


func _entered(id: StringName) -> void:
	_journey.arrive(id)
	_show_region(_journey.known(id, false))


func _show_region(id: StringName) -> void:
	if _region == id:
		return
	_region = id
	_picture.texture = Assets.texture(UiBackdropJourney.picture(id))
	_place.text = RegionDef.find(id).name_key


func set_progress(ratio: float) -> void:
	# The previous scene goes away before the save is read. Do not select
	# its picture when loading an unrelated slot.
	if not _checked:
		var region := RegionService.current()
		if region != null and region.region_id != &"":
			_checked = true
			_show_region(_journey.known(region.region_id, region.arriving_by != &""))
	_bar.anchor_right = maxf(_bar.anchor_right, ratio)


## Fades out over the game, which is already running, and then removes itself.
func close() -> void:
	set_progress(1.0)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade: Tween = create_tween()
	fade.tween_property(
		_page, ^"modulate:a", 0.0, Content.tuning(&"flow").number("loading.fade_seconds")
	)
	fade.tween_callback(queue_free)
