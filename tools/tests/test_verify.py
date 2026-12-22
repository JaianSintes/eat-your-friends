import unittest

import verify

STARTUP = "ERROR: Remote Debugger: Unable to connect to host '127.0.0.1:0'.\n"
SCAN = f"{verify.TESTS_START} in: res://tests\n"


class ErrorsDuringTests(unittest.TestCase):
    def test_the_debug_options_are_not_a_problem(self) -> None:
        self.assertEqual(verify.errors_during_tests(f"{STARTUP}{SCAN}PASSED\n"), [])

    def test_an_error_during_a_test_is_a_problem(self) -> None:
        output = f"{STARTUP}{SCAN}ERROR: something\nPASSED\n"
        self.assertEqual(verify.errors_during_tests(output), ["ERROR: something"])

    def test_without_the_start_everything_counts(self) -> None:
        self.assertEqual(len(verify.errors_during_tests(STARTUP)), 1)
