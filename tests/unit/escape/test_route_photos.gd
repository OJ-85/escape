extends GutTest


func test_each_route_has_its_own_print() -> void:
	var seen: Dictionary = {}
	for route: RouteDef in Content.registry(&"routes").all():
		# Other suites register synthetic routes with no content file.
		if route.origin.is_empty():
			continue
		var id := EscapeSheet.photograph(route.id)
		assert_true(Assets.has(id), route.id)
		assert_false(seen.has(id))
		seen[id] = true
	assert_eq(seen.size(), 6)
