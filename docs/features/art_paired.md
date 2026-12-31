# Takedowns and grips

The old rear attack borrowed the heavy swing. Here it is staged against the Husk at the same angles and phases as row six below.

![Previous heavy swing](../../tools/artrender/paired/before.jpg)

![Seven stages of each pair in Godot](../../tools/artrender/paired/live.jpg)

Read each row left to right. The reaching hand meets the torso during a takedown, the Crawler's hand meets the ankle, and a companion takes the player's hand. The first row stages a release with a surviving Crawler. During play a Crawler may also die or vanish as it lets go. Break free yields to another action.

A takedown samples both drawings at the same fraction of the existing timer, including the blade speed bonus. The sleeper pose is chosen before waking the victim. A roof drop previews a possible landing. Moving out of reach cancels that preview, and the original hit check still runs at landing. The Crawler follows its own bite timer. The rescue follows progress on the interact button, so letting go cancels both poses.

The shared drawing pass runs after both rigs. It eases the gap closed and splits the correction between them in world space. Collision bodies never move to match a pose. Clearing the pair redraws the current actions immediately. This can cut directly to a stagger or a death.

## Review

The tests use 24 headings, unequal scales and different facings at both ends of contact. The two sockets must agree to within 0.001 world units. The first and last approach offsets on a 29-frame blade kill at 1.25 m stay under 6 cm. This checks body displacement, not every joint on every interruption. A rate warning on the 32-sample rescue strip was checked at 60 Hz over the full two-second hold. The hand never stops for half a second.

Run `python3 tools/artrender/paired/tracks.py` to rebuild the 15 puppet movements. Run the art unit tests and the stealth and infected_types scenarios. They include an interrupted rescue, sleeper, moving roof target and a Crawler removed during a bite.

![Combined Cycles poses sampled in Godot](../../tools/artrender/paired/bake.jpg)

For the separate combined render, run the following from the root with the renderer environment installed.

```sh
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tools/artrender/paired/preview.py ../pairs
python3 tools/validate/check_art_render.py ../pairs
```

This stages both bodies in one exposure for 14 variations and 338 poses. These are plain models for checking contact. The approved 30-clip pack stays unchanged. Runtime outfits and held equipment come from the individual rigs.
