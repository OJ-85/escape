# ART-04 · Rendered bodies

[PR #262](https://github.com/OJ-85/escape/pull/262) adds a [standalone renderer and inspection strips](../../features/art_render.md). One CPU-only command bakes the worker's walk and blow. The same camera handles three moving prop fixtures. Rebuilding the blow alone left all 132 files byte-identical. The standard-library validator verified 79 assets and clip records and detected changes to a normal map and a socket.

No Blender dependency in setup or CI. The development models stay in build output. Runtime integration follows in ART-05 and the character designs go to Olli at ART-07.
