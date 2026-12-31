# People at work

![Six samples of each movement on clothed residents in Godot](../../tools/artrender/human/residents_live.jpg)

The two columns show the 36 movements on the same joints that carry the clothing. The fishing row uses a smaller scale to show the line. Compare the [previous standing and walking poses](../../tools/artrender/people/newday.jpg).

## At home and in town

Eighty-seven NPC records now name an occupation. Eighteen also name a map marker. A resident faces the landmark on the same level. This gives a direction to work at the church, docks, terminal and relay without rerouting anybody. A missing marker leaves the person facing their usual direction. Characters use hand props where the map has no furniture. A sitting pose can still be on bare ground. Radio voices, the recorder and other stand-ins keep the default.

An unoccupied walker yields to navigation. A carrier or somebody pushing a cart steps on distance. The assigned work stops for a conversation, a hit or death. The regular sleep interval runs from 23:00 to 06:00. Guards, the wounded and people grieving or in danger have their own poses. A guest knocks on the sound cue. A companion on watch looks around. Resting companions sit or warm their hands in the evening, and a follower remains free to fight. The three companion traversal pictures use the existing climb, vault and zipline progress.

## Conversations

Only the drawing clock continues during a paused conversation. The player nods and listens, then gestures when the answers are visible. A seated speaker stays seated to talk. A hostile refusal ends with a shake of the head. Some workers beckon or wave on first focus. A successful delivery gives both figures one clock. It allows up to 420 ms for the step into interaction range to settle. Moving off, attacking or leaving reach cancels the drawing. Inventory and the quest have already advanced.

The script samples the shared human tracks on the player skeleton. The tests compare the target indices and watch both speakers through a real exchange. The player temporarily uses jointed artwork for dialogue and handovers. The return to rendered movement can show a change of costume detail. Activities never turn the player controller or move colliders.

## Reproduction and limits

Run `python3 tools/artrender/human/residents.py` to rebuild the puppet tracks. Run the human motion tool on any of the ART-23 names in clips.csv. Carry, push and climb measured under 0.01 mm of planted drift at the sampled speed. The strips closed with no seam warnings. Twenty-three rate flags on slow actions reflect the 32 sampling intervals in the strip. The human unit test samples all tracks at 60 Hz to catch half-second stalls.

![Separate motion review in Godot with the Ferryman model](../../tools/artrender/human/residents_bake.jpg)

With the renderer installed, use a fresh path outside the game.

```sh
PYTHONPATH=tools/artgen:tools/artrender .tools/artrender/bin/python tools/artrender/human/preview.py ../residents --residents --look ferryman
python3 tools/validate/check_art_render.py ../residents
```

The optional study contains 2,142 poses before equipment. All 36 movements stay on the puppets in the approved release. Browser startup measured 12.13 MB over the original baseline.
