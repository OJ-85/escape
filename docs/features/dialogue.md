# Conversations

Conversations are data. The game pauses while one is open. Look at one with `make run ARGS="--sandbox=dialogue"`.

## Writing one

Add `content/dialogue/<folder>/<name>.json`, its text to your CSV, and run `python3 tools/validate/check_dialogue.py`.

```json
{
  "id": "dialogue.act1.osei", "npc": "npc.osei",
  "start": [{"when": [{"if": "flag", "flag": "osei.met"}], "to": "hub"}, {"to": "first"}],
  "nodes": [
    {"id": "first", "effects": [{"do": "set_flag", "flag": "osei.met"}],
     "lines": [{"text_key": "act1.osei.look", "narration": true}, {"text_key": "act1.osei.hello"}],
     "next": [{"to": "hub"}]},
    {"id": "hub", "topics": true, "lines": [{"text_key": "act1.osei.hub"}],
     "choices": [
       {"text_key": "act1.osei.ask", "to": "first", "once": true},
       {"text_key": "act1.osei.bye", "to": "end"}]}
  ]
}
```

- A node applies its `effects`, says its `lines`, then offers its `choices`. Without a usable choice it takes the first way in `next`. `end` ends the conversation.
- `when` on a start, line, choice or way uses the conditions in [quests.md](quests.md), and `effects` the effects there.
- A line is spoken by `npc`, unless it has a `speaker` or is `narration`.
- A choice with `once` is gone after it was chosen, for the rest of the run.
- Going back takes the choice that leads to `end` without effects. Without one the player has to answer.

### Who says what, when

| `mode` | Used |
| --- | --- |
| `talk` | when the player speaks with `npc`. Of all whose `when` is met, the highest `priority` opens. |
| `topic` | as the choice `topic_key` in every node of that character with `"topics": true`. It leads back there. |
| `radio` | plays by itself, see [npc.md](npc.md). No choices. |

So a quest never edits the conversation of a character that someone else owns. It adds a topic for its job, or a `talk` with a higher priority while something urgent is going on.

### What the check finds

Dead ends, circles without a way out, nodes that are never reached, unknown IDs, words and text keys, and topics of characters that have no node for them.

## In code

| Part | Does |
| --- | --- |
| `DialogueStage.current(tree).open(id, npc_id)` | opens a conversation, or lets it wait for the current one. The effect `talk` does the same. |
| `DialogueRunner` | walks through a conversation without a screen: `line`, `choices`, `advance()`, `choose(index)`, `is_over` |
| `StoryEvents.bus()` | `conversation_started`, `conversation_ended` and `npc_talked` |

## Settings, tuning and debug

The text size is that of the subtitles. `setting.accessibility.text_reveal` turns off the letter by letter appearance, whose speed is in `content/tuning/dialogue.json`. `talk` lists all conversations and `talk <id>` opens one.

Conversations tagged `sample` are for the sandboxes and tests.
