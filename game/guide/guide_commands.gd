extends RefCounted
## Console commands of the field guide.


func _init() -> void:
	Debug.register(
		&"guide",
		"guide [meet <enemy>|kill <enemy> [count]|item <item>|all]",
		"List or fill the field guide",
		_guide
	)


func _guide(words: PackedStringArray) -> String:
	var book: GuideLog = GuideLog.current(Debug.get_tree())
	if book == null:
		return "There is no run"
	var name: String = words[1] if words.size() > 1 else ""
	match words[0] if not words.is_empty() else "":
		"meet":
			book.meet(StringName("enemy." + name))
		"kill":
			for _each: int in int(words[2]) if words.size() > 2 else 1:
				book.count_kill(StringName("enemy." + name))
		"item":
			book.find_item(StringName("item." + name))
		"all":
			for enemy: ContentDef in Content.enemies.all():
				for _each: int in 3:
					book.count_kill(enemy.id)
			for item: ContentDef in Content.items.all():
				book.find_item(item.id)
	var lines: PackedStringArray = []
	for def: ContentDef in Content.registry(GuideEntryDef.KIND).all():
		var entry: GuideEntryDef = def as GuideEntryDef
		if not entry.enemies.is_empty() and book.knows(entry):
			lines.append("%s: %d" % [entry.id, book.kills_of(entry)])
	lines.append("%d items" % book.items().size())
	return "\n".join(lines)
