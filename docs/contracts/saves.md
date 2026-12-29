# Saves

## Things in the world

Add a `Saveable` node under the entity's root and give the root two methods:

```gdscript
func save_state() -> Dictionary:
	return {"lit": lit}

func load_state(state: Dictionary) -> void:
	lit = state["lit"] as bool
```

- `save_id` must be unique and stable. `mapc` gives one to everything placed by a blueprint.
- For entities created in play, set `save_id = Saveable.make_id("drop")` and `respawn_scene` before adding them to the world. Loading creates them again.
- Before removing an entity for good, call `mark_destroyed()`. Otherwise it returns when its chunk loads again.
- State is kept when an entity leaves the tree and applied when it returns. Streaming needs no extra work.

## Systems

State that is not in the world, such as quests or skills, is a section:

```gdscript
Services.save.register_section(&"quests", save_state, load_state)
```

Register once, when the system starts. A section missing from an older save is not loaded, so systems need good defaults.

## Rules for state

- JSON-safe values only: dictionaries with string keys, arrays, strings, numbers, booleans and null.
- Numbers come back as `float`. Convert: `int(state["count"] as float)`.
- Write a `Vector2` as `[x, y]`, an ID as a string, and a 64-bit integer as text.
- Do not save what can be derived.

## Slots

`Services.save.save_game(slot)` and `load_game(slot)`. `reset()` forgets the current run; call it for a new game and before tests that use `Saveable`.

`load_game` works on a world that is already open. To load from a menu, free the old world first, call `load_game`, then build the new world. Freeing the old world last would write its state over the loaded one.

The core service keeps slots in memory. A9 replaces storage by overriding `_write_slot`, `_read_slot`, `delete_slot`, `slots` and `has_slot`, and adds migrations by `version`.
