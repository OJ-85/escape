# Debug tools

The console opens with the key left of 1, or F1. Debug tools are on in development builds and in release builds started with `-- --debug-tools`.

`help` lists every command. Core ones are `time`, `timescale`, `seed`, `save`, `load`, `sandbox`, `content`, `noise`, `overlay` and `quit`.

## Adding a command

1. Write a `RefCounted` script that registers in `_init`:

```gdscript
func _init() -> void:
	Debug.register(&"heat", "heat <0-100>", "Set hideout heat", _heat)

func _heat(words: PackedStringArray) -> String:
	...
	return "Heat is 40"
```

2. Add it to `content/extensions/debug_commands/<feature>.json`.

Commands return their reply as text. Tests and golden cases can run them with `Debug.execute("heat 40")`.

## Adding an overlay

Add a `Control` scene or script to `content/extensions/debug_overlays/<feature>.json`. `overlay <id>` turns it on and off. It is created on first use.

Debug text is for developers and is not translated.
