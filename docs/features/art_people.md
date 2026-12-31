# Survivor clothes

The church in Millrace has four different silhouettes. Look for Calloway's double satchel, Dunn's radio tools, Haddad's headscarf and medical bag, and Pruitt's tied apron. Marsh wears a grey shirt and keys at the school. Teo keeps the blue jacket and dark gloves. Neither age nor build changes the reach of a hand. Kit's smaller shoulders and narrower sleeves and trousers fit the same joints.

## Comparison

Each group shows standing, walking on the diagonal and standing at game scale. Read the upper group left to right as Haddad, Dunn, Alvarado, Teo, Amsel and Pruitt. The lower group shows Garrick, Sayre, the teacher, Calloway, Kit and Abelard.

![Previous clothing in Godot](../../tools/artrender/people/oldday.jpg)

![The same people after fitting](../../tools/artrender/people/newday.jpg)

[Before at night](../../tools/artrender/people/oldnight.jpg) · [After at night](../../tools/artrender/people/newnight.jpg)

The next sheet shows Imani, Raman, Hollis, Tran, Osei and Rusk, then the angler, Tobin, Lorne, Marsh, Sadler and Okafor. Look for the braid on Raman, stripes on the hard hat, the broad straw brim and the contractor's rolled cuffs. At game scale the colour blocks, packs and hats read first. Small details like keys are clearest when enlarged.

![Further cuts and variations](../../tools/artrender/people/otherday.jpg)

[The same figures at night](../../tools/artrender/people/othernight.jpg)

## How to reproduce it

The twelve base cuts are nurse, mechanic, runner, custodian, clerk, parish volunteer, farmer, office worker, teacher, traveller, teenager and elder. Ten variations change the head, surfaces and trim. The traveller retains the five survivor IDs. This replaces the matching artgen registrations. The bags are part of the torso and leave the separate player pack hidden.

With the renderer environment installed, run from the project root.

```sh
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tools/artrender/people/clothes.py
make import validate
make unit FEATURE=art
python3 tools/validate/check_region_art.py
python3 tools/validate/check_art_people.py
```

Each outfit is modelled in five columns of a single orthographic Cycles exposure. Trim around the original pivots at 128 pixels per metre. Reject clipping. The material uses the existing UV grain, surface normal and shine passes. The 110 pieces and their maps and materials total 823,984 bytes before Godot import. The web export grew by 1.10 MB to 12.12 MB above the original baseline. The 30-clip pack is unchanged.

The runtime checks load the outfits and walk in them. The map check groups named spawn markers by location and rejects repeated outfits even if the colours differ. It covers the 13 locations with registered residents. Parties formed during play can bring two people wearing the same cut together. The 66 changed NPC definitions differ only in look and tint. The dedicated companion and regional bodies belong to ART-68.
