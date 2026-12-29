class_name DeepChoirBar
extends VBoxContainer
## At the top of the screen while the Deep Choir is awake: its name and health. The bar is bright
## while the song is broken. Whoever keeps striking at it while it sings gets a hint.

const WIDTH: float = 420.0
const TOP: float = 40.0
const VAIN_BLOWS: int = 3

var _boss: Infected = null
var _bar: ProgressBar = null
var _hint: Label = null
var _fill: StyleBoxFlat = StyleBoxFlat.new()
var _vain_blows: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -WIDTH / 2.0
	offset_right = WIDTH / 2.0
	offset_top = TOP
	add_child(_centred("deep_choir.name"))
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(WIDTH, 12.0)
	_bar.add_theme_stylebox_override(&"fill", _fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	_bar.add_theme_stylebox_override(&"background", back)
	add_child(_bar)
	_hint = _centred("deep_choir.hint.song")
	add_child(_hint)
	Events.combat.entity_damaged.connect(_on_damaged)
	_process(0.0)


func _process(_delta: float) -> void:
	_boss = _find()
	visible = _boss != null
	if not visible:
		_vain_blows = 0
		return
	var health: HealthComponent = HealthComponent.of(_boss)
	_bar.value = health.health / health.max_health
	var is_soft: bool = not (_boss.behaviour as DeepChoirBehaviour).is_singing()
	_fill.bg_color = get_theme_color(&"accent" if is_soft else &"danger", &"Palette")
	_hint.visible = not is_soft and _vain_blows >= VAIN_BLOWS


func _centred(key: String) -> Label:
	var label: Label = UiKit.label(key, UiKit.CAPTION)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _find() -> Infected:
	var den: DenSystem = DenSystem.current(get_tree())
	if den == null or not den.is_open() or den.def.boss == &"":
		return null
	for node: Node in get_tree().get_nodes_in_group(Groups.INFECTED):
		var infected: Infected = node as Infected
		if infected == null or infected.behaviour is not DeepChoirBehaviour:
			continue
		if infected.state != Infected.State.DORMANT and infected.state != Infected.State.DEAD:
			return infected
	return null


func _on_damaged(entity: Node, _info: DamageInfo) -> void:
	if _boss == null or entity != _boss:
		return
	if (_boss.behaviour as DeepChoirBehaviour).is_singing():
		_vain_blows += 1
	else:
		_vain_blows = 0
