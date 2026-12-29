"""Checks conversations: dead ends, nodes never reached, unknown IDs and topics nobody offers."""

import sys
from pathlib import Path

from check_quests import ROOT, Story, graph_problems, run_tests


def is_open(part: dict) -> bool:
    """Whether a way or an answer is always there."""
    return not part.get("when") and not part.get("once")


def check_conversation(story: Story, conversation: dict) -> None:
    where = conversation["id"]
    mode = conversation.get("mode", "talk")
    story.check_rules(f"{where} when", "condition", conversation.get("when", []))
    if (mode == "topic") != ("topic_key" in conversation):
        story.error(where, "a topic, and only a topic, needs a topic_key")
    ids = [node["id"] for node in conversation["nodes"]]
    if len(set(ids)) < len(ids) or "end" in ids:
        story.error(where, "node IDs must differ, and none may be 'end'")
        return
    check_ways(story, f"{where} start", conversation["start"])
    for target in sorted({way["to"] for way in conversation["start"]} - set(ids)):
        story.error(where, f"it starts at the unknown node '{target}'")
    ways: dict[str, set[str]] = {}
    for node in conversation["nodes"]:
        at = f"{where} node {node['id']}"
        check_node(story, at, node, mode)
        parts = [*node.get("choices", []), *node.get("next", [])]
        ways[node["id"]] = {part["to"] for part in parts}
    for problem in graph_problems(ways, {way["to"] for way in conversation["start"]}, "node"):
        story.error(where, problem)


def check_node(story: Story, at: str, node: dict, mode: str) -> None:
    story.check_rules(at, "effect", node.get("effects", []))
    for line in node.get("lines", []):
        story.check_rules(at, "condition", line.get("when", []))
    choices = node.get("choices", [])
    for choice in choices:
        story.check_rules(at, "condition", choice.get("when", []))
        story.check_rules(at, "effect", choice.get("effects", []))
    if mode == "radio" and (choices or node.get("topics")):
        story.error(at, "nobody can answer a radio message")
    if "next" in node:
        check_ways(story, at, node["next"])
    elif not any(is_open(choice) for choice in choices):
        story.error(at, "is a dead end: it needs 'next', or an answer that is always there")


def check_ways(story: Story, at: str, ways: list[dict]) -> None:
    for way in ways:
        story.check_rules(at, "condition", way.get("when", []))
    if not ways or not is_open(ways[-1]):
        story.error(at, "the last way must have no conditions, so there always is one")


def check_topics(story: Story) -> None:
    offering = {
        conversation["npc"]
        for conversation in story.defs("dialogue").values()
        if any(node.get("topics") for node in conversation["nodes"])
    }
    for conversation in story.defs("dialogue").values():
        if conversation.get("mode") == "topic" and conversation["npc"] not in offering:
            story.error(conversation["id"], f"no conversation of {conversation['npc']} has topics")


def problems_in(root: Path) -> list[str]:
    story = Story(root)
    for conversation in story.defs("dialogue").values():
        check_conversation(story, conversation)
    check_topics(story)
    return story.problems


def main() -> int:
    problems = problems_in(ROOT)
    for problem in problems:
        print(f"ERROR: {problem}")
    print(f"Conversations: {len(problems)} problems")
    return 1 if run_tests("dialogue") or problems else 0


if __name__ == "__main__":
    sys.exit(main())
