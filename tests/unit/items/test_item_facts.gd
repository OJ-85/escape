extends GutTest
## The line of numbers in the backpack.


func test_a_weapon_says_what_it_does_and_how_worn_it_is() -> void:
	var stack: ItemStack = ItemStack.create(&"item.pipe_wrench")
	var fresh: String = ItemFacts.line_of(stack)
	assert_string_contains(fresh, "Damage ")
	assert_string_contains(fresh, "Condition 100%")
	var weapon: WeaponStack = WeaponStack.of(stack)
	stack.state[WeaponStack.DURABILITY] = weapon.def.durability * 0.1
	assert_string_contains(ItemFacts.line_of(stack), "Condition 10%")
	assert_ne(ItemFacts.line_of(stack).get_slice("Condition", 0), fresh.get_slice("Condition", 0))


func test_medicine_and_armour_say_how_much() -> void:
	assert_string_contains(ItemFacts.line_of(ItemStack.create(&"item.jerky")), "Health +18")
	var vest: String = ItemFacts.line_of(ItemStack.create(&"item.kevlar_vest"))
	assert_string_contains(vest, "Protection 25%")
	assert_eq(ItemFacts.line_of(ItemStack.create(&"item.cloth")), "")
	assert_eq(ItemFacts.line_of(null), "")
