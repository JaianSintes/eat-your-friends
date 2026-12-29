import contextlib
import io
import sys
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
        for problems in (
            instances.find_problems("client2", output, 5, "match"),
            instances.engine_problems("client2", output),
        ):
            self.assertEqual(len(problems), 1)
            self.assertTrue(problems[0].startswith("client2: "))

    def test_who_misses_something_in_the_tour_is_a_problem(self) -> None:
        zones = [f"TOUR_ZONE {zone}\n" for zone in instances.ZONES]
        output = "".join(zones) + "TOUR_BELL\nTOUR_LOCKER\nTOUR_THROW salt\n"
        self.assertEqual(instances.judge_tour("client2", output), [])
        for line, missing in (
            (zones[1], "storage"),
            ("TOUR_BELL\n", "the test bell"),
            ("TOUR_LOCKER\n", "a locker"),
            ("TOUR_THROW salt\n", "a thrown object"),
        ):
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

    def test_the_whole_match_has_its_own_route(self) -> None:
        plan = instances.Plan(5, measure=9, whole_match=True)
        with mock.patch.object(common, "godot", return_value="godot"):
            for index in range(instances.MAX_INSTANCES):
                command = instances.game_command(index, 5000, plan)
                self.assertIn("--local-match", command)
                self.assertIn("--local-report=9", command)
                self.assertNotIn("--local-no-chef", command)

    def test_everybody_has_to_see_the_whole_match(self) -> None:
        seen = "".join(f"[net] x\nMATCH_EVENT {event} 7 1\n" for event in instances.MATCH_EVENTS)
        seen += 'MATCH_RESULT {"1":"banquet","7":"cooked"}\n'
        good = {"host": seen, "client1": seen, "client2": seen}
        self.assertEqual(instances.judge_match(good), [])
        for event in instances.MATCH_EVENTS:
            worse = seen.replace(f"MATCH_EVENT {event} 7 1\n", "")
            self.assertEqual(
                instances.judge_match(dict.fromkeys(good, worse)), [f"host: nothing was '{event}'"]
            )
        other = "client2: has not seen the same match as the host"
        for worse in ("", seen.replace("rescued 7", "rescued 8"), seen.replace("cooked", "escaped")):
            self.assertEqual(instances.judge_match(good | {"client2": worse}), [other])

    def test_a_match_without_the_victory_of_the_chef_is_a_problem(self) -> None:
        seen = "".join(f"MATCH_EVENT {event} 7 1\n" for event in instances.MATCH_EVENTS)
        problem = "host: the match did not end with the chef as 'banquet'"
        for result in ("", 'MATCH_RESULT {"1":"hungry"}\n'):
            self.assertEqual(instances.judge_match({"host": seen + result}), [problem])

    def test_the_tasks_have_their_own_route_and_draw(self) -> None:
        plan = instances.Plan(5, measure=9, tasks=True)
        seed = f"--local-seed={instances.TASKS_SEED}"
        with mock.patch.object(common, "godot", return_value="godot"):
            for index in range(instances.MAX_INSTANCES):
                command = instances.game_command(index, 5000, plan)
                self.assertIn("--local-tasks", command)
                self.assertNotIn("--local-no-chef", command)
                # Only the host draws.
                self.assertEqual(seed in command, index == 0)
            self.assertNotIn(seed, instances.game_command(0, 5000, instances.Plan(5, measure=9)))

    def test_the_draw_is_the_one_that_the_route_knows(self) -> None:
        route = (common.ROOT / "levels/dev/task_route.gd").read_text(encoding="utf-8")
        self.assertIn(f"const SEED: int = {instances.TASKS_SEED}\n", route)

    def test_everybody_has_to_see_the_tasks_and_the_escape(self) -> None:
        events, loses = instances.TASKS_EVENTS, instances.CHEF_LOSES
        seen = "".join(f"MATCH_EVENT {event} 7\n" for event in events)
        seen += 'MATCH_RESULT {"1":"hungry","7":"escaped"}\n'
        self.assertEqual(instances.judge_match({"host": seen, "client1": seen}, events, loses), [])
        for event in events:
            worse = {"host": seen.replace(f"MATCH_EVENT {event} 7\n", "")}
            problems = instances.judge_match(worse, events, loses)
            self.assertEqual(problems, [f"host: nothing was '{event}'"])
        worse = {"host": seen.replace("hungry", "banquet")}
        self.assertEqual(len(instances.judge_match(worse, events, loses)), 1)

    def test_the_abilities_have_their_own_route(self) -> None:
        plan = instances.Plan(5, measure=9, abilities=True)
        with mock.patch.object(common, "godot", return_value="godot"):
            for index in range(instances.MAX_INSTANCES):
                command = instances.game_command(index, 5000, plan)
                self.assertIn("--local-abilities", command)
                self.assertNotIn("--local-match", command)

    def test_every_ability_has_to_be_used(self) -> None:
        events = instances.ABILITIES_EVENTS
        seen = "[ability] 7 is pushed\n"
        seen += "".join(f"MATCH_EVENT {event} 7\n" for event in events)
        seen += 'MATCH_RESULT {"1":"banquet","7":"cooked"}\n'
        chef = seen + "SMELL_FOUND chef 4\n"
        wrong = seen + "SMELL_FOUND potato 4\n"
        self.assertEqual(instances.judge_abilities({"host": seen, "client1": chef}), [])
        for event in events:
            worse = chef.replace(f"MATCH_EVENT {event} 7\n", "")
            problems = instances.judge_abilities({"host": worse})
            self.assertEqual(problems, [f"host: nothing was '{event}'"])
        self.assertEqual(
            instances.judge_abilities({"host": chef.replace("is pushed", "")}),
            ["host: the dash has pushed nobody"],
        )
        # Nobody, too few, somebody who is not the chef, and more than one.
        for host, client in ((seen, seen), (seen, seen + "SMELL_FOUND chef 3\n"), (seen, wrong), (chef, chef)):
            problems = instances.judge_abilities({"host": host, "client1": client})
            self.assertEqual(len(problems), 1)
            self.assertIn("the smell has found", problems[0])

    def test_the_matches_in_a_row_start_from_the_lobby(self) -> None:
        plan = instances.Plan(5, measure=9, rounds=2)
        with mock.patch.object(common, "godot", return_value="godot"):
            for index in range(instances.MAX_INSTANCES):
                command = instances.game_command(index, 5000, plan)
                self.assertIn("--local-rounds=2", command)
                self.assertIn("--local-match", command)
                self.assertNotIn("--local-start=5", command)

    def test_each_match_in_a_row_is_judged(self) -> None:
        one = "ROUND 1 wanted steak got steak\n"
        one += "".join(f"MATCH_EVENT {event} 7 1\n" for event in instances.MATCH_EVENTS)
        one += 'MATCH_RESULT {"1":"banquet"}\n'
        one += 'MOVE_RESULT {"starved_percent":0.2,"corrections":0}\n'
        two = one.replace("ROUND 1", "ROUND 2")
        self.assertEqual(instances.judge_rounds({"host": "x\n" + one + two}, 2), [])
        self.assertEqual(
            instances.judge_rounds({"host": one}, 2), ["host: has played 1 matches, 2 expected"]
        )
        for old, new, problem in (
            ("got steak", "got chef", "host: is not what it had chosen"),
            ('"corrections":0', '"corrections":2', "host: 2 valid movements were corrected"),
            ("rescued", "x", "host: nothing was 'rescued'"),
            ("MOVE_RESULT", "x", "host: did not finish the measurement"),
        ):
            worse = {"host": one + two.replace(old, new)}
            self.assertEqual(instances.judge_rounds(worse, 2), [f"match 2: {problem}"])

    def test_a_route_without_enough_time_is_refused(self) -> None:
        routes = (["--tour"], ["--match"], ["--tasks"], ["--abilities"], ["--rounds", "2"])
        for route in routes:
            message = io.StringIO()
            arguments = ["instances.py", "5", *route, "--measure", "10"]
            with mock.patch.object(sys, "argv", arguments), contextlib.redirect_stderr(message):
                self.assertRaises(SystemExit, instances.main)
            self.assertIn("that route needs", message.getvalue())

    def test_a_report_with_cuts_or_corrections_is_a_problem(self) -> None:
        output = 'MOVE_RESULT {"starved_percent":0.2,"corrections":0}\n'
        self.assertEqual(instances.judge_report("host", instances.parse_report(output)), [])
        for change in ('"starved_percent":9.0', '"corrections":3'):
            name = change.partition(":")[0]
            worse = instances.re.sub(rf"{name}:[\d.]+", change, output)
            self.assertEqual(len(instances.judge_report("host", instances.parse_report(worse))), 1)
        self.assertEqual(len(instances.judge_report("host", instances.parse_report(""))), 1)
