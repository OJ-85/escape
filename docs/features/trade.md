# Trade

Barter with people who keep a stock. There is no currency: both sides put things on the table until the trader agrees. Try it with `make run ARGS="--sandbox=trade"`.

## Adding a trader

`content/traders/<folder>/<name>.json`, beside a person in `content/npcs/`:

```json
[{"id": "trader.osei", "npc": "npc.osei", "restock_hours": 48,
  "wants": [{"item": "item.suppressant", "factor": 1.4}, {"tag": "food", "factor": 1.3}, {"item": "item.bottle", "factor": 0}],
  "stock": [
    {"item": "item.bandage", "min": 2, "max": 4},
    {"item": "item.shotgun", "chance": 0.5, "condition": [0.7, 1.0], "standing": "allied"}
  ]}]
```

- `stock` is drawn like [loot](loot.md), with the same fields and without tiers. `standing` is for goods that only come for a player whom their faction likes that much on the day of the delivery.
- `wants` names an `item`, a `category` or a `tag`, and what they pay for it. The first that fits counts, and 0 means they do not take it. Everything else counts 1.

A conversation opens the trade with the effect `{"do": "trade", "trader": "trader.osei"}`, once it is over. The condition `can_trade` says whether they would. `content/dialogue/samples/hollis.json` is a complete example. In code, `TradeStage.current(tree).open(id)`.

## Rules

- **Worth** is the `value` of the item. Wear lowers it, and mods and loaded rounds add to it.
- **They ask** more than that, times the price factors of the standing with their faction and of the player's Viral Load. **They give** less than that, times how much they want it, and never more than they would ask. No change is given.
- **A deal** moves everything or nothing. Things stay where they are until then, so leaving loses nothing. What is worn cannot be offered, and quest items are not for sale.
- **Deliveries** come at fixed times and replace the whole stock, also what the player sold. The same run always brings the same goods.
- **Refusals:** a hostile faction, a dead trader, and a player so infected that `ViralLoad.is_trade_refused()` says so.
- The stock is saved, but not a deal that is still open.

## Parts

| Part | Job |
| --- | --- |
| `TraderDef` | A trader from the content |
| `TradePrices` | `worth`, `ask` and `bid` of a stack, in whole points |
| `TradeDesk` | World system: `stock_of(id)`, `refusal(id, player)`, `begin(id, player)`. Saved as the section `trade`. |
| `TradeDeal` | What is on the table: `add`, `asked`, `offered`, `problem`, `close` |
| `TradeStage`, `TradeScreen` | Open the screen and pause the game. On the screen, `ui_accept` or a click adds one, and `interact` or a right click adds the whole stack or takes it back. |

## Tuning

`content/tuning/trade.json`

| Value | Meaning |
| --- | --- |
| `ask`, `bid` | factors on the worth when they sell and when they buy. A test fails if one trader could pay more than another asks a friend. |
| `broken_value` | what is left of the worth of a broken weapon |
| `points_per_value` | points for one of `value`, so that cheap things do not round to nothing |
| `restock_hours` | time between deliveries for a trader that does not set it |
| `stock` | size of the stock. It grows when the player sells more. |

## Debug

`stock` lists the traders and `stock <trader>` what one has. `trade <trader>` opens the screen from anywhere, as in `trade samples.hollis`.
