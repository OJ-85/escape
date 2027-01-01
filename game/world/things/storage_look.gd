class_name StorageLook
extends RefCounted
## Only state changes animate. The loot grid may emit several changes in one transaction.

enum State { NEW, LOCKED, CLOSED, FULL, EMPTY }

var _state: State = State.NEW
var _goods: Sprite2D


func pose(box: MapContainer, locked: bool, search: bool, empty: bool, animate: bool) -> void:
	var state: State = State.EMPTY if empty else State.FULL
	if locked or search:
		state = State.LOCKED if locked else State.CLOSED
	if state == _state and animate:
		return
	var before: State = _state
	_state = state
	if animate and state >= State.FULL and before >= State.FULL:
		_goods.visible = not empty
		return
	var own := StringName("sprite.world.container_%s" % box.kind())
	var id: StringName = own if Assets.has(own) else &"sprite.world.container"
	if state < State.FULL:
		box.show_sprite(id)
		if locked:
			ThingMotion.part(box.visual, &"sprite.world.padlock")
		return
	box.show_sprite(&"")
	var front: Sprite2D
	var turn: bool = false
	var drawer: bool = false
	match box.kind():
		&"locker", &"fridge":
			# The top stays put. The door turns on its left pin.
			var cabinet := ThingMotion.part(box.visual, id)
			cabinet.region_enabled = true
			cabinet.region_rect = Rect2(0, 0, 128, 98)
			ThingMotion.part(box.visual, &"sprite.world.drawer", Vector2(0, 11)).scale *= .81
			_goods = ThingMotion.part(box.visual, &"sprite.world.goods", Vector2(0, 11))
			_goods.scale *= .64
			front = ThingMotion.part(box.visual, &"sprite.world.cabinet_leaf", Vector2(-11, 9))
			front.offset.x += 44
			turn = true
		&"shelf":
			ThingMotion.part(box.visual, &"sprite.world.drawer")
			front = ThingMotion.part(box.visual, &"sprite.world.drawer")
			_goods = ThingMotion.part(front, &"sprite.world.goods")
			_goods.scale = Vector2.ONE * .72
			var pull := ThingMotion.part(front, &"sprite.world.cabinet_leaf", Vector2(0, 21))
			pull.scale = Vector2(1.13, .77)
			drawer = true
		_:
			var interior: StringName = &"sprite.world.bin_inside"
			if box.kind() == &"trash":
				interior = &"sprite.world.bin_round"
			elif box.kind() == &"safe":
				interior = &"sprite.world.safe_inside"
			ThingMotion.part(box.visual, interior)
			_goods = ThingMotion.part(box.visual, &"sprite.world.goods")
			front = ThingMotion.part(box.visual, id)
			if box.kind() == &"safe":
				front.position.x = -11
				front.offset.x += 44
			else:
				front.position.y = -12
				front.offset.y += 48
	_goods.visible = not empty
	var destination: Vector2 = front.position
	if drawer:
		destination.y = 12.
	var angle: float = 1.24 if turn else 0.
	var size: Vector2 = front.scale
	if not turn and not drawer:
		if box.kind() == &"safe":
			size.x *= -.3
		else:
			size.y *= -.26
	if not animate:
		front.position = destination
		front.rotation = angle
		front.scale = size
		return
	# Inventory may pause the world on this same tick.
	var opening := front.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	opening.set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if turn:
		opening.tween_property(front, "rotation", angle + .07, .25)
		opening.chain().tween_property(front, "rotation", angle, .07)
	elif drawer:
		opening.tween_property(front, "position", destination, .22)
	else:
		opening.tween_property(front, "scale", size, .29)
