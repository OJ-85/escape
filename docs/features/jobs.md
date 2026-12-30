# Repeatable jobs

Small repeatable jobs from five people. Each day a giver has three on offer, no two of the same sort, and a finished one can be had again after some days.

| Faction | Giver | Where |
| --- | --- | --- |
| Holdouts | Pruitt | Millrace |
| Holdouts | Osei | Brennock |
| Ferrymen | Tam | The Stacks |
| Choir | Sister Wick | Coldwater Valley |
| Authority | Amsel | The Buffer |

## Templates

A file in `content/jobs/` stands for one giver and holds a `board`, which is what the giver says, and templates. A template and one of its `targets` make one quest. `{name}` in its words stands for the target. The `offer` belongs to the target: every job is asked for in words of its own, in the voice of the giver, because the same sentence with another place in it sounds like a machine.

| `kind` | The player has to | A target needs |
| --- | --- | --- |
| `bring` | hand over items | `item`, `count` |
| `clear` | kill a pack that has moved into a place | `location`, `enemy`, `count` |
| `handle` | use a thing in a place | `location`, `cell` |
| `hunt` | kill some of a kind, anywhere | `enemy`, `count` |
| `scout` | go to a place | `location` |

`rewards` are paid each time. A target can have `rewards` of its own, which it pays instead. `first_reward` names one item that is given on top, once in a run, for the first job of the template. `check_jobs.py` holds what each kind of job should pay in each part of the state, and refuses rewards that stray more than 25 % from it.

After every change run `python3 tools/jobs/expand.py`. It writes `content/quests/jobs/`, `content/dialogue/jobs/` and `content/text/jobs.csv`. Do not edit those by hand: `check_jobs.py` compares them.

The objective types `clear_out` and `handle` and the condition `job_offered` can be used by any quest or conversation.

## Why a job cannot get stuck

- A target whose place is not part of the run is never offered. Give each kind of job at least one target in a place that every run has, so that there are always three on offer. A unit test checks both with twelve seeds.
- The pack of a `clear` job comes when the player is there. Whoever is lost on the way is replaced.
- No job names a place that can be a hideout, which is the player's own home, or the place where the giver stands. A unit test checks both.
- What is hunted must be among the night spawns, so that more of them come.
- Jobs have no time limit, and the givers cannot be killed.

`tests/scenario/jobs/` takes every job in its region, does it, is paid, and checks that it can be taken again.
