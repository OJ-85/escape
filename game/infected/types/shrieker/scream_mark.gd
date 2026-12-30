class_name ScreamMark
extends Node2D
## Makes a scream visible: rings close in on the shrieker while it draws breath, and race
## outwards while it screams. So nobody needs ears to know what is coming.

const BREATH: Color = Color(0.95, 0.85, 0.55, 0.9)
const SCREAM: Color = Color(0.95, 0.4, 0.25, 0.7)
const BREATH_M: float = 1.6
const SCREAM_M: float = 7.0
const RINGS: int = 4
const WAVES_PER_S: float = 1.4
## Over the bodies, because they would cover the breath.
const ABOVE_Z: int = 5

var _body: Infected = null
var _breath: float = 0.0
var _screaming: bool = false
var _clock: float = 0.0


## Puts one on a shrieker. Loading a save sets it up a second time, so an old one goes.
static func put_on(body: Infected) -> void:
	for old: Node in body.find_children("*", "ScreamMark", false, false):
		old.queue_free()
	var mark: ScreamMark = ScreamMark.new()
	mark._body = body
	var glow: CanvasItemMaterial = CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mark.material = glow
	mark.z_index = ABOVE_Z
	body.add_child(mark)


func is_shown() -> bool:
	return _screaming or _breath > 0.0


func _physics_process(delta: float) -> void:
	var was_shown: bool = is_shown()
	var mind: InfectedTypeBehaviour = _body.behaviour as InfectedTypeBehaviour
	_breath = mind.special_share() if mind != null else 0.0
	_screaming = mind != null and mind.is_special_running()
	_clock = _clock + delta if is_shown() else 0.0
	if was_shown or is_shown():
		queue_redraw()


func _draw() -> void:
	if not is_shown():
		return
	for ring: int in RINGS:
		var share: float = fposmod(_clock * WAVES_PER_S + float(ring) / RINGS, 1.0)
		var colour: Color = SCREAM if _screaming else BREATH
		if not _screaming:
			share = 1.0 - share
		var reach: float = Units.m(SCREAM_M if _screaming else BREATH_M) * share
		# Faint where a ring is born and where it goes.
		colour.a *= sin(share * PI) * (1.0 if _screaming else 0.4 + 0.6 * _breath)
		draw_arc(Vector2.ZERO, reach, 0.0, TAU, 72, colour, 2.0, true)
