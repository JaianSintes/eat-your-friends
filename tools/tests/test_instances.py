import unittest
from unittest import mock

import instances
from lib import common

READY = "[scene] lobby\n[net] players=5\n[scene] match\n"


class Instances(unittest.TestCase):
    def command(self, index: int, headless: bool = True) -> list[str]:
        with mock.patch.object(common, "godot", return_value="godot"):
            return instances.game_command(index, 5000, instances.Plan(5, headless, starts=False))

    def test_only_the_first_one_is_the_host(self) -> None:
        self.assertIn("--local=host", self.command(0))
        self.assertIn("--local=join", self.command(1))

    def test_steam_is_never_started(self) -> None:
        for index in range(instances.MAX_INSTANCES):
            command = self.command(index, headless=False)
            self.assertGreater(command.index("--no-steam"), command.index("--"))

    def test_the_last_count_is_the_one_that_matters(self) -> None:
        self.assertEqual(instances.last_count("[net] players=4\n[net] players=5\n[net] players=3\n"), 3)
        self.assertEqual(instances.last_count("nothing"), 0)

    def test_a_missing_player_is_a_problem(self) -> None:
        self.assertEqual(instances.find_problems("host", READY, 5, "match"), [])
        self.assertEqual(len(instances.find_problems("host", READY.replace("5", "4"), 5, "match")), 1)

    def test_staying_in_the_lobby_is_a_problem(self) -> None:
        output = READY.replace("[scene] match\n", "")
        self.assertEqual(len(instances.find_problems("host", output, 5, "match")), 1)
        self.assertEqual(instances.find_problems("host", output, 5, "lobby"), [])

    def test_only_the_host_starts_the_match(self) -> None:
        with mock.patch.object(common, "godot", return_value="godot"):
            self.assertIn("--local-start=5", instances.game_command(0, 5000, instances.Plan(5)))
            self.assertNotIn("--local-start=5", instances.game_command(1, 5000, instances.Plan(5)))
        self.assertNotIn("--local-start", " ".join(self.command(0)))

    def test_an_engine_error_is_a_problem(self) -> None:
        output = READY + "ERROR: something\n"
        self.assertEqual(len(instances.find_problems("host", output, 5, "match")), 1)

    def test_who_misses_something_in_the_tour_is_a_problem(self) -> None:
        zones = [f"TOUR_ZONE {zone}\n" for zone in instances.ZONES]
        output = "".join(zones) + "TOUR_BELL\n"
        self.assertEqual(instances.judge_tour("client2", output), [])
        for line, missing in ((zones[1], "storage"), ("TOUR_BELL\n", "the test bell")):
            problems = instances.judge_tour("client2", output.replace(line, ""))
            self.assertEqual(problems, [f"client2: did not finish the tour, without {missing}"])

    def test_the_tour_goes_both_ways(self) -> None:
        plan = instances.Plan(5, measure=9, tour=True)
        with mock.patch.object(common, "godot", return_value="godot"):
            routes = [instances.game_command(index, 5000, plan) for index in range(2)]
        self.assertIn("--local-tour=forward", routes[0])
        self.assertIn("--local-tour=back", routes[1])
        self.assertNotIn("--local-walk", routes[0])

    def test_only_the_tour_has_no_chef(self) -> None:
        with mock.patch.object(common, "godot", return_value="godot"):
            for tour in (True, False):
                command = instances.game_command(0, 5000, instances.Plan(5, measure=9, tour=tour))
                self.assertEqual("--local-no-chef" in command, tour)

    def test_a_report_with_cuts_or_corrections_is_a_problem(self) -> None:
        output = 'MOVE_RESULT {"starved_percent":0.2,"corrections":0}\n'
        self.assertEqual(instances.judge_report("host", instances.parse_report(output)), [])
        for change in ('"starved_percent":9.0', '"corrections":3'):
            name = change.partition(":")[0]
            worse = instances.re.sub(rf"{name}:[\d.]+", change, output)
            self.assertEqual(len(instances.judge_report("host", instances.parse_report(worse))), 1)
        self.assertEqual(len(instances.judge_report("host", instances.parse_report(""))), 1)
