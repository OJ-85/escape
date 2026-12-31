"""Small analytic motion tracks, in metres."""

import unittest
from pathlib import Path

from measure import audit, bindings, measure, slip


def clip(xs, *, loop=False, strike=0):
    return dict(poses=[{"hand_l": [x, 0]} for x in xs], seconds=0.1, fps=24,
                stride=0, strike=strike, loop=loop)


class MotionTests(unittest.TestCase):
    def test_contact_over_wrap(self):
        points = [{"foot_l": [x, 0, 0, z]} for x, z in
                  [(0, 0), (-0.25, 0), (0, 0.1), (0.25, 0)]]
        self.assertEqual(slip(points, 1), 0)
        points[-1]["foot_l"][0] += 0.02
        points[1]["foot_l"][0] -= 0.02
        self.assertAlmostEqual(slip(points, 1), 0.04)
        self.assertIsNone(slip(points, 0))

    def test_legacy_contacts(self):
        poses = [{"foot_r": [x, 0]} for x in [0.2, 0.1, 0, 0.1]]
        self.assertAlmostEqual(slip(poses, 1), 0.3)

    def test_rate_and_loop(self):
        row = clip([0, 1, 2], loop=True)
        row["fps"] = 12
        self.assertEqual(measure("idle", row)["flags"], ["loop"])
        self.assertEqual(measure("walk", row)["flags"], ["loop", "rate"])

    def test_strike_and_cut(self):
        rows = audit({"hit": clip([0, 1, 2, 3], strike=0.25),
                      "ready": clip([3, 3, 3, 3])}, {})["clips"]
        self.assertEqual(rows["hit"]["flags"], ["strike"])
        self.assertFalse(rows["hit"]["to"]["ready"]["pop"])
        self.assertTrue(rows["hit"]["to"]["ready"]["interrupt_pop"])
        self.assertTrue(rows["ready"]["to"]["hit"]["pop"])

    def test_borrowing(self):
        root = Path(__file__).resolve().parents[3]
        for move, played in bindings(root, "player").items():
            self.assertNotEqual(move, played)
        self.assertEqual(bindings(root, "husk"), {})


if __name__ == "__main__":
    unittest.main()
