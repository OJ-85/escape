class_name ArtRigArm
extends RefCounted
## An arm of two pieces that reaches for a point. The elbow follows by itself.

## Never quite straight, because a locked elbow snaps.
const FULL_REACH: float = 0.98

var hand: Node2D = Node2D.new()
## The pictures it was made with.
var upper: StringName = &""
var lower: StringName = &""

var _upper: Sprite2D = null
var _lower: Sprite2D = null
var _shoulder: Vector2 = Vector2.ZERO
var _rest: Vector2 = Vector2.ZERO
var _lengths: Vector2 = Vector2.ONE
var _bend: float = 1.0


func _init(data: Dictionary, host: Node2D) -> void:
	upper = StringName(data["upper"] as String)
	lower = StringName(data["lower"] as String)
	_shoulder = _vector(data["shoulder_m"] as Array)
	_rest = _vector(data["rest_m"] as Array)
	_lengths = _vector(data["lengths_m"] as Array)
	_bend = data["bend"] as float
	_upper = Assets.sprite(upper)
	_lower = Assets.sprite(lower)
	hand.name = (data["name"] as String).to_pascal_case()
	host.add_child(_upper)
	host.add_child(_lower)
	host.add_child(hand)


## Places the arm. `torso` moves the shoulder, `offset` moves the hand from its rest.
func reach(torso: Transform2D, offset: Vector3) -> void:
	var shoulder: Vector2 = torso * _shoulder
	var goal: Vector2 = torso * _rest + Vector2(offset.x, offset.y)
	var elbow: Vector2 = elbow_for(shoulder, goal, _lengths, _bend)
	_upper.position = shoulder
	_upper.rotation = (elbow - shoulder).angle()
	_lower.position = elbow
	_lower.rotation = (goal - elbow).angle()
	hand.position = elbow + Vector2.from_angle(_lower.rotation) * _lengths.y
	hand.rotation = torso.get_rotation() + offset.z


## Other pictures for the two pieces.
func wear(upper_id: StringName, lower_id: StringName) -> void:
	dress(_upper, upper_id)
	dress(_lower, lower_id)


func set_sleeve_material(material: ShaderMaterial) -> void:
	_upper.material = material


## Puts another picture on a sprite, at its own pivot.
static func dress(sprite: Sprite2D, id: StringName) -> void:
	sprite.texture = Assets.texture(id)
	sprite.offset = -Assets.pivot(id)


## Where the elbow goes when the hand is at `goal`, or as close as it can get.
static func elbow_for(shoulder: Vector2, goal: Vector2, lengths: Vector2, bend: float) -> Vector2:
	var span: Vector2 = goal - shoulder
	var nearest: float = absf(lengths.x - lengths.y) + 0.01
	var distance: float = clampf(span.length(), nearest, (lengths.x + lengths.y) * FULL_REACH)
	var along: float = (
		(lengths.x * lengths.x - lengths.y * lengths.y + distance * distance) / (2.0 * distance)
	)
	var aside: float = sqrt(maxf(lengths.x * lengths.x - along * along, 0.0))
	var direction: Vector2 = span.normalized() if span != Vector2.ZERO else Vector2.RIGHT
	return shoulder + direction * along + direction.orthogonal() * -bend * aside


static func _vector(pair: Array) -> Vector2:
	return Vector2(Units.m(pair[0] as float), Units.m(pair[1] as float))
