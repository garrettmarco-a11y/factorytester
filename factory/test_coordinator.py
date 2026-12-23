import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from coordinator import Coordinator, LEASE_SECONDS


class Clock:
    def __init__(self):
        self.t = 1000.0

    def __call__(self):
        return self.t


class CoordinatorTest(unittest.TestCase):
    def setUp(self):
        self.clock = Clock()
        self.c = Coordinator(":memory:", now=self.clock)

    def test_code_order_runs_through_all_stages(self):
        oid = self.c.submit("code", "add a thing")
        self.assertIsNone(self.c.claim("verifier-1", "verifier"))
        self.assertEqual(self.c.claim("builder-1", "builder")["id"], oid)
        self.assertIsNone(self.c.claim("builder-2", "builder"))
        self.assertEqual(self.c.report(oid, "builder-1", "pass"), "queued")
        self.assertEqual(self.c.claim("verifier-1", "verifier")["id"], oid)
        self.assertEqual(self.c.report(oid, "verifier-1", "pass"), "queued")
        self.assertEqual(self.c.claim("integrator-1", "integrator")["id"], oid)
        self.assertEqual(self.c.report(oid, "integrator-1", "pass"), "done")

    def test_failure_goes_back_to_maker_and_third_failure_blocks(self):
        oid = self.c.submit("code", "x")
        for expected in ("queued", "queued", "blocked"):
            self.c.claim("builder-1", "builder")
            self.c.report(oid, "builder-1", "pass")
            self.c.claim("verifier-1", "verifier")
            self.assertEqual(self.c.report(oid, "verifier-1", "fail", "two faults"), expected)
        self.assertIsNone(self.c.claim("builder-1", "builder"))
        self.c.unblock(oid, "try again")
        self.assertEqual(self.c.claim("builder-1", "builder")["id"], oid)

    def test_crash_costs_no_attempt(self):
        oid = self.c.submit("code", "x")
        self.c.claim("builder-1", "builder")
        self.assertEqual(self.c.report(oid, "builder-1", "crash"), "queued")
        self.assertEqual(self.c.list()[0]["failures"], 0)

    def test_lost_lease_requeues_and_stops_old_worker(self):
        oid = self.c.submit("code", "x")
        self.c.claim("builder-1", "builder")
        self.clock.t += LEASE_SECONDS - 1
        self.assertTrue(self.c.heartbeat(oid, "builder-1"))
        self.clock.t += LEASE_SECONDS + 1
        self.assertFalse(self.c.heartbeat(oid, "builder-1"))
        self.assertEqual(self.c.claim("builder-2", "builder")["id"], oid)
        with self.assertRaises(RuntimeError):
            self.c.report(oid, "builder-1", "pass")

    def test_cancel(self):
        oid = self.c.submit("plan", "x")
        self.c.cancel(oid)
        self.assertIsNone(self.c.claim("planner-1", "planner"))


if __name__ == "__main__":
    unittest.main()
