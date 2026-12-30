extends GutTest
## The first rain or lamp must not stop the game to build a shader.

## Menus and endings stand still while theirs are built.
const NOT_IN_PLAY: Array[String] = ["res://game/ui/menus/", "res://game/escape/endings/"]


func test_every_shader_of_the_world_is_drawn_behind_the_loading_screen() -> void:
	var warmed: Array = ShaderWarmup.SHADERS.map(
		func(shader: Shader) -> String: return shader.resource_path
	)
	for path: String in _shaders_in("res://game"):
		var is_in_play: bool = not NOT_IN_PLAY.any(
			func(folder: String) -> bool: return path.begins_with(folder)
		)
		assert_eq(path in warmed, is_in_play, path)


func test_dry_ground_has_a_cheap_shader() -> void:
	var layer: WeatherLayer = WeatherLayer.create(WeatherLayer.GROUND)
	add_child_autofree(layer)
	var values: Dictionary[StringName, Variant] = {&"wetness": 0.0, &"ash_cover": 0.0}
	var shader: Callable = func() -> Shader: return (layer.material as ShaderMaterial).shader
	layer.show_over(Rect2(0, 0, 100, 100), Layers.Level.STREET, values)
	assert_eq(shader.call(), WeatherLayer.GROUND_DRY)
	values[&"wetness"] = 0.5
	layer.show_over(Rect2(0, 0, 100, 100), Layers.Level.STREET, values)
	assert_eq(shader.call(), WeatherLayer.GROUND)
	values[&"wetness"] = 0.0
	values[&"ash_cover"] = 0.5
	layer.show_over(Rect2(0, 0, 100, 100), Layers.Level.STREET, values)
	assert_eq(shader.call(), WeatherLayer.GROUND)


func _shaders_in(folder: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gdshader"):
			result.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		result.append_array(_shaders_in(folder.path_join(inner)))
	return result
