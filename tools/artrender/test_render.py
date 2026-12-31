"""Opt-in headless integration tests. The CI validator never launches Blender."""

import hashlib
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
VALIDATOR = HERE.parent / "validate/check_art_render.py"


class RenderTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        temp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(temp.cleanup)
        cls.root = Path(temp.name)
        cls.bake()
        cls.bake("--model", "machine")

    @classmethod
    def bake(cls, *arguments: str) -> None:
        env = os.environ.copy()
        env.pop("DISPLAY", None)
        subprocess.run([HERE / "run.sh", "--out", cls.root, *arguments],
                       env=env, check=True, stdout=subprocess.DEVNULL)

    def verify(self, error: str = "") -> None:
        run = subprocess.run(["python3", "-S", VALIDATOR, self.root], capture_output=True, text=True)
        self.assertEqual(run.returncode, int(bool(error)), run.stderr)
        self.assertIn(error, run.stderr)

    def test_husk_coat(self) -> None:
        self.bake("--model", "husk", "--only", "attack")
        self.verify()
        rig = json.loads((self.root / "content/rigs/husk.json").read_text())
        self.assertEqual(set(rig["clips"][0]["frames"][0]), {"legs", "body", "head"})
        folder = self.root / "assets/generated/rendered/husk/attack"
        for suffix in ("", "_web"):
            regular = (folder / f"body{suffix}.png").read_bytes()
            coat = (folder / f"body_coat{suffix}.png").read_bytes()
            self.assertEqual(regular[16:24], coat[16:24])
            self.assertNotEqual(regular, coat)

    def test_isolated_rebuild(self) -> None:
        def hashes() -> dict:
            return {p: hashlib.sha256(p.read_bytes()).digest() for p in self.root.rglob("*") if p.is_file()}
        before = hashes()
        self.bake("--only", "attack_light")
        self.assertEqual(before, hashes())
        self.verify()

    def test_contacts_and_reach(self) -> None:
        rig = json.loads((self.root / "content/rigs/worker.json").read_text())
        clips = {c["name"]: c for c in rig["clips"]}
        walk = clips["walk"]
        poses = walk["sockets"]
        for i in range(len(poses) // 2):
            pos = poses[i]["foot_l"]
            self.assertAlmostEqual(pos[0] + i / len(poses) * walk["stride_m"], poses[0]["foot_l"][0], 3)
        blow = clips["attack_light"]
        reach = [s["hand_r"][0] for s in blow["sockets"]]
        peak = reach.index(max(reach)) / (len(reach) - 1)
        self.assertLess(abs(peak - blow["strike"]) * blow["seconds"], 0.05)

    def test_rejects_changed_normal_and_sockets(self) -> None:
        for path in ["assets/generated/rendered/worker/walk/legs_n.png", "content/rigs/worker.json"]:
            file = self.root / path
            original = file.read_bytes()
            try:
                if path.endswith(".png"):
                    file.write_bytes(original + b"bad")
                else:
                    rig = json.loads(original)
                    rig["clips"][0]["sockets"][0]["head"][0] += 1
                    file.write_text(json.dumps(rig))
                self.verify("SHA-256 mismatch")
            finally:
                file.write_bytes(original)


if __name__ == "__main__":
    unittest.main()
