class_name ForemanBar
extends VBoxContainer
## At the top of the screen while the Foreman is awake: his name and health. The bar is
## bright while his plate is cracked. Whoever keeps hitting the plate gets a hint.

const WIDTH: float = 420.0
const PLATE_BLOWS: int = 3
## How long it says that the last third is played by other rules.
const NEWS_SECONDS: float = 7.0

var _boss: Infected = null
var _bar: ProgressBar = null
var _hint: Label = null
var _fill: StyleBoxFlat = StyleBoxFlat.new()
var _plate_blows: int = 0
## How long the last third has lasted.
var _last_seconds: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	var title: Label = UiKit.label("foreman.name", UiKit.CAPTION)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(WIDTH, 12.0)
	_bar.add_theme_stylebox_override(&"fill", _fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	_bar.add_theme_stylebox_override(&"background", back)
	add_child(_bar)
	_hint = UiKit.label("foreman.hint.plate", UiKit.CAPTION)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	Events.combat.entity_damaged.connect(_on_damaged)
	_process(0.0)


func _process(delta: float) -> void:
	_boss = _find()
	visible = _boss != null
	if not visible:
		_plate_blows = 0
		_last_seconds = 0.0
		_hint.text = "foreman.hint.plate"
		return
	var health: HealthComponent = HealthComponent.of(_boss)
	_bar.value = health.health / health.max_health
	var mind: ForemanBehaviour = _boss.behaviour as ForemanBehaviour
	var is_soft: bool = mind.is_cracked()
	_fill.bg_color = get_theme_color(&"accent" if is_soft else &"danger", &"Palette")
	AccessStripes.mark(_bar, not is_soft)
	if mind.is_bare():
		_last_seconds += delta
		_hint.text = "foreman.hint.bare"
	var is_news: bool = _last_seconds > 0.0 and _last_seconds < NEWS_SECONDS
	_hint.visible = is_news or (not is_soft and _plate_blows >= PLATE_BLOWS)


func _find() -> Infected:
	var den: DenSystem = DenSystem.current(get_tree())
	if den == null or not den.is_open() or den.def.boss == &"":
		return null
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.behaviour is not ForemanBehaviour:
			continue
		if infected.state != Infected.State.DORMANT and infected.state != Infected.State.DEAD:
			return infected
	return null


func _on_damaged(entity: Node, _info: DamageInfo) -> void:
	if _boss == null or entity != _boss:
		return
	if (_boss.behaviour as ForemanBehaviour).is_cracked():
		_plate_blows = 0
	else:
		_plate_blows += 1
