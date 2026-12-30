class_name ForemanRig
extends ArtRig
## The body of the Foreman: the wrench in his right hand, and a front plate that hangs open for as
## long as it is cracked.

const WRENCH: StringName = &"sprite.infected.foreman_maul"
const WHOLE: StringName = &"sprite.infected.foreman_torso"
const OPEN: StringName = &"sprite.infected.foreman_torso_open"

var _is_open: bool = false


func _ready() -> void:
	super()
	hold(&"hand_r", WRENCH)


func _process(delta: float) -> void:
	super(delta)
	# Asked every frame, because loading a save gives the body a new behaviour.
	var boss: Infected = get_parent() as Infected
	var mind: ForemanBehaviour = boss.behaviour as ForemanBehaviour if boss != null else null
	show_plate(mind != null and (mind.is_cracked() or mind.is_bare()))


func show_plate(is_open: bool) -> void:
	if is_open == _is_open:
		return
	_is_open = is_open
	ArtRigArm.dress(socket(&"torso") as Sprite2D, OPEN if is_open else WHOLE)


func shows_open_plate() -> bool:
	return _is_open
