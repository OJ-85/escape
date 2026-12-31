# What the player holds

![Sixteen moments in the player sandbox](../../tools/artrender/player/hands.jpg)

Read the rows from left to right.

* Bandage, adrenaline shot, canned food and water.
* Blueprint, lockpick, hammer and wrench.
* Crowbar, radio, fuel and searching a container.
* Cough, turning and both directions of the fall.

The player sandbox uses the item and interaction events for these pictures. The last two pictures exercise the directional reaction directly. The first fall was in the proof. [falls.py](../../tools/artrender/player/falls.py) uses the same model for the second. Run it in the [renderer environment](art_render.md), then run `python3 tools/artrender/player/hands.py` for the puppet tracks. Keep both versions of the falls so the survivor outfit can use them too.

## Timing

A held interaction lasts while the interactor reports progress. Losing the target, breaking a lockpick attempt or stopping work drops the tool. A queue in the player's hands shows the main material of its first recipe, including a change to the next job. A stationary bench must also be in reach and have power if required. The player can leave it running. The bed controls lying down and getting up. One hour of accelerated sleep is the time to settle.

Picking up an item or taking medicine is instantaneous in the inventory. The gesture follows the event and leaves control with the player. A newly drawn weapon takes precedence over reaching down. Starting a swing puts the weapon back on its socket before the blow. The fracture gait spends five eighths of each step on the sound leg. The cough starts with the sound in den air. The boat uses the steering pose while the player is at the helm.

## Checks and limits

Both falls are in the [approved pack](../art/proof_scope.csv). The 29 other movements use the puppet. The door kick, warming hands, knockdown and rise are available for the wave review. There is no separate gameplay action for these four. The helicopter flight uses its own view.

The motion sandbox samples each puppet track at 32 intervals. That gives a rate warning for 16 long tracks, including the five-second sleep loop. The engine interpolates the samples at draw time. The [unit test](../../tests/unit/player/test_hand_work.gd) steps through those tracks at 60 Hz and checks for half-second freezes. The limp showed less than a millimetre of planted foot drift in the strip audit. A change between rendered and puppet clothes is still visible. Small tools and supplies reuse their existing inventory pictures.

The [scenarios](../../tests/scenario/player/test_hand_work.gd) exercise a real bandage interrupted by an axe swing, fracture and treatment, coughing, letting go, losing the target and pausing and removing work.
