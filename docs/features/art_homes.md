# Household furniture

![Old above, painted below, at 32 pixels per metre](../../tools/artpaint/homes.jpg)

The [27 paintings](../../tools/artpaint/recipes/art_34.json) replace 18 household props and add nine choices. The first two rows repeat the original shapes in the old view. In the new view, follow a book from the unmade bed to the sofa and the reading chair in the first row. The second row pairs the patchwork quilt with blue upholstery, a ball of wool, fabric shears and a shelf full of rolls. The kitchen table can carry breakfast or the half-cut cloth. The player and three Millrace paintings sit below both sets for comparison.

## Placing a room

Use the following names under `sprite.world.` in a map legend. Pairs share their canvas size and centre. A bed has its pillow at the left, a sofa has its back at the top and the taps are at the right end of the bath.

| Prop | First row | Second row |
| --- | --- | --- |
| Bed | bed_reader | bed_sewing |
| Sofa | sofa | sofa_sewing |
| Chair | armchair | armchair_sewing |
| Table | table_kitchen | table_kitchen_sewing |
| Shelves | bookcase | bookcase_sewing |
| Bedside table | nightstand | nightstand_sewing |
| Basin | sink | sink_sewing |
| TV | television | television_broken |

The hideout still uses `sprite.world.bed` for ART-37. The objects on the furniture are part of the picture. They have no loot or interaction prompts. A map's container markers still determine what can be searched.

## Light

![Dusk, point lights and a desaturated capture](../../tools/artpaint/homes_light.jpg)

The top two rows use larger shapes to carry the distinction at a distance. The glasses and thimble on the bedside tables are details for closer views. The two rugs have shallow relief and low shine. The chipped bath, hob and broken television pick up the beam more strongly. The three reference pieces at the bottom are outside the lamp test.

## Millrace homes

![Both duplex units before and after placement, viewed at noon](../../tools/artpaint/duplex.jpg)

At 40 A the resident left a book open on the bed and another on the sofa. At 40 B there is fabric on the shelf, a patchwork quilt and a half-cut piece of cloth where the breakfast plate would be next door. The two rugs used to cover most of each sofa. Both now sit in the open floor space between the bed and sofa. The comparison uses the street layer at (17.5, 12.5) metres and zoom 1.

Alder Lane has two tables. Breakfast stays in the kitchen while the sewing work occupies the table by the chair in the next room. Birch Street pairs the two bedrooms with a broken television in the living room. Cedar Court has a worktable in the kitchen and yarn on the chair. Its blue rug moved one metre east to clear the sofa. Dogwood Drive keeps books in the locked study and the west bedroom, with a quilt in the east bedroom.

These five maps use all nine new choices. Only the three rugs moved. They have no physics. Every obstacle, search point, spawn and doorway remains in place.
