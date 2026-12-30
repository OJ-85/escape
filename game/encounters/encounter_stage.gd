class_name EncounterStage
extends RefCounted
## One encounter while it stands in the world. It is never saved: whoever loads a game finds
## that those people have moved on.

const PROP_Z: int = -20
const PEOPLE: String = "person"

var def: EncounterDef = null
var at: Vector2 = Vector2.ZERO
var turn: int = 0
## From 0 to 1, drawn once, so that the same encounter does not always turn out the same.
var roll: float = 0.0
var ends_at: float = 0.0
var is_met: bool = false
## Nothing is left to decide. What stands there remains until the player has gone.
var is_settled: bool = false
## Whether its pieces are in the world. A far one is only smoke until the player gets near.
var is_standing: bool = false

var _director: EncounterDirector = null
## Everything it brought into the world, apart from items, which belong to the player.
var _nodes: Array[Node2D] = []
var _foes: Array[Node2D] = []
var _items: Array[ItemPickup] = []
var _released: Dictionary[String, bool] = {}
## Leads walkers around the big things. Null while there are none.
var _ways: EncounterWays = null
var _smoke: EncounterSmoke = null


func _init(owner: EncounterDirector, from: EncounterDef) -> void:
	_director = owner
	def = from


func raise() -> void:
	is_standing = true
	release("")


## Lets the smoke of a far one drift towards somebody.
func show_smoke(towards: Vector2) -> void:
	_smoke = EncounterSmoke.new(Color.html(def.smoke["colour"] as String), at, towards)
	_world().spawn(_smoke, at, Layers.Level.STREET)


## Brings in the pieces of a group. A second time does nothing.
func release(group: String) -> void:
	if _released.has(group):
		return
	_released[group] = true
	for piece: Dictionary in def.pieces_of(group):
		_bring(piece)


## The people drop the pretence and attack as what their piece names in `turns`.
func turn_people() -> void:
	for piece: Dictionary in def.pieces:
		if not piece.has("turns") or not piece.has(PEOPLE):
			continue
		for node: Node2D in _nodes.duplicate():
			var person: Npc = node as Npc if is_instance_valid(node) else null
			if person == null or person.npc_id != StringName(piece[PEOPLE] as String):
				continue
			var spot: Vector2 = person.global_position
			var was_alive: bool = not HealthComponent.of(person).is_dead()
			_nodes.erase(node)
			person.queue_free()
			if was_alive:
				_human(StringName(piece["turns"] as String), spot)


func make_noise(noise: StringName) -> void:
	noise_at(_world(), noise, at)


## A noise that nobody in particular makes.
static func noise_at(world: WorldRoot, noise: StringName, where: Vector2) -> void:
	var source: Node2D = Node2D.new()
	source.add_to_group(Groups.ENTITY)
	var emitter: NoiseEmitter = NoiseEmitter.new()
	source.add_child(emitter)
	world.spawn(source, where, Layers.Level.STREET)
	emitter.emit_noise(noise)
	source.queue_free()


func settle() -> void:
	is_settled = true


## Whether everything hostile that came with it is dead or has given up.
func is_clear() -> bool:
	for node: Node2D in _foes:
		if not is_instance_valid(node) or HealthComponent.of(node).is_dead():
			continue
		if node is HumanUnit and (node as HumanUnit).has_given_up:
			continue
		return false
	return true


## Whether nobody is left who could still talk, and nothing to look into.
func is_silent() -> bool:
	for node: Node2D in _nodes:
		if not is_instance_valid(node):
			continue
		if node is EncounterSpot:
			return false
		if node is Npc and not HealthComponent.of(node).is_dead():
			return false
	return true


func clear_away() -> void:
	if _ways != null:
		_ways.open_all()
		_ways = null
	if is_instance_valid(_smoke):
		_smoke.fade()
	for node: Node2D in _nodes + _foes:
		if is_instance_valid(node):
			node.queue_free()
	# What nobody has come near was never there. The rest is the player's to fetch.
	for item: ItemPickup in _items:
		if not is_met and is_instance_valid(item):
			Services.save.mark_destroyed((item.get_node("Saveable") as Saveable).save_id)
			item.queue_free()
	_nodes.clear()
	_foes.clear()
	_items.clear()


func _bring(piece: Dictionary) -> void:
	var offset: Vector2 = EncounterGround.turned(EncounterGround.offset_of(piece), turn)
	var spot: Vector2 = at + offset.round() * Units.PER_METRE
	var arrives: bool = piece.get("arrives", false)
	if arrives:
		spot = _director.way_in(at)
	if piece.has("prop"):
		_prop(piece, spot)
	elif piece.has(PEOPLE):
		var person: Npc = Npc.create(StringName(piece[PEOPLE] as String))
		_add(person, spot)
		person.face(at)
	elif piece.has("item"):
		var stack: ItemStack = ItemStack.create(
			StringName(piece["item"] as String), int(piece.get("count", 1.0) as float)
		)
		_items.append(ItemPickup.spawn(_world(), stack, spot, Layers.Level.STREET))
	elif piece.has("dialogue"):
		_spot(piece, spot)
	elif piece.has("enemy"):
		var id: StringName = StringName(piece["enemy"] as String)
		for index: int in int(piece.get("count", 1.0) as float):
			var aside: Vector2 = Vector2.from_angle(index * 2.4) * Units.m(0.35) * sqrt(index)
			if (Content.enemies.get_def(id) as EnemyDef).has_tag(&"human"):
				var unit: HumanUnit = _human(id, spot + aside)
				_post(piece, unit)
				if arrives and unit is Human:
					(unit as Human).brain.investigate(at)
			else:
				var infected: Infected = _infected(
					id, spot + aside, piece.get("asleep", false) as bool
				)
				if arrives:
					infected.behaviour.investigate(at)


func _world() -> WorldRoot:
	return WorldRoot.current(_director.get_tree())


func _add(node: Node2D, spot: Vector2) -> void:
	_world().spawn(node, spot, Layers.Level.STREET)
	_nodes.append(node)


func _prop(piece: Dictionary, spot: Vector2) -> void:
	var holder: Node2D = Node2D.new()
	var picture: Sprite2D = Assets.sprite(StringName(piece["prop"] as String))
	picture.z_index = PROP_Z
	picture.light_mask = Layers.light_bit(Layers.Level.STREET)
	holder.add_child(picture)
	holder.rotation = turn * PI / 2.0 + deg_to_rad(piece.get("angle", 0.0) as float)
	if piece.has("light_m"):
		holder.add_child(_light(piece))
	if piece.has("size"):
		holder.add_child(_body(piece["size"] as Array))
	_add(holder, spot)
	if piece.has("size"):
		if _ways == null:
			_ways = EncounterWays.new(_director.get_tree())
		_ways.close(holder.global_transform, _units(piece["size"] as Array))


## A size in metres from the data, in units.
static func _units(size: Array) -> Vector2:
	return Vector2(size[0] as float, size[1] as float) * Units.PER_METRE


func _light(piece: Dictionary) -> WorldLight:
	var light: WorldLight = WorldLight.new()
	light.radius_m = piece["light_m"] as float
	light.color = Color.html(piece.get("light_colour", "#ffb366") as String)
	light.flicker = 0.3
	return light


func _body(size: Array) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = Layers.bit(Layers.Category.LOW, Layers.Level.STREET)
	body.collision_mask = 0
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = _units(size)
	var outline: CollisionShape2D = CollisionShape2D.new()
	outline.shape = shape
	body.add_child(outline)
	return body


func _spot(piece: Dictionary, where: Vector2) -> void:
	var spot: EncounterSpot = (
		(load(EncounterSpot.SCENE) as PackedScene).instantiate() as EncounterSpot
	)
	spot.dialogue = StringName(piece["dialogue"] as String)
	spot.prompt_key = StringName(piece["use_key"] as String)
	spot.hold_seconds = piece.get("hold", 0.0) as float
	spot.is_wanted = func() -> bool: return not is_settled
	_add(spot, where)


func _infected(id: StringName, spot: Vector2, asleep: bool) -> Infected:
	var infected: Infected = InfectedSystem.current(_director.get_tree()).spawn(
		id, spot, Layers.Level.STREET, &"", asleep
	)
	forget_in_saves(infected)
	_foes.append(infected)
	return infected


## Those who walk a round, and those who only fight whom their faction fights.
func _post(piece: Dictionary, unit: HumanUnit) -> void:
	unit.is_provoked = not piece.get("calm", false)
	for stop: Vector2 in EncounterGround.stops_of(piece):
		var turned: Vector2 = EncounterGround.turned(stop, turn).round()
		unit.route.append(at + turned * Units.PER_METRE)


func _human(id: StringName, spot: Vector2) -> HumanUnit:
	var unit: HumanUnit = HumanSystem.current(_director.get_tree()).spawn(
		id, spot, Layers.Level.STREET
	)
	unit.is_provoked = true
	forget_in_saves(unit)
	_foes.append(unit)
	return unit


## Takes something out of the save, because it belongs to a moment.
static func forget_in_saves(node: Node) -> void:
	var saveable: Saveable = node.get_node("Saveable") as Saveable
	saveable.remove_from_group(Groups.SAVEABLE)
	saveable.save_id = &""
	saveable.respawn_scene = ""
