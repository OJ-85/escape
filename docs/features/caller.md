# The Caller

An infected of Coldwater Valley that lies in wait and calls for help in a borrowed voice. It builds on the ambushers in [infected_types.md](infected_types.md).

## Out of doors

- Placed with `S spawn enemy=enemy.caller state=dormant`. It stands still, ignores noises and is seen only where light falls on it.
- While the player is within `lure_reach_m` and does not see it, it says its sentence as a subtitle, and a ripple shows where from.
- Each Caller knows **one sentence** and never says another. `CallerBehaviour.line_for()` picks it from the save ID.
- Whoever comes within `ambush_reach_m` in plain line is pounced on after `special_windup_s`. A dodge avoids it and a stagger ends it.

## The false knock

The night event `night_event.caller_knock` (`CallerKnock`) brings somebody to a door of the hideout: with the chance `caller_share` a Caller, otherwise a survivor. The player can find out which:

| Way | Person | Caller |
| --- | --- | --- |
| Words | something new each time | always the same sentence |
| Listening: hold `interact` a step inside the door | out of breath | nothing breathes |
| Looking out of a window with a light | nobody is drawn | it stands there |

Opening to a survivor gives a gift. A Caller springs at whoever stands in the doorway. After `knocks` knocks both leave, and the Caller lies in wait nearby until morning. It opens doors that are not locked on its way, but never the one it knocks at.

## Tuning and debug

`content/enemies/caller.json` and `content/night_events/caller.json`. `director event caller_knock` starts the event at a claimed hideout, `infected spawn caller` puts one into the world.

All numbers are first guesses. No person has played against it or heard its voice.
