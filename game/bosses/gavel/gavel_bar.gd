class_name GavelBar
extends VBoxContainer
## At the top of the screen during the fight: Gavel's name and health. The bar is bright while
## Gavel is open. Whoever keeps shooting at it in the air gets a hint.

const WIDTH: float = 420.0
const TOP: float = 40.0
const VAIN_BLOWS: int = 6

var _boss: Gavel = null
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
	_add_label("gavel.name")
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(WIDTH, 12.0)
	_bar.add_theme_stylebox_override(&"fill", _fill)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = get_theme_color(&"line", &"Palette")
	_bar.add_theme_stylebox_override(&"background", back)
	add_child(_bar)
	_hint = _add_label("gavel.hint.mines")
	Events.combat.entity_damaged.connect(_on_damaged)
	_process(0.0)


func _process(_delta: float) -> void:
	_boss = _find()
	visible = _boss != null
	if not visible:
		_vain_blows = 0
		return
	_bar.value = _boss.health.health / _boss.health.max_health
	_fill.bg_color = get_theme_color(&"accent" if _boss.is_open() else &"danger", &"Palette")
	_hint.visible = not _boss.is_open() and _vain_blows >= VAIN_BLOWS


func _add_label(key: String) -> Label:
	var label: Label = UiKit.label(key, UiKit.CAPTION)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label


## Only while it hunts the player: from afar it is one more light in the sky.
func _find() -> Gavel:
	for node: Node in get_tree().get_nodes_in_group(Gavel.GROUP):
		var gavel: Gavel = node as Gavel
		if gavel.health.is_dead():
			continue
		var is_fighting: bool = (
			gavel.alert == HumanMachine.Alert.CERTAIN or gavel.act != Gavel.Act.FLY
		)
		if is_fighting and gavel.system.is_against_player(gavel):
			return gavel
	return null


func _on_damaged(entity: Node, _info: DamageInfo) -> void:
	if _boss == null or entity != _boss:
		return
	_vain_blows = 0 if _boss.is_open() else _vain_blows + 1
