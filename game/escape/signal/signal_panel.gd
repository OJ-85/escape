class_name SignalPanel
extends PanelContainer
## At the top of the screen during the siege of the mast: whether it is on the air and if not
## why, how much has been sent, and how the transmitter is doing.

const WIDTH: float = 420.0
const TOP: float = 40.0

var _state: Label = null
var _reel: Label = null
var _sent: Array[ProgressBar] = []
var _transmitter: ProgressBar = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"HudPanel"
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -WIDTH / 2.0
	offset_right = WIDTH / 2.0
	offset_top = TOP
	visible = false
	var rows: VBoxContainer = UiKit.column(6)
	add_child(rows)
	_state = _centred(rows, UiKit.STRONG)
	_reel = _centred(rows, UiKit.CAPTION)
	var reels: HBoxContainer = UiKit.row(6)
	rows.add_child(reels)
	for _index: int in SignalBroadcast.REELS.size():
		var bar: ProgressBar = _bar(reels, 12.0, &"accent")
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sent.append(bar)
	var machine: HBoxContainer = UiKit.row(10)
	rows.add_child(machine)
	machine.add_child(UiKit.label("signal.panel.transmitter", UiKit.CAPTION))
	_transmitter = _bar(machine, 8.0, &"danger")
	_transmitter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_transmitter.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _process(_delta: float) -> void:
	var system: SignalSystem = SignalSystem.current(get_tree())
	visible = system != null and system.is_siege()
	if not visible:
		return
	var trouble: SignalSystem.Trouble = system.trouble()
	var word: String = (SignalSystem.Trouble.keys()[trouble] as String).to_lower()
	_state.text = "signal.panel.state_" + word
	var is_live: bool = trouble == SignalSystem.Trouble.NONE
	var colour: StringName = &"accent" if is_live else &"danger"
	_state.add_theme_color_override(&"font_color", get_theme_color(colour, &"Palette"))
	var out: SignalBroadcast = system.broadcast
	_reel.text = "signal.panel.carrier"
	if not out.is_sent():
		_reel.text = "signal.reel.%s" % SignalBroadcast.REELS[out.reel]
	for index: int in _sent.size():
		_sent[index].value = 1.0 if index < out.reel else 0.0
		if index == out.reel:
			_sent[index].value = out.reel_share()
	var machine: SignalTransmitter = SignalTransmitter.current(get_tree())
	if machine != null:
		_transmitter.value = machine.health.health / machine.health.max_health


func _centred(rows: Container, variation: StringName) -> Label:
	var label: Label = UiKit.label("", variation)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rows.add_child(label)
	return label


func _bar(parent: Container, height: float, colour: StringName) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	for part: StringName in [&"fill", &"background"]:
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = get_theme_color(colour if part == &"fill" else &"line", &"Palette")
		bar.add_theme_stylebox_override(part, box)
	parent.add_child(bar)
	return bar
