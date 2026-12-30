# Photographing Escape

ART-01 records the look of a build without changing the game or its golden screenshots.
On Linux x86_64, run `make setup`, then use a new directory for each set.

```sh
python3 tools/art/capture/capture.py take build/art-capture/before
# After changing the art and running make import
python3 tools/art/capture/capture.py take build/art-capture/after
python3 tools/art/capture/capture.py compare build/art-capture/before build/art-capture/after
```

Open `build/art-capture/compare.html` in a browser. Each pair links to the full pictures.
A set has its own `index.html`, PNGs, `photos.json` and engine log. Keep the whole directory
outside Git. To share the comparison, keep both folders beside the page or give `compare`
their new paths and use `-o path/to/report.html`.

## Reading the pictures

- The survey stands the player at five landmarks in each region. It shows noon, dusk
  (21.8 hours) and night (01:00 with the torch). The regions use seed 1, the usual sight,
  lighting and colour grade, clear weather, a still camera and no wandering infected.
  `PLACES` in `capture.gd` holds street cells measured from each landmark's top left.
- The body sheet lines up the rigs and human outfits, then shows larger views.
  Each prop page holds up to 24 sprites grouped by item in `docs/art/assets.csv`.
  Props fit their cells individually. Judge relative size in the world views.
- Inventory, conversation and menu use the same scenes and setup as their golden tests.
  The tool renders them again from the current checkout.
- Brightness is the average of 0.299 R + 0.587 G + 0.114 B over all pixels, on a scale
  of 0 to 255. Near black is the percentage below 16, the threshold of `check_senses.py`.

## Checking repeatability

Take two sets on the same machine and build, then add `--check` to `compare`.
It still writes the page and exits with status 1 if any PNG differs, appears or disappears.
Compare across graphics driver versions by eye. Each run uses Xvfb, software OpenGL,
a temporary save directory and 60 fixed steps per second. Only the last three frames
of each shot are drawn. A capture times out after ten minutes.

Run `make unit FEATURE=art_capture` for the measurement and coverage checks, and
`python3 -m unittest discover tools/art/capture` for the report checks.
