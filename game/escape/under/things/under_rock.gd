class_name UnderRock
extends UnderThing
## An `under_rock` marker: a loose stone in the roof of the last stretch. While the mine comes
## down it falls a moment after the player gets near, so whoever keeps running is past it.

var _until_fall: float = -1.0
var _has_fallen: bool = false
var _tuning: TuningTable = Content.tuning(&"under")


func _ready() -> void:
	lie_flat()
	# The warning has to be seen in the dark too.
	var plain: CanvasItemMaterial = CanvasItemMaterial.new()
	plain.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = plain


func _physics_process(delta: float) -> void:
	if _has_fallen or not system().is_collapsing():
		return
	if _until_fall < 0.0:
		var player: Node2D = system().player_body()
		var near: float = Units.m(_tuning.number("rock.notice_m"))
		if player != null and player.global_position.distance_to(global_position) <= near:
			_until_fall = _tuning.number("rock.seconds")
			Services.audio.play_at(&"sfx.under.crack", global_position, level())
		return
	_until_fall -= delta
	queue_redraw()
	if _until_fall <= 0.0:
		_fall()


func _fall() -> void:
	_has_fallen = true
	queue_redraw()
	show_sprite(&"sprite.world.rock")
	Events.fx.effect_requested.emit(&"fx.debris", global_position, level(), {})
	Services.audio.play_at(&"sfx.under.rock", global_position, level())
	var blow: Dictionary = _tuning.table("rock.blow")
	var reach: float = _tuning.number("rock.radius_m")
	WeaponBlast.hurt(self, global_position, level(), reach, blast_of(blow), 1.0, null)


static func blast_of(blow: Dictionary) -> Dictionary:
	return {"type": "blunt", "amount": blow["amount"], "stagger": blow["stagger"]}


## Its shadow, which closes in as it falls.
func _draw() -> void:
	if _until_fall < 0.0 or _has_fallen:
		return
	var share: float = clampf(_until_fall / _tuning.number("rock.seconds"), 0.0, 1.0)
	var reach: float = Units.m(_tuning.number("rock.radius_m"))
	draw_circle(Vector2.ZERO, reach, Color(0.0, 0.0, 0.0, 0.35 * (1.0 - share) + 0.1))
	draw_arc(Vector2.ZERO, reach * (0.35 + 0.65 * share), 0.0, TAU, 28, Color("#d9c9a4"), 2.0)
