import unittest

from pack import audit


class PackTest(unittest.TestCase):
    def test_partial_pack_and_overruns(self) -> None:
        plan = [dict(scope="Current pack", rig="player", clip="start", mode="once", seconds="0.2", frames="6")]
        clip = dict(mode="once", seconds=0.2, frames=[{}] * 6)
        self.assertEqual(audit(plan, {}), [])
        self.assertEqual(audit(plan, {("player", "start"): clip}), [])
        self.assertIn("outside", audit(plan, {("player", "jog"): clip})[0])
        clip.update(seconds=0.3, frames=[{}])
        self.assertEqual(len(audit(plan, {("player", "start"): clip})), 2)


if __name__ == "__main__":
    unittest.main()
