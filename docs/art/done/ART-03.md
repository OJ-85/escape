# ART-03 · Painted pictures

[PR #260](https://github.com/OJ-85/escape/pull/260) adds the [importer, checks and lamp comparison](../../features/art_paint.md). Three props, one repeating ground and one icon were installed under their real IDs in a separate checkout. The four lamp positions agreed with the original sprites. Validation rejected changed bytes, a missing recipe and an opaque prop even with an updated hash.

The [asset contract](../../contracts/assets.md) has its own follow-up PR. The trial paintings remain outside the game until the proof.

[PR #292](https://github.com/OJ-85/escape/pull/292) adds [web scenery packing and size comparisons](../../features/art_paint.md#painted-scenery-in-the-browser) before ART-35. The export hook belongs in a separate change to the build scripts.
