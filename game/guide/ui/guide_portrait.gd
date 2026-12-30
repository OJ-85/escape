class_name GuidePortrait
extends SubViewportContainer
## An enemy as it looks in the game, standing alone in a light of its own.

const SIDE: int = 260
const HUMAN_SCENE: String = "res://game/humans/human.tscn"
const BACK: Color = Color(0.12, 0.125, 0.13)
## The nodes of a machine that draw it.
const DRAWN: Array[String] = ["Hull", "Look"]
const HORDE: StringName = &"horde"
## Where the others of a horde stand, by the width of one, and how much smaller all are drawn.
const OTHERS: Array[Vector2] = [
	Vector2(-2.4, -1.5), Vector2(-2.0, 1.9), Vector2(1.4, -2.3), Vector2(1.7, 2.1)
]
const CROWDED: float = 0.5

var _enemy: EnemyDef = null


static func create(enemy: EnemyDef) -> GuidePortrait:
	var portrait: GuidePortrait = GuidePortrait.new()
	portrait._enemy = enemy
	return portrait


## What the enemy looks like, on its own.
static func figure_of(enemy: EnemyDef) -> Node2D:
	if enemy.visual != "":
		return (load(enemy.visual) as PackedScene).instantiate() as Node2D
	if enemy.scene == HUMAN_SCENE:
		var rig: HumanRig = HumanRig.new()
		rig.rig_id = &"rig.human"
		rig.ready.connect(rig.dress.bind(HumanTraits.of(enemy)))
		return rig
	var whole: Node = (load(enemy.scene) as PackedScene).instantiate()
	var figure: Node2D = Node2D.new()
	for part: String in DRAWN:
		var look: Node = whole.get_node_or_null(part)
		if look != null:
			look.owner = null
			whole.remove_child(look)
			figure.add_child(look)
	whole.free()
	return figure


func _ready() -> void:
	custom_minimum_size = Vector2(SIDE, SIDE)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	var room: SubViewport = SubViewport.new()
	room.transparent_bg = false
	room.world_2d = World2D.new()
	add_child(room)
	var back: ColorRect = ColorRect.new()
	back.color = BACK
	back.size = Vector2.ONE * SIDE * 4.0
	back.position = -back.size / 2.0
	room.add_child(back)
	var camera: Camera2D = Camera2D.new()
	var radius: float = Content.tuning(&"guide").number("portrait.radius_px")
	camera.zoom = Vector2.ONE * radius / Units.m(_enemy.radius_m)
	room.add_child(camera)
	_add_figure(room, Vector2.ZERO)
	if _enemy.has_tag(HORDE):
		camera.zoom *= CROWDED
		for place: Vector2 in OTHERS:
			_add_figure(room, place * Units.m(_enemy.radius_m))


func _add_figure(room: SubViewport, at: Vector2) -> void:
	var figure: Node2D = figure_of(_enemy)
	figure.position = at
	room.add_child(figure)
