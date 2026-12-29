# Input actions

Read input only through these actions, never through keys or buttons. The test bot presses the same actions. New actions are a contract change.

| Action | Meaning | Keyboard and mouse | Gamepad |
| --- | --- | --- | --- |
| `move_left` | Move left | A | Left stick |
| `move_right` | Move right | D | Left stick |
| `move_up` | Move up | W | Left stick |
| `move_down` | Move down | S | Left stick |
| `aim_left` | Aim. With a mouse, aim follows the pointer. | - | Right stick |
| `aim_right` | Aim | - | Right stick |
| `aim_up` | Aim | - | Right stick |
| `aim_down` | Aim | - | Right stick |
| `sprint` | Sprint | Shift | L3 |
| `crouch` | Crouch | Ctrl | R3 |
| `traverse` | Vault, climb, jump, slide | Space | A |
| `dodge` | Dodge | Alt | B |
| `interact` | Use, pick up, take down | E | X |
| `attack_light` | Light attack. Fires an aimed gun, throws a readied throwable. | Left mouse | RT |
| `attack_heavy` | Heavy attack. Hold for a charged one. | T | RB |
| `block` | Block. Aims a gun or throwable. | Right mouse | LT |
| `shove` | Shove | Q | LB |
| `reload` | Reload. On a gamepad, interact reloads when there is nothing to use, so both always share one button. | R | X |
| `use_tool` | Use the equipped tool, such as the grapple line | V | Y |
| `torch` | Torch | F | D-pad up |
| `quick_heal` | Use the best healing item | H | D-pad down |
| `hotbar_next` | Next hotbar slot | Wheel down | D-pad right |
| `hotbar_previous` | Previous hotbar slot | Wheel up | D-pad left |
| `hotbar_1` | Hotbar slot 1 | 1 | - |
| `hotbar_2` | Hotbar slot 2 | 2 | - |
| `hotbar_3` | Hotbar slot 3 | 3 | - |
| `hotbar_4` | Hotbar slot 4 | 4 | - |
| `inventory` | Backpack | Tab | Back |
| `map` | Map. On a gamepad, a tab of the backpack. | M | - |
| `journal` | Journal. On a gamepad, a tab of the backpack. | J | - |
| `craft` | Crafting by hand. On a gamepad, a tab of the backpack. | C | - |
| `pause` | Pause | Esc | Start |
| `ui_tab_next` | Next tab in a menu | Page down | RB |
| `ui_tab_previous` | Previous tab in a menu | Page up | LB |
| `debug_console` | Console | ` or F1 | - |

Godot's built-in `ui_*` actions move focus, accept and cancel in menus. The engine gives `ui_accept` and `ui_cancel` no gamepad button, so `project.godot` adds A and B.

- Movement and aim are analogue. Read them with `Input.get_vector`, which also applies the dead zone.
- Aim comes from the right stick when it is outside the dead zone, otherwise from the mouse pointer if the mouse was used last.
- The pause and menu screens run while the tree is paused, so their nodes need `PROCESS_MODE_ALWAYS`.
