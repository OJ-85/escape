class_name WeaponHud
extends Control
## Rounds and condition of the weapon in the hand, bottom right. A melee weapon shows only once
## it is worn enough to matter.

const BOX: Vector2 = Vector2(230.0, 96.0)
const BAR_HEIGHT: float = 6.0

var _hands: WeaponHands = null
var _rounds: Label = UiKit.plain_label("", UiKit.HEADING)
var _note: Label = UiKit.label("", UiKit.CAPTION)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(UiHudShell.CORNER)
	custom_minimum_size = BOX
	var lines: VBoxContainer = UiKit.column(0)
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lines.offset_bottom = -BAR_HEIGHT * 2.0
	lines.alignment = BoxContainer.ALIGNMENT_END
	for label: Label in [_note, _rounds]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.add_theme_constant_override(&"outline_size", 6)
		label.add_theme_color_override(&"font_outline_color", _colour(&"backdrop"))
		lines.add_child(label)
	add_child(lines)
	visible = false
	Events.player.spawned.connect(_follow)
	_follow(get_tree().get_first_node_in_group(Groups.PLAYER) as Node2D)


func _process(_delta: float) -> void:
	var screen: Control = get_parent_control()
	var corner: Vector2 = UiSafeArea.inside(screen).end
	corner.x -= screen.size.x * UiSafeArea.corner.x
	position = corner - BOX


func _draw() -> void:
	if _hands == null or _hands.weapon == null:
		return
	var condition: float = _hands.weapon.condition()
	var bar: Rect2 = Rect2(0.0, BOX.y - BAR_HEIGHT, BOX.x, BAR_HEIGHT)
	draw_rect(bar.grow(2.), _colour(&"backdrop"))
	draw_rect(bar, _colour(&"line"))
	bar.position.x += bar.size.x * (1.0 - condition)
	bar.size.x *= condition
	draw_rect(bar, _colour(&"accent" if _is_worn() else &"steel"))

	if _is_worn():
		AccessStripes.draw_on(self, bar, _colour(&"backdrop"))
	if _hands.weapon.def.is_gun():
		# A cut per round for short magazines, ten divisions on longer ones.
		var capacity := maxi(1, _hands.weapon.magazine())
		var room := BOX.x - _rounds.get_combined_minimum_size().x - 12.
		if room < 18.:
			return
		var cuts := mini(capacity, mini(10, floori(room / 7.)))
		var ink := _colour(&"text")
		var gap := minf(72., room) / cuts
		for i: int in cuts:
			var strip := Rect2(1 + i * gap, BOX.y - 25, gap - 3., 12)
			draw_rect(strip.grow(1.), _colour(&"backdrop"))
			var filled := i < lit_cuts(_hands.weapon.loaded(), capacity, cuts)
			draw_rect(strip, ink, filled, -1. if filled else 1.2)


## Keep the last round visible even when a long magazine is grouped.
static func lit_cuts(rounds: int, capacity: int, cuts: int) -> int:
	return clampi(ceili(float(rounds) * cuts / maxi(1, capacity)), 0, cuts)


func _follow(player: Node2D) -> void:
	var hands: WeaponHands = WeaponHands.of(player) if player != null else null
	if hands == _hands:
		return
	_hands = hands
	if _hands != null:
		_hands.changed.connect(_refresh)
		# Picking up ammunition changes the reserve.
		InventoryComponent.of(player).changed.connect(_refresh)
		_refresh()


func _refresh() -> void:
	var weapon: WeaponStack = _hands.weapon
	visible = weapon != null and (weapon.def.is_gun() or _is_worn())
	if not visible:
		return
	_rounds.visible = weapon.def.is_gun()
	_rounds.text = "%d / %d" % [weapon.loaded(), _hands.reserve()]
	_note.add_theme_color_override(&"font_color", _colour(&"text"))
	_note.text = ""
	if weapon.is_broken():
		_note.text = "weapons.hud.broken"
	elif _hands.is_jammed:
		_note.text = "weapons.hud.jammed"
	elif _hands.is_reloading():
		_note.text = "weapons.hud.reloading"
	elif _is_worn():
		_note.text = "weapons.hud.worn"
	queue_redraw()


func _is_worn() -> bool:
	return _hands.weapon.condition() < WeaponStack.tuning().number("wear.warn_below")


func _colour(id: StringName) -> Color:
	return get_theme_color(id, &"Palette")
