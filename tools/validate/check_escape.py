"""Checks escape routes and endings: rules, requirements, the quest of the last step and flags."""

import sys

from check_quests import ROOT, Story, read_story, run_tests


def check_route(story: Story, route: dict) -> None:
    where = route["id"]
    for field in ("known_when", "closed_when"):
        story.check_rules(f"{where} {field}", "condition", route.get(field, []))
    seen: set[str] = set()
    for need in route["requirements"]:
        at = f"{where} requirement {need['id']}"
        if need["id"] in seen:
            story.error(at, "the ID is used twice")
        seen.add(need["id"])
        if ("item" in need) == ("when" in need):
            story.error(at, "it needs either 'item' or 'when'")
        if "count" in need and "item" not in need:
            story.error(at, "only an item has a 'count'")
        story.check_rules(at, "condition", need.get("when", []))
    if story.defs("endings").get(route["ending"], {}).get("role") == "epilogue":
        story.error(where, "it leads to an epilogue instead of an ending")
    check_finale(story, route)


def check_finale(story: Story, route: dict) -> None:
    """The board only sets the state `underway`. The quest has to start itself on it, every time."""
    quest = story.defs("quests").get(route["finale"])
    if quest is None:
        story.error(route["id"], f"unknown finale '{route['finale']}'")
        return
    start = {"if": "route", "route": route["id"], "state": "underway"}
    if not quest.get("auto_start") or start not in quest.get("requires", []):
        story.error(quest["id"], f"needs auto_start, and {start} in 'requires'")
    if quest.get("repeat_after_hours") != 0:
        story.error(quest["id"], "needs repeat_after_hours 0, or a failed escape cannot be tried again")


def check_ending(story: Story, ending: dict) -> None:
    where = ending["id"]
    if ending.get("role") != "epilogue" and "title_key" not in ending:
        story.error(where, "an ending needs a title_key")
    for slide in ending["slides"]:
        story.check_rules(f"{where} {slide['text_key']}", "condition", slide.get("when", []))


def check_flags(story: Story) -> None:
    for flag, where in story.flags_read.items():
        if flag not in story.flags_set and flag not in story.code:
            story.error(where, f"nothing ever sets the flag '{flag}'")


def read_escape(root: object) -> Story:
    story = read_story(root)
    for conversation in story.defs("dialogue").values():
        for node in conversation.get("nodes", []):
            for part in [node, *node.get("choices", [])]:
                story.check_rules(conversation["id"], "effect", part.get("effects", []))
    # Mistakes and flags in quests and conversations are reported by their own checks.
    story.problems.clear()
    story.flags_read.clear()
    for route in story.defs("routes").values():
        check_route(story, route)
    finales = [route["finale"] for route in story.defs("routes").values()]
    for finale in sorted({name for name in finales if finales.count(name) > 1}):
        story.error(finale, "is the finale of more than one route")
    for ending in story.defs("endings").values():
        check_ending(story, ending)
    check_flags(story)
    return story


def main() -> int:
    story = read_escape(ROOT)
    for problem in story.problems:
        print(f"ERROR: {problem}")
    counts = f"{len(story.defs('routes'))} routes, {len(story.defs('endings'))} endings"
    print(f"Escape: {counts}, {len(story.problems)} problems")
    return 1 if run_tests("escape") or story.problems else 0


if __name__ == "__main__":
    sys.exit(main())
