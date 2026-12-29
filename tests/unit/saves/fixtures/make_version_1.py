"""Wrote version_1.save. The save is a record of the old layout, so never write it again."""
import hashlib
import json
import sys

content = json.dumps({
    "version": 1,
    "sections": {
        "clock": {"minutes": 2940.0},
        "rng": {"seed": "77", "streams": {}},
    },
    "records": {"fixture.lamp": {"state": {"lit": True}}},
    "destroyed": ["fixture.taken"],
})
facts = {"day": 3, "hour": 7.0, "seed": "77", "playtime_seconds": 0.0, "saved_at": 1798531200.0}
header = json.dumps({"sha256": hashlib.sha256(content.encode()).hexdigest(), "facts": facts})
with open(sys.argv[1], "w", encoding="utf-8", newline="\n") as file:
    file.write(header + "\n" + content + "\n")
