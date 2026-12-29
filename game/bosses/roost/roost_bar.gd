class_name RoostBar
extends VBoxContainer
## At the top of the screen while the alpha of the Roost is awake: its name and health. The bar
## is bright while it lies open. Whoever keeps hitting its hide gets a hint.

const WIDTH: float = 420.0
const TOP: float = 40.0
const VAIN_BLOWS: int = 4

var _boss: Infected = null
var _bar: ProgressBar = ProgressBar.new()
var _hint: Label = null
var _fill: StyleBoxFlat = StyleBoxFlat.new()
var _vain_blows: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -WIDTH / 2.0
	offset_right = WIDTH / 2.0
	offset_top = TOP
	var title: Label = UiKit.label("brennock.roost.alpha", UiKit.CAPTION)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(WIDTH, 12.0)
	_bar.add_theme_stylebox_override(&"fill", _fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	_bar.add_theme_stylebox_override(&"background", back)
	add_child(_bar)
	_hint = UiKit.label("brennock.roost.hint", UiKit.CAPTION)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	Events.combat.entity_damaged.connect(_on_damaged)
	_process(0.0)


func _process(_delta: float) -> void:
	var fight: RoostFight = RoostFight.current(get_tree())
	_boss = fight.find_alpha() if fight != null else null
	visible = _boss != null and _boss.state != Infected.State.DORMANT
	if not visible:
		_vain_blows = 0
		return
	var health: HealthComponent = HealthComponent.of(_boss)
	_bar.value = health.health / health.max_health
	var is_open: bool = (_boss.behaviour as RoostAlphaBehaviour).is_open()
	_fill.bg_color = get_theme_color(&"accent" if is_open else &"danger", &"Palette")
	_hint.visible = not is_open and _vain_blows >= VAIN_BLOWS


func _on_damaged(entity: Node, _info: DamageInfo) -> void:
	if _boss == null or entity != _boss:
		return
	_vain_blows = 0 if (_boss.behaviour as RoostAlphaBehaviour).is_open() else _vain_blows + 1
