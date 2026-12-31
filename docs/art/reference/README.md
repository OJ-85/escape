# The Calder reference book

Use one sheet and an accepted neighbour from [the old sets](../../style/sheets/) for each new painting. Check it against the three street views below. Olli reviewed these designs with the [approved street proof](../../features/art_proof.md). See [Named people](people.md) for portrait and costume continuity.

| Day | Close | Night |
| --- | --- | --- |
| ![Day](../../../tests/golden/art/street_day.png) | ![Close](../../../tests/golden/art/street_close.png) | ![Night](../../../tests/golden/art/street_night.png) |

Look for the broken line along the kerb, small areas of bright paint against much larger areas of dirt, and the helmet that still reads across a dark street. Leave the light to the game. Keep the edges dark even on a light floor.

## Materials

![Eight material studies in reading order](materials.jpg)

Start at the [palette](../../../tools/artgen/artgen/palette.py) values below. The squares show wear at close range. Sample their grain inside the square, avoiding the join. Keep broad changes of value when reducing to game scale.

| Cell | Material | Base and secondary colours | What survives reduction |
| --- | --- | --- | --- |
| 1 | Rust | Rust #74452d, steel #73777a, dark steel #44484b | Dry broken rims around exposed metal |
| 2 | Wet asphalt | Asphalt #4b4c4d, tar #3f3e40, gravel #77726a | Patches of smooth shine broken by aggregate |
| 3 | Old paint | Paint #b3ab95, concrete #7d7a70 | Islands with a hard flaking edge |
| 4 | Cloth | Green #59614c, blue #4c5a66, linen #9c9582 | Doubled seams and a patch interrupt the weave |
| 5 | Skin | Skin #a87c5e, leather #4a3728 for deep creases | Warm creases at the joints |
| 6 | Bone growth | Bone #d6cfba, shade #9d9482, bruise #6b5a62 | Stepped outer lips, reserved for infection |
| 7 | Wood | Wood #7a5f45, dark #4d3b2c, pale #9a8162 | Grain bends around knots and splits at the ends |
| 8 | Glass | Glass #2f3a40, dark steel #44484b | Sparse scratches, move the reflection with the lamp |

## Turnarounds

Read across from the game camera to the front and right profile. Faces are left blank for casting. Only the first column sets the footprint. Work at 128 px/m facing right. Test the outline at 45 px before adding loose threads.

**Player, survivor, trooper.** Keep the player alone in ochre (#8f6238 coat, #c79a3e helmet). The loop of cable sits outside the pack. Separate the survivor's bun and turned cuffs from the trooper's uninterrupted helmet and square padded shoulders.

![Crew](crew.jpg)

**Husk, Sprinter, Den Mother.** Keep the reaching crescent, trailing narrow wedge and low mass on planted fists distinct. The Husk's check is brown brick. Reserve actual red for wounds. Increase the area of bone from the sprinter's broken collar to the mother's overlapping plates.

![Infected](infected.jpg)

**Scavenger, Ferryman, acolyte.** Follow the roll across the pack, the rope around the oilskin and the seam of wooden beads down the hood. Use dirty linen for beads so they stay below the value of infection.

![People by the river](river.jpg)

## Props

Read each row left to right. The examples share space for comparison. Take real sizes and pivots from [the inventory](../assets.csv). Use the car here for worn enamel and window shapes. Check the requested body colour separately for each car.

**Street** · car_sedan, dumpster, trash_bag

![Street](street.jpg)

**Home** · sofa, bathtub, table_kitchen

![Home](home.jpg)

**Public** · hospital_bed, pallet_boxes, shopping_cart

![Public](public.jpg)

**Millrace** · gravestone, pew, pump

![Millrace](millrace.jpg)

**Brennock** · skylight_broken, water_tank, market_stall

![Brennock](brennock.jpg)

**The Stacks** · cable_drum, container_blue, boat

![The Stacks](stacks.jpg)

**Coldwater** · tractor, log_pile, campfire

![Coldwater](coldwater.jpg)

**Buffer** · army_truck, barrier, ammo_crate

![Buffer](buffer.jpg)

## Production notes

Codex image generation, 2026-12-31. Six original paintings, six kept. Use the approved street views, existing silhouettes and prop sheets for colour, ageing and shape. Paint muted, worn gouache on neutral ground with a fine uneven ink edge and no lettering. Order the materials in a four by two grid, the three costume sets in three by three grids with the views above, and the two prop sets in four rows of three overhead objects each. Split each 1254 px prop sheet at y = 312, 623 and 933. Export all studies at full size as JPEG quality 95 with metadata stripped. These are reference sheets. Individual game pictures need their own transparent cuts, maps and recipes.
