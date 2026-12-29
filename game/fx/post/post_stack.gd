class_name PostStack
extends CanvasLayer
## The screen effects: colour grade by time of day, vignette, film grain and a pulse when the
## player is hurt. It covers the world and leaves the display above it alone.

const GROUP: StringName = &"art_post_stack"
const BRIGHTNESS: StringName = &"setting.video.brightness"
const HURT: StringName = &"hurt"
const SHADER: Shader = preload("res://game/fx/post/post.gdshader")

## Shows this grade whatever the time is. Empty follows the clock.
var forced_grade: StringName = &""
## Whose tone lies over it, such as &"region.stacks". Follows the region that is played.
var region: StringName = &""

var _tuning: TuningTable = Content.tuning(&"art")
var _material: ShaderMaterial = ShaderMaterial.new()
var _tints: Dictionary[StringName, float] = {}
var _hurt: float = 0.0
var _seconds: float = 0.0


static func current(tree: SceneTree) -> PostStack:
	return tree.get_first_node_in_group(GROUP) as PostStack


func _init() -> void:
	# The world is on 0 and the display on 1, so this sits between them.
	layer = 0
	add_to_group(GROUP)


func _ready() -> void:
	_material.shader = SHADER
	var cover: ColorRect = ColorRect.new()
	cover.material = _material
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	Events.combat.entity_damaged.connect(_on_entity_damaged)
	refresh()


func _process(delta: float) -> void:
	_seconds += delta
	var play: RegionPlay = RegionPlay.current(get_tree())
	if play != null and play.plan != null:
		region = play.plan.def.id
	_hurt = move_toward(_hurt, 0.0, delta / _tuning.number("post.hurt_seconds"))
	refresh()


## Mixes in another grade from 0 to 1, such as &"den" when entering one. Each keeps its share
## until it is set to 0.
func set_tint(look: StringName, share: float) -> void:
	if not PostGrade.exists(look):
		push_error("Unknown colour grade: %s" % look)
	elif share <= 0.0:
		_tints.erase(look)
	else:
		_tints[look] = minf(share, 1.0)


## The grade as it is shown now.
func grade() -> PostGrade:
	var result: PostGrade = (
		PostGrade.tuned(forced_grade) if forced_grade != &"" else PostGrade.by_clock()
	)
	result = result.toned(region)
	for tint: StringName in _tints:
		result = result.blend(PostGrade.tuned(tint), _tints[tint])
	return result


func hurt_amount() -> float:
	return _hurt


func refresh() -> void:
	var shown: PostGrade = grade()
	for field: StringName in PostGrade.FIELDS:
		_material.set_shader_parameter(field, shown.get(field))
	_material.set_shader_parameter(
		&"vignette", shown.vignette * Settings.number(&"setting.video.vignette")
	)
	_material.set_shader_parameter(
		&"grain", shown.grain * Settings.number(&"setting.video.film_grain")
	)
	_material.set_shader_parameter(
		&"grain_seed", float(floori(_seconds * _tuning.number("post.grain_fps")) % 997)
	)
	_material.set_shader_parameter(&"brightness", Settings.number(BRIGHTNESS))
	_material.set_shader_parameter(HURT, _hurt)


func _on_entity_damaged(entity: Node, info: DamageInfo) -> void:
	if entity.is_in_group(Groups.PLAYER):
		_hurt = clampf(_hurt + info.amount * _tuning.number("post.hurt_per_damage"), 0.0, 1.0)
