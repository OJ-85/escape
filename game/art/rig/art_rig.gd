class_name ArtRig
extends Node2D
## A character made of cut-out parts. Put it under an entity that turns to face its aim: it
## reads how the entity moves by itself. See docs/style/rigs.md.

const EXTRA_SOCKETS: Array[StringName] = [
	&"mouth", &"back", &"foot_l", &"foot_r", &"elbow_l", &"elbow_r", &"knee_l", &"knee_r"
]
const TORSO: StringName = &"torso"
## A blow that is given up takes this long to go down again.
const LOWER_SECONDS: float = 0.12
## Going over to a gait that replaces all others.
const DROP_SECONDS: float = 0.25
const LIT: Shader = preload("res://game/fx/lighting/creature.gdshader")

## The tuning values, looked up once per frame for all rigs together.
static var _numbers: Dictionary[StringName, float] = {}
static var _numbers_frame: int = -1
## One for all rigs, so that they are still drawn together.
static var _lit: ShaderMaterial = null

@export var rig_id: StringName = &""
## What `show_state(index)` plays, for callers that only know a state number.
@export var state_animations: Array[StringName] = []

var def: ArtRigDef = null
## Speed that is shown, in world units per second. Read from the parent's movement.
var velocity: Vector2 = Vector2.ZERO

var _film: ArtRigFrames = null
var _outfit: String = ""
var _undrawn: float = 0.0
var _moving: bool = false
var _body: Node2D = null
var _parts: Dictionary[StringName, Node2D] = {}
var _rest: Dictionary[StringName, Vector2] = {}
var _legs: Array[StringName] = []
var _arms: Dictionary[StringName, ArtRigArm] = {}
var _held: Dictionary[StringName, Sprite2D] = {}
var _shadow: Sprite2D = null
var _notifier: VisibleOnScreenNotifier2D = null

var _pose: PackedVector3Array = []
var _clock: float = 0.0
var _phase: float = 0.0
var _shown_speed: float = 0.0
## A gait that takes the place of all others, and how far it has done so.
var _only_gait: StringName = &""
var _only_share: float = 0.0
var _heading: float = 0.0
var _stance: StringName = &""
## Stances that are fading in or out, with their weights.
var _stances: Dictionary[StringName, float] = {}
var _action: StringName = &""
## How much of the action is over, from 0 to 1.
var _action_share: float = 0.0
## Share that it reaches first, its strike as a rule.
var _goal: float = 0.0
## Seconds until then, and the seconds it takes from there to its end. When those are 0 it stays
## there until `finish_swing`.
var _until_strike: float = 0.0
var _after_strike: float = 1.0
## The share of the clip that takes those seconds.
var _after_share: float = 1.0
var _flinch: Vector2 = Vector2.ZERO
var _flinch_speed: Vector2 = Vector2.ZERO
var _last_position: Vector2 = Vector2.INF
## Who it is, for rigs with a wardrobe: how fast it sways, and how it holds itself at rest.
var _tempo: float = 1.0
var _slouch: PackedVector3Array = []


func _ready() -> void:
	if def == null:
		def = Content.registry(&"rigs").get_def(rig_id) as ArtRigDef
	if def == null:
		set_process(false)
		return
	_build()
	if not def.frames.is_empty() and not def.baked.is_empty():
		_film = ArtRigFrames.new(_body, def)
	_light_up()
	if def.wardrobe != null:
		become(_who())
	LevelBody.follow(self, _apply_level)
	advance(0.0)


func _process(delta: float) -> void:
	_read_motion(delta)
	if _notifier.is_on_screen() and is_visible_in_tree():
		advance(delta)
	else:
		# Or a blow that comes into view would lag behind the one that hurts.
		_run_action(delta)
		if _film != null:
			_undrawn = minf(_undrawn + delta, ArtRigFrames.FADE)


func is_acting() -> bool:
	return _action != &""


## Plays an action once, or a hold until `release`. `seconds` stretches it to fit.
func play(animation: StringName, seconds: float = 0.0) -> void:
	var clip: ArtRigAnimation = _clip(animation)
	if clip == null or clip.loops():
		return
	_action = animation
	_action_share = 0.0
	_until_strike = 0.0
	_after_strike = seconds if seconds > 0.0 else clip.seconds
	_after_share = 1.0


## Plays a blow so that it lands on the picture when it lands in the game: `windup` seconds from
## now. `after` is what the rest takes. With 0 it stays there until `finish_swing`.
func swing(animation: StringName, windup: float, after: float) -> void:
	var clip: ArtRigAnimation = _clip(animation)
	if clip == null or clip.loops():
		return
	# One that is already drawn back goes on from there.
	if _action != animation or _goal != clip.drawn:
		_action_share = 0.0
	_action = animation
	_goal = clip.strike
	_until_strike = windup
	_after_strike = after
	_after_share = 1.0 - clip.strike


## Pulls back for a blow in so many seconds and stays like that. `swing` strikes from there, and
## `lower_swing` gives it up.
func draw_back(animation: StringName, seconds: float) -> void:
	swing(animation, seconds, 0.0)
	_goal = def.clips[animation].drawn if has_animation(animation) else 0.0


func lower_swing() -> void:
	_goal = 0.0
	_until_strike = LOWER_SECONDS
	_after_strike = LOWER_SECONDS
	_after_share = 1000.0


## Something holds up the blow under way.
func delay_swing(seconds: float) -> void:
	if _until_strike > 0.0:
		_until_strike += seconds


func finish_swing(seconds: float) -> void:
	_after_strike = seconds


## Moves in this gait alone from now on, whatever the speed, such as crawling. Empty for none.
func set_only_gait(animation: StringName) -> void:
	if animation != _only_gait and (animation == &"" or has_animation(animation)):
		_only_gait = animation
		_only_share = 0.0


func has_animation(animation: StringName) -> bool:
	return def != null and def.clips.has(animation)


## Ends an action or a hold at once.
func release() -> void:
	_action = &""


## Puts on the clothes `sprite.people.<look>_<part>`, on a rig that has the player's parts.
## A part that the look does not have, such as a pack, is not shown.
func wear(look: StringName) -> void:
	_outfit = String(look)
	_cloth(_lit)
	if _film != null:
		_film.puppet()
		_film.dress({"body": String(look), "legs": String(look), "head": String(look)}, _lit)
	for piece: Dictionary in def.parts:
		var id: StringName = _picture_of(look, piece["sprite"] as String)
		var sprite: Sprite2D = _parts[StringName(piece["name"] as String)]
		sprite.visible = Assets.has(id)
		if sprite.visible:
			ArtRigArm.dress(sprite, id)
	for arm: ArtRigArm in _arms.values():
		arm.wear(_picture_of(look, arm.upper), _picture_of(look, arm.lower))


## Back into the clothes that the rig came with.
func take_off() -> void:
	_cloth(_lit)
	_outfit = ""
	if _film != null:
		_film.puppet()
		_film.dress({}, _lit)
	for piece: Dictionary in def.parts:
		var sprite: Sprite2D = _parts[StringName(piece["name"] as String)]
		sprite.visible = true
		ArtRigArm.dress(sprite, StringName(piece["sprite"] as String))
	for arm: ArtRigArm in _arms.values():
		arm.wear(arm.upper, arm.lower)


func _cloth(cloth: ShaderMaterial) -> void:
	if _parts.has(TORSO):
		(_parts[TORSO] as Sprite2D).material = cloth
	for arm: ArtRigArm in _arms.values():
		arm.set_sleeve_material(cloth)


## Makes it somebody: clothes, a head, a build and a posture out of the wardrobe of its
## definition. The same name always gives the same one.
func become(who: String) -> void:
	_outfit = ""
	var person: ArtRigWardrobe.Person = def.wardrobe.pick(who, def.targets)
	_cloth(def.wardrobe.material(person.looks.get("torso", ""), _lit, true))
	for piece: Dictionary in def.parts:
		var sprite: Sprite2D = _parts[StringName(piece["name"] as String)]
		ArtRigArm.dress(sprite, person.picture(piece["sprite"] as String))
	for arm: ArtRigArm in _arms.values():
		arm.wear(person.picture(arm.upper), person.picture(arm.lower))
	if _film != null:
		_film.puppet()
		_film.dress(person.layers(), _lit)
	_body.scale = person.build
	_body.modulate = person.shade
	_clock = person.clock
	_phase = person.phase
	_tempo = person.tempo
	_slouch = person.slouch


## The posture on top of walking, such as &"aim". Empty for none.
func set_stance(animation: StringName) -> void:
	if animation == &"" or (_clip(animation) != null and _clip(animation).loops()):
		_stance = animation


## Shows entry `state` of `state_animations`, whether it is a stance or an action.
func show_state(state: int) -> void:
	var animation: StringName = state_animations[state] if state < state_animations.size() else &""
	if animation != &"" and not _clip(animation).loops():
		set_stance(&"")
		play(animation)
	else:
		release()
		set_stance(animation)


## Jerks the body away from a hit. The direction is global.
func flinch(direction: Vector2) -> void:
	_refresh_numbers()
	var push: float = Units.m(_numbers[&"flinch_m"])
	var pull: float = sqrt(_numbers[&"flinch_stiffness"])
	_flinch_speed += direction.rotated(-global_rotation).normalized() * push * pull * 2.0


## Puts a sprite into a hand. An empty ID takes it away.
func hold(hand: StringName, sprite_id: StringName) -> void:
	if _held.has(hand):
		_held[hand].queue_free()
		_held.erase(hand)
	if sprite_id == &"" or not _arms.has(hand):
		return
	var sprite: Sprite2D = Assets.sprite(sprite_id)
	sprite.light_mask = _shadow.light_mask
	sprite.material = _lit
	socket(hand).add_child(sprite)
	_held[hand] = sprite


## A node that follows a hand or a part, for lights and muzzle flashes.
func socket(piece: StringName) -> Node2D:
	var node: Node2D = _arms[piece].hand if _arms.has(piece) else _parts.get(piece)
	if _film != null:
		if node == null and piece in EXTRA_SOCKETS:
			node = Node2D.new()
			_body.add_child(node)
			_parts[piece] = node
		if node != null:
			_film.follow(piece, node)
	return node


## Moves the animation on. Called every frame; tests call it themselves.
func advance(delta: float) -> void:
	_refresh_numbers()
	_clock += delta * _tempo
	if _film != null:
		_run_action(delta)
		if _advance_frames(delta):
			return
		_undrawn = 0.0
		_film.puppet()
	_pose.fill(Vector3.ZERO)
	for index: int in _slouch.size():
		_pose[index] = _slouch[index]
	_add_gait(delta)
	_add_stances(delta)
	_add_action(delta if _film == null else 0.0)
	_add_physics(delta)
	_apply_pose()


## Incoming is the direction of travel of the hit in world space.
func react(incoming: Vector2, fatal: bool, blast: bool = false) -> void:
	var base := "dead" if fatal else "stagger"
	var rear := incoming.dot(Vector2.RIGHT.rotated(global_rotation)) > 0
	var variant := StringName(base + ("_blast" if blast else "_back"))
	play(variant if (blast or rear) and has_animation(variant) else StringName(base))


func pair(other: ArtRig, first: StringName, second: StringName) -> void:
	if not has_animation(first) or not other.has_animation(second):
		return
	var seconds: float = def.clips[first].seconds
	play(first, seconds)
	other.play(second, seconds)


## An external pose lasts one draw, so cancelling always preserves staggers and deaths.
func paired_pose(key: StringName, phase: float) -> Node2D:
	_pose.fill(Vector3.ZERO)
	def.clips[key].add_to(_pose, phase, 1.)
	return draw_pose(_pose)


func draw_pose(samples: PackedVector3Array) -> Node2D:
	_pose = samples
	if _film != null:
		_film.puppet()
	_apply_pose()
	return _body


func _advance_frames(delta: float) -> bool:
	var speed := Units.to_metres(velocity.length())
	var moving := speed > _numbers[&"moving_mps"]
	var gait := def.gait_at(speed)
	var lower: StringName = gait["high"] if (gait["share"] as float) >= 0.5 else gait["low"]
	if moving and lower == &"idle":
		lower = gait["high"]
	if _only_gait != &"":
		lower = _only_gait
	if _moving != moving and _action == &"":
		var edge: StringName = &"start" if moving else &"stop"
		if def.baked.has(edge):
			play(edge)
	_moving = moving
	var upper: StringName = lower if _stance == &"" else _stance
	if _action != &"":
		upper = _action
		if (
			def.baked.has(upper)
			and (not moving or def.baked[upper]["mode"] in ["hold", "paired", "once"])
		):
			lower = upper
	if not def.baked.has(upper) or not def.baked.has(lower):
		return false
	# NPCs and disguises share the player skeleton. Never put the helmet back on them.
	if _outfit != "":
		var dressed := def.sheet_id(upper, "body", _outfit, _film.half)
		if dressed == def.sheet_id(upper, "body", "", _film.half):
			return false
	_shown_speed = velocity.length()
	var stride: float = def.clips[lower].stride
	if moving and stride > 0:
		var angle := angle_difference(global_rotation, velocity.angle())
		var reverse := absf(angle) > PI / 2
		var target := wrapf(angle + PI, -PI, PI) if reverse else angle
		_heading = lerp_angle(_heading, target, _ease(_numbers[&"turn_rate"], delta))
		_phase = fposmod(_phase + _shown_speed * delta / stride * (-1 if reverse else 1), 1)
	var phase := _phase if stride > 0 else fposmod(_clock / def.clips[lower].seconds, 1)
	var share := phase if upper == lower else fposmod(_clock / def.clips[upper].seconds, 1)
	if _action != &"":
		share = _action_share
		if lower == upper:
			phase = share
	if _flinch != Vector2.ZERO or _flinch_speed != Vector2.ZERO:
		_step_flinch(delta)
	_body.position = Vector2.ZERO
	_body.rotation = 0.0
	# A socket can be sampled between draws. Only the fade still owes this time.
	_film.display(
		upper, share, lower, phase, _heading if stride > 0 else 0.0, _flinch, delta + _undrawn
	)
	_undrawn = 0.0
	return true


func _build() -> void:
	_pose.resize(def.targets.size())
	_body = Node2D.new()
	_notifier = VisibleOnScreenNotifier2D.new()
	_shadow = Assets.sprite(&"sprite.fx.shadow_body")
	_shadow.scale *= def.shadow_m
	add_child(_shadow)
	# Everybody who is out of sight stands still, which is most of a horde.
	_notifier.rect = Rect2(-Vector2.ONE, Vector2.ONE * 2.0).grow(Units.m(1.0))
	add_child(_notifier)
	add_child(_body)
	for piece: Dictionary in def.parts:
		if piece.get("layer", "body") == "leg":
			_add_part(piece)
			_legs.append(StringName(piece["name"] as String))
	for arm: Dictionary in def.arms:
		_arms[StringName(arm["name"] as String)] = ArtRigArm.new(arm, _body)
	for piece: Dictionary in def.parts:
		if piece.get("layer", "body") == "body":
			_add_part(piece)


## The creature it belongs to keeps its name in a save. Anything else is told apart by its place.
func _who() -> String:
	var owner_name: String = ""
	if get_parent().has_method(&"save_id"):
		owner_name = String(get_parent().call(&"save_id") as StringName)
	return owner_name if owner_name != "" else str(global_position.round())


func _add_part(piece: Dictionary) -> void:
	var part_name: StringName = StringName(piece["name"] as String)
	var at: Array = piece["at_m"]
	var sprite: Sprite2D = Assets.sprite(StringName(piece["sprite"] as String))
	_rest[part_name] = Vector2(Units.m(at[0] as float), Units.m(at[1] as float))
	_parts[part_name] = sprite
	_body.add_child(sprite)


func _read_motion(delta: float) -> void:
	if _last_position != Vector2.INF and delta > 0.0:
		# A jump further than any stride is a teleport, not a step.
		var step: Vector2 = global_position - _last_position
		velocity = step / delta if step.length() < Units.PER_METRE else Vector2.ZERO
	_last_position = global_position


func _add_gait(delta: float) -> void:
	var blend: float = _ease(_numbers[&"blend_rate"], delta)
	_shown_speed = lerpf(_shown_speed, velocity.length(), blend)
	var speed: float = Units.to_metres(_shown_speed)
	if speed > _numbers[&"moving_mps"]:
		# Walking backwards is walking forwards with the legs in reverse.
		var towards: float = angle_difference(global_rotation, velocity.angle())
		var backwards: bool = absf(towards) > PI * 0.5
		var wanted: float = wrapf(towards + PI, -PI, PI) if backwards else towards
		if velocity != Vector2.ZERO:
			var turn: float = _ease(_numbers[&"turn_rate"], delta)
			_heading = lerp_angle(_heading, wanted, turn)
		var gait: Dictionary = def.gait_at(speed)
		var stride: float = lerpf(
			maxf(def.clips[gait["low"]].stride, 1.0),
			def.clips[gait["high"]].stride,
			gait["share"] as float
		)
		if _only_gait != &"":
			stride = def.clips[_only_gait].stride
		elif def.clips[gait["low"]].stride == 0.0:
			stride = def.clips[gait["high"]].stride
		_phase = fposmod(_phase + _shown_speed * delta / stride * (-1.0 if backwards else 1.0), 1.0)
	var shown: Dictionary = def.gait_at(speed)
	var share: float = shown["share"]
	if _only_gait != &"":
		_only_share = move_toward(_only_share, 1.0, delta / DROP_SECONDS)
		_add_clip(_only_gait, _only_share)
	_add_clip(shown["low"] as StringName, (1.0 - share) * (1.0 - _only_share))
	_add_clip(shown["high"] as StringName, share * (1.0 - _only_share))


func _add_clip(animation: StringName, weight: float) -> void:
	var clip: ArtRigAnimation = def.clips[animation]
	clip.add_to(_pose, _phase if clip.stride > 0.0 else fposmod(_clock / clip.seconds, 1.0), weight)


func _add_stances(delta: float) -> void:
	if _stance != &"" and not _stances.has(_stance):
		_stances[_stance] = 0.0
	for animation: StringName in _stances.keys():
		var goal: float = 1.0 if animation == _stance else 0.0
		var step: float = delta * _numbers[&"blend_rate"] * 0.5
		_stances[animation] = move_toward(_stances[animation], goal, step)
		if _stances[animation] == 0.0 and goal == 0.0:
			_stances.erase(animation)
		else:
			_add_clip(animation, smoothstep(0.0, 1.0, _stances[animation]))


func _add_action(delta: float) -> void:
	if _action == &"":
		return
	_run_action(delta)
	if _action != &"":
		def.clips[_action].add_to(_pose, _action_share, 1.0)


func _run_action(delta: float) -> void:
	if _action == &"":
		return
	var clip: ArtRigAnimation = def.clips[_action]
	var left: float = delta
	if _until_strike > 0.0:
		var step: float = minf(left, _until_strike)
		_action_share += (_goal - _action_share) * step / _until_strike
		_until_strike -= step
		left -= step
	if _after_strike <= 0.0:
		return
	_action_share += left / _after_strike * _after_share
	if _action_share >= 1.0 and clip.mode == ArtRigAnimation.Mode.ACTION:
		_action = &""


## Leaning into movement and swaying back from hits.
func _add_physics(delta: float) -> void:
	if _flinch != Vector2.ZERO or _flinch_speed != Vector2.ZERO:
		_step_flinch(delta)
	var lean: Vector2 = velocity.limit_length(_shown_speed).rotated(-global_rotation) * def.lean
	var push: Vector2 = _flinch + lean
	_pose[def.targets[TORSO]] += Vector3(push.x, push.y, 0.0)
	if def.targets.has(&"head"):
		_pose[def.targets[&"head"]] += Vector3(push.x, push.y, 0.0) * 1.6


func _step_flinch(delta: float) -> void:
	# Small steps keep the spring stable when a frame takes long.
	var steps: int = ceili(delta / 0.01)
	for _step: int in steps:
		var share: float = delta / steps
		_flinch_speed -= _flinch * _numbers[&"flinch_stiffness"] * share
		_flinch_speed *= maxf(1.0 - _numbers[&"flinch_damping"] * share, 0.0)
		_flinch += _flinch_speed * share
	if _flinch.length() < 0.01 and _flinch_speed.length() < 0.1:
		_flinch = Vector2.ZERO
		_flinch_speed = Vector2.ZERO


func _apply_pose() -> void:
	var body: Vector3 = _pose[0]
	_body.position = Vector2(body.x, body.y)
	_body.rotation = body.z
	var torso: Transform2D = Transform2D.IDENTITY
	for part: StringName in _parts:
		if not def.targets.has(part):
			continue
		var offset: Vector3 = _pose[def.targets[part]]
		var shift: Vector2 = Vector2(offset.x, offset.y)
		var node: Node2D = _parts[part]
		if part in _legs:
			node.position = _rest[part] + shift.rotated(_heading)
			node.rotation = _heading * 0.8 + offset.z
			continue
		node.position = _rest[part] + shift
		node.rotation = offset.z
		if part == TORSO:
			torso = Transform2D(offset.z, node.position)
	for arm: StringName in _arms:
		_arms[arm].reach(torso, _pose[def.targets[arm]])


func _light_up() -> void:
	if _lit == null:
		_lit = ShaderMaterial.new()
		_lit.shader = LIT
		var tuning: TuningTable = Content.tuning(&"senses")
		_lit.set_shader_parameter(&"lift", tuning.number("creatures.lift"))
		_lit.set_shader_parameter(&"rim", tuning.number("creatures.rim"))
	for sprite: Node in find_children("*", "Sprite2D", true, false):
		if sprite != _shadow:
			(sprite as Sprite2D).material = _lit


func _apply_level(level: Layers.Level) -> void:
	for sprite: Node in find_children("*", "Sprite2D", true, false):
		(sprite as Sprite2D).light_mask = Layers.light_bit(level)


func _picture_of(look: StringName, original: String) -> StringName:
	return StringName("sprite.people.%s_%s" % [look, original.get_slice(".", 2)])


func _clip(animation: StringName) -> ArtRigAnimation:
	if not def.clips.has(animation):
		push_error("%s has no animation '%s'" % [rig_id, animation])
		return null
	return def.clips[animation]


## Share to move towards a goal in this frame, the same at any frame rate.
func _ease(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)


static func _refresh_numbers() -> void:
	if _numbers_frame == Engine.get_process_frames():
		return
	_numbers_frame = Engine.get_process_frames()
	var tuning: TuningTable = Content.tuning(&"art")
	for key: String in tuning.table("rig"):
		_numbers[StringName(key)] = tuning.number("rig." + key)
