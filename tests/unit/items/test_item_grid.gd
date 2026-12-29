extends GutTest
## The slot grid: stacking, splitting, swapping and full grids.

const SCRAP: StringName = &"item.scrap"  # stacks to 20
const BANDAGE: StringName = &"item.bandage"  # stacks to 5
const WRENCH: StringName = &"item.pipe_wrench"  # does not stack


func _grid(slots: int, stacks: Array[ItemStack] = []) -> ItemGrid:
	var grid: ItemGrid = ItemGrid.new(slots, 1)
	for index: int in stacks.size():
		if stacks[index] != null:
			grid._slots[index] = stacks[index]
	return grid


func _stack(id: StringName, count: int = 1, state: Dictionary = {}) -> ItemStack:
	return ItemStack.create(id, count, state)


func _counts(grid: ItemGrid) -> Array[int]:
	var result: Array[int] = []
	for index: int in grid.size():
		result.append(grid.at(index).count if grid.at(index) != null else 0)
	return result


func test_adding_fills_equal_stacks_first_and_splits_the_rest() -> void:
	var grid: ItemGrid = _grid(4, [null, _stack(SCRAP, 15)])
	assert_eq(grid.add(_stack(SCRAP, 30)), 0)
	assert_eq(_counts(grid), [20, 20, 5, 0] as Array[int])


func test_a_full_grid_returns_what_did_not_fit() -> void:
	var grid: ItemGrid = _grid(2, [_stack(WRENCH), _stack(SCRAP, 18)])
	assert_eq(grid.room_for(_stack(SCRAP, 10)), 2)
	assert_eq(grid.add(_stack(SCRAP, 10)), 8)
	assert_eq(grid.add(_stack(SCRAP, 1)), 1)
	assert_eq(grid.add(_stack(WRENCH)), 1)
	assert_eq(_counts(grid), [1, 20] as Array[int])


func test_adding_does_not_share_the_given_stack() -> void:
	var grid: ItemGrid = _grid(1)
	var stack: ItemStack = _stack(WRENCH, 1, {"durability": 0.5})
	grid.add(stack)
	stack.state["durability"] = 0.1
	assert_eq(grid.at(0).state["durability"] as float, 0.5)


func test_items_in_a_different_state_do_not_merge() -> void:
	var grid: ItemGrid = _grid(2, [_stack(SCRAP, 1, {"wet": true}), _stack(SCRAP, 1)])
	assert_false(ItemGrid.move(grid, 0, grid, 1, 0))
	assert_true(ItemGrid.move(grid, 0, grid, 1), "they swap")
	assert_eq(grid.at(1).state, {"wet": true})


func test_moving_part_of_a_stack_splits_it() -> void:
	var grid: ItemGrid = _grid(3, [_stack(SCRAP, 10), null, _stack(WRENCH)])
	assert_true(ItemGrid.move(grid, 0, grid, 1, 4))
	assert_eq(_counts(grid), [6, 4, 1] as Array[int])
	assert_false(ItemGrid.move(grid, 0, grid, 2, 3), "part of a stack cannot swap")
	assert_eq(_counts(grid), [6, 4, 1] as Array[int])


func test_merging_stops_at_the_limit() -> void:
	var grid: ItemGrid = _grid(2, [_stack(SCRAP, 15), _stack(SCRAP, 12)])
	assert_true(ItemGrid.move(grid, 0, grid, 1))
	assert_eq(_counts(grid), [7, 20] as Array[int])
	assert_false(ItemGrid.move(grid, 0, grid, 1), "the target is full")


func test_moving_nothing_or_onto_itself_changes_nothing() -> void:
	var grid: ItemGrid = _grid(2, [_stack(SCRAP, 5)])
	watch_signals(grid)
	assert_false(ItemGrid.move(grid, 0, grid, 0))
	assert_false(ItemGrid.move(grid, 1, grid, 0))
	assert_signal_not_emitted(grid, "changed")


func test_full_grids_swap_between_each_other() -> void:
	var a: ItemGrid = _grid(1, [_stack(SCRAP, 20)])
	var b: ItemGrid = _grid(1, [_stack(WRENCH)])
	assert_true(ItemGrid.move(a, 0, b, 0))
	assert_eq(a.at(0).item_id, WRENCH)
	assert_eq(b.at(0).count, 20)


func test_a_swap_is_refused_when_either_slot_does_not_accept() -> void:
	var a: ItemGrid = _grid(1, [_stack(SCRAP, 20)])
	var b: ItemGrid = _grid(1, [_stack(WRENCH)])
	b.accepts = func(_index: int, stack: ItemStack) -> bool: return stack.item_id == WRENCH
	assert_false(ItemGrid.move(a, 0, b, 0))
	assert_false(ItemGrid.move(b, 0, a, 0))
	assert_eq(b.add(_stack(SCRAP)), 1)


func test_transfer_moves_what_fits() -> void:
	var a: ItemGrid = _grid(2, [_stack(BANDAGE, 5), _stack(WRENCH)])
	var b: ItemGrid = _grid(1, [_stack(BANDAGE, 2)])
	assert_eq(a.transfer(0, b), 3)
	assert_eq(a.transfer(1, b), 0)
	assert_eq(_counts(a), [2, 1] as Array[int])
	assert_eq(a.transfer_all(_grid(4)), 3)
	assert_true(a.is_empty())


func test_take_and_remove() -> void:
	var grid: ItemGrid = _grid(3, [_stack(SCRAP, 20), _stack(WRENCH), _stack(SCRAP, 5)])
	assert_eq(grid.take(0, 8).count, 8)
	assert_eq(grid.count_of(SCRAP), 17)
	assert_eq(grid.remove(SCRAP, 14), 14)
	assert_eq(_counts(grid), [0, 1, 3] as Array[int])
	assert_eq(grid.remove(SCRAP, 10), 3)
	assert_null(grid.take(0))


func test_sort_merges_and_groups() -> void:
	var grid: ItemGrid = _grid(4, [_stack(SCRAP, 3), _stack(WRENCH), null, _stack(SCRAP, 4)])
	grid.sort()
	assert_eq(_counts(grid), [7, 1, 0, 0] as Array[int])
	assert_eq(grid.at(0).item_id, SCRAP)


func test_shrinking_repacks_and_returns_the_overflow() -> void:
	var grid: ItemGrid = _grid(4, [_stack(WRENCH), null, _stack(SCRAP, 4), _stack(BANDAGE)])
	var overflow: Array[ItemStack] = grid.resize(2, 1)
	assert_eq(_counts(grid), [1, 4] as Array[int])
	assert_eq(overflow.size(), 1)
	assert_eq(overflow[0].item_id, BANDAGE)


func test_state_survives_json() -> void:
	var grid: ItemGrid = _grid(3, [null, _stack(WRENCH, 1, {"durability": 0.5})])
	grid.add(_stack(SCRAP, 7))
	var text: String = JSON.stringify(grid.save_state())
	var copy: ItemGrid = ItemGrid.new(1, 1)
	copy.load_state(JSON.parse_string(text) as Dictionary)
	assert_eq(copy.columns, 3)
	assert_eq(_counts(copy), [7, 1, 0] as Array[int])
	assert_eq(copy.at(1).state, {"durability": 0.5})
