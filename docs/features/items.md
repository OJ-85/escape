# Items and inventory

What the player can carry, wear, use and store. Try it with `make run ARGS="--sandbox=items"`.

## Parts

| Part | What it is |
| --- | --- |
| `ItemDef` | An item from `content/items/`. Adding one means adding an object to a JSON file. |
| `ItemGrid` | A grid of slots with stacks. The backpack, the hotbar, worn equipment and containers are all grids. |
| `InventoryComponent` | What an entity carries. `InventoryComponent.of(node)`. The player gets one through the `player` slot. |
| `ItemStorage` | Makes any entity with an `Interactable` a container. `ItemStorage.of(node).grid` holds its items. |
| `ItemPickup` | A stack on the ground. `ItemPickup.spawn(world, stack, at, level)` |
| `ItemContainer` | A ready-made crate for sandboxes |
| `InventoryScreen`, `ItemHotbar` | The interface, both in the `hud` slot. The hotbar hides while it is empty. |

## Using it from another feature

```gdscript
var inventory: InventoryComponent = InventoryComponent.of(player)
inventory.held()                          # the stack in the hand, or null
inventory.worn(&"head")                   # the stack in head, body, tool or light, or null
inventory.pick_up(stack)                  # returns how many did not fit
inventory.count_of(&"item.scrap")
inventory.spend(&"item.scrap", 5)         # all or nothing
```

- **The hand is the selected hotbar slot.** `Events.items.equipped` has the slot `hand` for it, and the names above for worn items.
- **Stack state**, such as durability, lives in `ItemStack.state`. Stacks merge only when it is equal. Changing `state` in place does not emit `changed`.
- **Never edit a grid's stacks from outside.** Use its methods, or the display will be out of date.
- **A light attack with a consumable in the hand uses it.** Combat should not swing when `ItemDef.of(inventory.held()).is_usable()`.
- **An entity that owns an `ItemStorage`** saves it by returning `ItemStorage.of(self).save_state()` from its own `save_state`. The inventory of the player saves itself as `player.inventory`.

## Item fields

| Field | Meaning |
| --- | --- |
| `category` | `weapon`, `throwable`, `tool` and `consumable` can go in the hotbar. `quest` items cannot be dropped. |
| `stack_max` | how many fit in a slot |
| `value` | for barter |
| `equip_slot` | where it is worn: `head`, `body`, `tool` or `light` |
| `use_effects` | what using it does, as `{"effect": "heal", "amount": 20}` |
| `worn_effects`, `worn_tuning`, `lamp` | what wearing it does, see [arsenal.md](arsenal.md) |
| `tags` | `healing` items are considered by the quick heal action |

The backpack shows an item's numbers in one line (`ItemFacts`). A feature adds its own with a script in the `item_facts` slot that has `facts(stack: ItemStack) -> PackedStringArray`, as `WeaponFacts` does.

The tooltip of a slot (`ItemTips`) compares it with what is in the hand or worn, and says how many the player carries. A feature adds lines with a script in the `item_tips` slot that has `tips(stack: ItemStack, tree: SceneTree) -> PackedStringArray`, as `GuideTips` does.

An item is used up only when at least one effect would do something. Effects are `ItemEffect` scripts in the `item_effects` extension slot. `heal`, `stamina` and `viral_load` are here; `stop_bleeding` and `mend_fracture` come from combat.

A key is an item of the category `quest` in `content/items/keys.json`. `ItemKeys` opens a door for whoever carries the item named in the door's `key`. The key is kept. Lockpicks are in [loot.md](loot.md).

## Controls

| Action | In play | In the inventory |
| --- | --- | --- |
| `inventory` | open | close |
| `hotbar_1` to `hotbar_4` | select, or use a consumable that is selected already | |
| `hotbar_next`, `hotbar_previous` | change the selection | |
| `quick_heal` | use the strongest healing item that wastes nothing | |
| `attack_light` | use a held consumable | |
| `ui_accept` or left click | | lift a stack, then put it in another slot |
| drag | | move a stack |
| `interact` or right click | | use, equip or put away. With a container open, move to the other side. |
| `ui_cancel`, `pause` | | put a lifted stack back, then close |

The game is paused while the screen is open. It uses the `PAUSED` flow state, so a pause menu should open on the `pause` action and not whenever the state changes.

## Tuning

`content/tuning/items.json`

| Value | Meaning |
| --- | --- |
| `backpack.columns`, `backpack.rows` | starting size. Grow it with `inventory.backpack.resize`. |
| `hotbar_slots` | hotbar size. Actions exist for four. |
| `container.columns`, `container.rows` | size of a container that does not set its own |
| `drop_scatter_m` | how far dropped items land from the feet |

## Debug

`give <item> [count]`, `equip <item>`, `items`, `inventory`, `inventory container` and `inventory clear`.
