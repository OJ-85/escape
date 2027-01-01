# Pictures for the borrowed slots

![The same 99 slots in Godot before and after the change](../../tools/artpaint/own.jpg)

Read across each grid in [ART-53 order](../art/assets.csv), with the bladesmith's blueprint inserted between armour and crossbow. These are the game's 56-pixel slots with 40 pixels for the picture. The upper grid uses the pictures from ART-52. The lower one has 98 new [paintings](../../tools/artpaint/recipes/art_53.json).

The ten plans keep the worn blue roll. The bladesmith's original gear has finer lines than the new chalk marks. The electrician gets a plug and lightning, the gunsmith a ring sight and the medic a case. At this size the two pairs of binoculars needed different views. The birder's show the lenses, the gunner's the notched rims. The railway lantern uses faded rose glass to leave bright red for damage.

## Demo boundary

The demo previously included 67 finds from Brennock, the Buffer, Coldwater and the Stacks. The cutter now recognises each region's finds file and keeps only named pictures from the shared `icon.own` folder. Act one names the ledger, orders and tape, so all three stay. The full game has 211 inventory pictures. The demo has 132, including 28 from this set.

Run `python3 tools/validate/check_art_icons.py` to check for identical files and exercise the demo cutter against a temporary manifest. The comparison above checks appearance. It does not measure recognition time with players.
