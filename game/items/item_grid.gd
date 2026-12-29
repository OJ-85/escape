class_name ItemGrid
extends RefCounted
## A grid of slots that hold item stacks: a backpack, a hotbar, worn equipment or a container.
## It owns the stacks inside. Change them only through these methods.

signal changed

var columns: int = 0
## Optional `func(index: int, stack: ItemStack) -> bool` that limits what a slot takes.
var accepts: Callable = Callable()

var _slots: Array[ItemStack] = []


func _init(grid_columns: int = 1, grid_rows: int = 1) -> void:
	columns = grid_columns
	_slots.resize(grid_columns * grid_rows)


## Moves items from one slot to another, in the same grid or not. Merges with an equal stack,
## fills an empty slot, or swaps when the whole stack was moved. Returns false if nothing moved.
static func move(from: ItemGrid, index: int, to: ItemGrid, to_index: int, count: int = -1) -> bool:
	var stack: ItemStack = from.at(index)
	if stack == null or (from == to and index == to_index) or not to.allows(to_index, stack):
		return false
	var amount: int = stack.count if count < 0 else mini(count, stack.count)
	var other: ItemStack = to.at(to_index)
	if other == null:
		if amount <= 0:
			return false
		to._slots[to_index] = from._split(index, amount)
	elif other.can_merge(stack):
		amount = mini(amount, _limit(stack) - other.count)
		if amount <= 0:
			return false
		other.count += from._split(index, amount).count
	else:
		if amount < stack.count or not from.allows(index, other):
			return false
		to._slots[to_index] = stack
		from._slots[index] = other
	from.changed.emit()
	if to != from:
		to.changed.emit()
	return true


static func _limit(stack: ItemStack) -> int:
	return ItemDef.of(stack).stack_max


static func _copy(stack: ItemStack, count: int) -> ItemStack:
	return ItemStack.create(stack.item_id, count, stack.state.duplicate(true))


func size() -> int:
	return _slots.size()


## The stack in a slot, or null.
func at(index: int) -> ItemStack:
	return _slots[index]


func allows(index: int, stack: ItemStack) -> bool:
	return not accepts.is_valid() or accepts.call(index, stack) as bool


func is_empty() -> bool:
	return _slots.all(func(stack: ItemStack) -> bool: return stack == null)


func first_empty() -> int:
	return _slots.find(null)


func count_of(id: StringName) -> int:
	var total: int = 0
	for stack: ItemStack in _slots:
		if stack != null and stack.item_id == id:
			total += stack.count
	return total


## How many of this stack would fit.
func room_for(stack: ItemStack) -> int:
	var limit: int = _limit(stack)
	var room: int = 0
	for index: int in size():
		if not allows(index, stack):
			continue
		if _slots[index] == null:
			room += limit
		elif _slots[index].can_merge(stack):
			room += limit - _slots[index].count
	return mini(room, stack.count)


## Adds as much as fits and returns how many were left over. The given stack is not changed.
## Equal stacks fill up first. With `merge_only`, empty slots stay empty.
func add(stack: ItemStack, merge_only: bool = false) -> int:
	var limit: int = _limit(stack)
	var left: int = stack.count
	for held: ItemStack in _slots:
		if held != null and held.can_merge(stack):
			var moved: int = clampi(limit - held.count, 0, left)
			held.count += moved
			left -= moved
	if not merge_only:
		for index: int in size():
			if left > 0 and _slots[index] == null and allows(index, stack):
				var moved: int = mini(limit, left)
				_slots[index] = _copy(stack, moved)
				left -= moved
	if left < stack.count:
		changed.emit()
	return left


## Takes items out of a slot, all of them by default. Returns null when it is empty.
func take(index: int, count: int = -1) -> ItemStack:
	var stack: ItemStack = _slots[index]
	if stack == null or count == 0:
		return null
	var taken: ItemStack = _split(index, stack.count if count < 0 else mini(count, stack.count))
	changed.emit()
	return taken


## Removes up to `count` of an item from anywhere in the grid. Returns how many were removed.
func remove(id: StringName, count: int) -> int:
	var left: int = count
	for index: int in size():
		if left > 0 and _slots[index] != null and _slots[index].item_id == id:
			left -= _split(index, mini(left, _slots[index].count)).count
	if left < count:
		changed.emit()
	return count - left


## Sends a slot's items to wherever they fit in another grid. Returns how many moved.
func transfer(index: int, to: ItemGrid, count: int = -1) -> int:
	var stack: ItemStack = _slots[index]
	if stack == null:
		return 0
	var wanted: int = stack.count if count < 0 else mini(count, stack.count)
	var moved: int = wanted - to.add(_copy(stack, wanted))
	if moved > 0:
		_split(index, moved)
		changed.emit()
	return moved


func transfer_all(to: ItemGrid) -> int:
	var moved: int = 0
	for index: int in size():
		moved += transfer(index, to)
	return moved


## Merges stacks and orders them by category, then ID.
func sort() -> void:
	var stacks: Array[ItemStack] = []
	stacks.assign(_slots.filter(func(stack: ItemStack) -> bool: return stack != null))
	stacks.sort_custom(_comes_before)
	_slots.fill(null)
	for stack: ItemStack in stacks:
		add(stack)
	changed.emit()


## Changes the number of slots and returns the stacks that no longer have one.
func resize(new_columns: int, new_rows: int) -> Array[ItemStack]:
	var cut: Array[ItemStack] = _slots.slice(new_columns * new_rows)
	columns = new_columns
	_slots.resize(new_columns * new_rows)
	var overflow: Array[ItemStack] = []
	for stack: ItemStack in cut:
		var left: int = add(stack) if stack != null else 0
		if left > 0:
			overflow.append(_copy(stack, left))
	changed.emit()
	return overflow


func clear() -> void:
	_slots.fill(null)
	changed.emit()


func save_state() -> Dictionary:
	var stacks: Array = []
	for stack: ItemStack in _slots:
		if stack == null:
			stacks.append(null)
		else:
			stacks.append(stack.to_dict())
	return {"columns": columns, "slots": stacks}


## Items that no longer exist in the content are dropped with a warning. The grid never
## shrinks, so a save from before a slot was added still loads.
func load_state(state: Dictionary) -> void:
	columns = int(state["columns"] as float)
	var stacks: Array = state["slots"]
	_slots.resize(maxi(stacks.size(), size()))
	_slots.fill(null)
	for index: int in stacks.size():
		if stacks[index] == null:
			continue
		var stack: ItemStack = ItemStack.from_dict(stacks[index] as Dictionary)
		if Content.items.has(stack.item_id):
			_slots[index] = stack
		else:
			push_warning("The save holds the unknown item %s" % stack.item_id)
	changed.emit()


## Keeps the same object when the whole stack leaves, so holders can track it.
func _split(index: int, count: int) -> ItemStack:
	var stack: ItemStack = _slots[index]
	if count >= stack.count:
		_slots[index] = null
		return stack
	stack.count -= count
	return _copy(stack, count)


func _comes_before(a: ItemStack, b: ItemStack) -> bool:
	var first: String = "%s %s" % [ItemDef.of(a).category, a.item_id]
	var second: String = "%s %s" % [ItemDef.of(b).category, b.item_id]
	return first < second if first != second else a.count > b.count
