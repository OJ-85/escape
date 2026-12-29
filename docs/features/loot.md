# Loot

What containers on a map hold. A blueprint names a table, `loot=loot.millrace.shop`, and `LootContainer` fills itself from it. It replaces the plain container of the world feature.

Tables are in `content/loot/<name>.json`:

```json
[{"id": "loot.millrace.shop", "rolls": [
  {"item": "item.canned_food", "chance": 0.6, "min": 1, "max": 3}
]}]
```

- Each roll is drawn on its own. Without a `chance` the item is always there.
- The same run seed and container always give the same loot, in whatever order they are searched.
- What is left in a container is saved. A table that does not exist leaves it empty, and the map checker says so.
