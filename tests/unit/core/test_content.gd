extends GutTest
## Loading, checking and finding content.

const FIXTURES: String = "res://tests/unit/core/fixtures"


func test_all_shipped_content_is_valid() -> void:
	assert_eq("\n".join(Content.errors), "")


func test_definitions_become_typed_values() -> void:
	var def: ExampleBeaconDef = (
		Content.registry(&"examples").get_def(&"example.beacon.uv") as ExampleBeaconDef
	)
	assert_eq(def.light_radius_m, 4.0)
	assert_eq(def.light_colour, Color.html("#8c5cff"))
	assert_true(def.has_tag(&"uv"))
	assert_eq(Content.registry(&"examples").with_tag(&"uv").size(), 1)


func test_unknown_ids_are_reported() -> void:
	assert_null(Content.items.get_def(&"item.nonsense"))
	assert_push_error("Unknown items ID")


func test_broken_content_is_explained() -> void:
	var loader: ContentLoader = ContentLoader.new()
	loader.load_from(FIXTURES.path_join("broken_content"))
	var report: String = "\n".join(loader.errors)
	assert_string_contains(report, "(thing.no_size): is missing 'size'")
	assert_string_contains(report, "(thing.extra): has the unknown field 'colour'")
	assert_string_contains(report, "the ID 'Thing Bad' does not match")
	assert_string_contains(report, "thing.good is already defined")
	assert_string_contains(report, "names the unknown things 'thing.gone'")
	assert_string_contains(report, "orphans has no _schema/kind.json")
	assert_eq(loader.errors.size(), 6)
	assert_true(loader.registries[&"things"].has(&"thing.good"))


func test_schema_keywords() -> void:
	var schema: Dictionary = {
		"type": "object",
		"properties":
		{
			"count": {"type": "integer", "minimum": 1.0, "maximum": 3.0},
			"list": {"type": "array", "minItems": 1.0, "items": {"enum": ["a", "b"]}},
		},
		"additionalProperties": {"type": "boolean"},
	}
	assert_true(SchemaValidator.new().validate({"count": 2.0, "list": ["a"], "x": true}, schema))
	for bad: Dictionary in [
		{"count": 2.5}, {"count": 0.0}, {"count": 4.0}, {"list": []}, {"list": ["c"]}, {"x": 1.0}
	]:
		assert_false(SchemaValidator.new().validate(bad, schema), str(bad))
	assert_false(SchemaValidator.new().validate({}, {"typo": 1.0}), "unknown keywords fail")


func test_tuning_values_and_overrides() -> void:
	var table: TuningTable = TuningTable.new(&"t", {"a": {"b": 2.0}, "list": [1.0, 2.0]})
	assert_eq(table.number("a.b"), 2.0)
	assert_eq(table.numbers("list"), [1.0, 2.0] as Array[float])
	table.override("a.b", 5.0)
	assert_eq(table.integer("a.b"), 5)
	table.clear_overrides()
	assert_eq(table.number("a.b"), 2.0)
	assert_eq(table.number("a.c"), 0.0)
	assert_push_error("t.a.c is missing")


func test_text_keys_and_values() -> void:
	assert_true(Localization.has_key(&"core.interact"))
	assert_false(Localization.has_key(&"core.nonsense"))
	assert_eq(
		Localization.text(&"example_feature.too_many", {"count": 2}),
		"Only 2 lamps can be lit at once"
	)


func test_assets_have_real_files_or_placeholders() -> void:
	var beacon: Sprite2D = autofree(Assets.sprite(&"sprite.example_feature.beacon"))
	assert_eq(beacon.texture.get_size(), Vector2(128, 128))
	assert_eq(beacon.offset, Vector2(-64, -64))
	assert_not_null(Assets.texture(&"sprite.not_drawn_yet"))
	assert_true(Assets.missing.has(&"sprite.not_drawn_yet"))
	assert_null(Assets.sound(&"sfx.not_made_yet"))
