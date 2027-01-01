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
