import contextlib
import io
import json
import subprocess
import tempfile
import threading
import unittest
from pathlib import Path
from unittest import mock

import run_tests


class CliRunnerTests(unittest.TestCase):
    def test_run_godot_parses_result(self):
        record = {"suite": "controller", "tests": ["test_example"]}
        output = "game output\n" + run_tests.PREFIX + json.dumps(record) + "\n"
        completed = subprocess.CompletedProcess([], 0, stdout=output)
        with mock.patch.object(run_tests.subprocess, "run", return_value=completed) as run:
            actual, captured, problem = run_tests.run_godot("godot", "controller", "--list", 5)
        self.assertEqual(actual, record)
        self.assertEqual(captured, output)
        self.assertIsNone(problem)
        self.assertIn("--headless", run.call_args.args[0])
        self.assertNotEqual(run.call_args.kwargs["env"]["HOME"], str(Path.home()))

    def test_run_godot_reports_timeout_and_partial_output(self):
        timeout = subprocess.TimeoutExpired(["godot"], 5, output=b"partial")
        with mock.patch.object(run_tests.subprocess, "run", side_effect=timeout):
            record, output, problem = run_tests.run_godot("godot", "controller", "test_x", 5)
        self.assertIsNone(record)
        self.assertEqual(output, "partial")
        self.assertIn("Timed out", problem)

    def test_run_godot_rejects_bad_or_missing_results(self):
        for output in ("", run_tests.PREFIX + "not json\n",
                       run_tests.PREFIX + '{"suite": "view"}\n',
                       (run_tests.PREFIX + '{"suite": "controller"}\n') * 2):
            with self.subTest(output=output):
                completed = subprocess.CompletedProcess([], 0, stdout=output)
                with mock.patch.object(run_tests.subprocess, "run", return_value=completed):
                    record, _, problem = run_tests.run_godot("godot", "controller", "--list", 5)
                self.assertIsNone(record)
                self.assertIsNotNone(problem)

    def test_run_godot_reports_missing_executable(self):
        with mock.patch.object(run_tests.subprocess, "run", side_effect=FileNotFoundError("missing")):
            record, output, problem = run_tests.run_godot("missing", "view", "--list", 5)
        self.assertIsNone(record)
        self.assertEqual(output, "")
        self.assertIn("Could not start Godot", problem)

    def test_run_godot_accepts_view_record_and_passes_suite_argument(self):
        record = {"suite": "view", "tests": ["test_animation_completion"]}
        output = run_tests.PREFIX + json.dumps(record) + "\n"
        completed = subprocess.CompletedProcess([], 0, stdout=output)
        with mock.patch.object(run_tests.subprocess, "run", return_value=completed) as run:
            actual, _, problem = run_tests.run_godot("godot", "view", "--list", 5)
        self.assertEqual(actual, record)
        self.assertIsNone(problem)
        self.assertEqual(run.call_args.args[0][-2:], ["view", "--list"])

    def test_run_godot_rejects_nonzero_exit_even_with_result(self):
        output = run_tests.PREFIX + '{"suite": "controller", "tests": ["test_x"]}\n'
        completed = subprocess.CompletedProcess([], 1, stdout=output)
        with mock.patch.object(run_tests.subprocess, "run", return_value=completed):
            record, _, problem = run_tests.run_godot("godot", "controller", "--list", 5)
        self.assertIsNone(record)
        self.assertIn("exited with code 1", problem)

    def run_main(self, test_result, output="", test="test_example"):
        discovery = {"suite": "controller", "tests": ["test_example"]}
        result = {"suite": "controller", "result": test_result}
        with tempfile.TemporaryDirectory() as directory:
            with mock.patch.object(run_tests, "run_godot", side_effect=[
                (discovery, "", None), (result, output, None)
            ]), contextlib.redirect_stdout(io.StringIO()):
                code = run_tests.main(["--test", test, "--log-dir", directory])
            log = Path(directory, "controller-test_example.log").read_text()
        return code, log

    def test_clean_pass(self):
        result = {"test": "test_example", "passed": True, "error": "", "duration_ms": 10}
        code, log = self.run_main(result, "test output")
        self.assertEqual(code, 0)
        self.assertEqual(log, "test output")

    def test_assertion_failure_returns_nonzero(self):
        result = {"test": "test_example", "passed": False, "error": "failed", "duration_ms": 10}
        code, _ = self.run_main(result)
        self.assertEqual(code, 1)

    def test_engine_error_makes_passing_test_unsuccessful(self):
        result = {"test": "test_example", "passed": True, "error": "", "duration_ms": 10}
        for output in ("ERROR: Missing node\n", "SCRIPT ERROR: Invalid call\n"):
            with self.subTest(output=output):
                code, _ = self.run_main(result, output)
                self.assertEqual(code, 1)

    def test_expected_errors_are_limited_to_exact_test_and_counts(self):
        test = "test_replacement_filters_reject_unsupported_syntax"
        result = {"test": test, "passed": True, "error": "", "duration_ms": 1}
        expected = run_tests.EXPECTED_ERRORS[("controller", test)]
        output = "".join(error + "\n" for error in expected.elements())
        discovery = {"suite": "controller", "tests": [test]}
        record = {"suite": "controller", "result": result}

        def run(test_output):
            with mock.patch.object(run_tests, "run_godot", side_effect=[
                (discovery, "", None), (record, test_output, None)
            ]), contextlib.redirect_stdout(io.StringIO()):
                return run_tests.main(["--test", test])

        self.assertEqual(run(output), 0)
        self.assertEqual(run(output + "ERROR: Unexpected\n"), 1)
        self.assertEqual(run(output + next(iter(expected)) + "\n"), 1)
        self.assertEqual(run(output.replace(next(iter(expected)) + "\n", "", 1)), 1)
        other_result = {"test": "test_example", "passed": True, "error": "", "duration_ms": 1}
        self.assertEqual(self.run_main(other_result, output)[0], 1)

    def test_invalid_test_result_returns_nonzero(self):
        result = {"test": "test_example", "passed": "true", "error": "", "duration_ms": 10}
        code, _ = self.run_main(result)
        self.assertEqual(code, 1)

    def test_unknown_test_is_not_run(self):
        discovery = {"suite": "controller", "tests": ["test_example"]}
        with mock.patch.object(run_tests, "run_godot", return_value=(discovery, "", None)) as run:
            with contextlib.redirect_stdout(io.StringIO()):
                code = run_tests.main(["--test", "test_missing"])
        self.assertEqual(code, 1)
        self.assertEqual(run.call_count, 1)

    def test_suite_selection_and_exact_test_filter(self):
        test_names = {
            "controller": ["test_shared", "test_controller"],
            "view": ["test_shared", "test_view"],
        }
        cases = [
            ([], [("controller", "--list"), ("controller", "test_shared"),
                  ("controller", "test_controller")]),
            (["--suite", "view"], [("view", "--list"), ("view", "test_shared"),
                                   ("view", "test_view")]),
            (["--suite", "both"], [("controller", "--list"), ("controller", "test_shared"),
                                   ("controller", "test_controller"), ("view", "--list"),
                                   ("view", "test_shared"), ("view", "test_view")]),
            (["--suite", "view", "--test", "test_view"],
             [("view", "--list"), ("view", "test_view")]),
            (["--suite", "both", "--test", "test_view"],
             [("controller", "--list"), ("view", "--list"), ("view", "test_view")]),
            (["--suite", "both", "--test", "test_shared"],
             [("controller", "--list"), ("controller", "test_shared"),
              ("view", "--list"), ("view", "test_shared")]),
        ]

        def fake_run(_godot, suite, name, _timeout):
            if name == "--list":
                return {"suite": suite, "tests": test_names[suite]}, "", None
            return {"suite": suite, "result": {
                "test": name, "passed": True, "error": "", "duration_ms": 1
            }}, "", None

        for arguments, expected in cases:
            with self.subTest(arguments=arguments):
                with mock.patch.object(run_tests, "run_godot", side_effect=fake_run) as run:
                    with contextlib.redirect_stdout(io.StringIO()):
                        code = run_tests.main(arguments + ["--jobs", "1"])
                self.assertEqual(code, 0)
                self.assertEqual([(call.args[1], call.args[2]) for call in run.call_args_list],
                                 expected)

    def test_unknown_test_in_both_suites_fails_after_both_discoveries(self):
        def fake_run(_godot, suite, name, _timeout):
            self.assertEqual(name, "--list")
            return {"suite": suite, "tests": ["test_example"]}, "", None

        output = io.StringIO()
        with mock.patch.object(run_tests, "run_godot", side_effect=fake_run) as run:
            with contextlib.redirect_stdout(output):
                code = run_tests.main(["--suite", "both", "--test", "test_missing"])
        self.assertEqual(code, 1)
        self.assertEqual([call.args[1] for call in run.call_args_list], ["controller", "view"])
        self.assertIn("unknown test test_missing", output.getvalue())

    def test_both_continues_after_one_discovery_failure(self):
        def fake_run(_godot, suite, name, _timeout):
            if suite == "controller":
                return None, "", "Timed out"
            if name == "--list":
                return {"suite": suite, "tests": ["test_view"]}, "", None
            return {"suite": suite, "result": {
                "test": name, "passed": True, "error": "", "duration_ms": 1
            }}, "", None

        output = io.StringIO()
        with mock.patch.object(run_tests, "run_godot", side_effect=fake_run):
            with contextlib.redirect_stdout(output):
                code = run_tests.main(["--suite", "both", "--test", "test_view"])
        self.assertEqual(code, 1)
        self.assertIn("ERROR controller discovery: Timed out", output.getvalue())
        self.assertIn("ASSERTIONS PASS view/test_view", output.getvalue())
        self.assertNotIn("unknown test", output.getvalue())

    def test_discovery_failure_does_not_claim_test_is_unknown(self):
        def fake_run(_godot, suite, _name, _timeout):
            if suite == "controller":
                return None, "", "Timed out"
            return {"suite": suite, "tests": ["test_view"]}, "", None

        output = io.StringIO()
        with mock.patch.object(run_tests, "run_godot", side_effect=fake_run):
            with contextlib.redirect_stdout(output):
                code = run_tests.main(["--suite", "both", "--test", "test_missing"])
        self.assertEqual(code, 1)
        self.assertNotIn("unknown test", output.getvalue())

    def test_both_continues_after_controller_assertion_failure(self):
        def fake_run(_godot, suite, name, _timeout):
            if name == "--list":
                return {"suite": suite, "tests": ["test_shared"]}, "", None
            return {"suite": suite, "result": {
                "test": name, "passed": suite == "view", "error": "failed",
                "duration_ms": 1
            }}, "", None

        output = io.StringIO()
        with mock.patch.object(run_tests, "run_godot", side_effect=fake_run):
            with contextlib.redirect_stdout(output):
                code = run_tests.main(["--suite", "both", "--test", "test_shared"])
        self.assertEqual(code, 1)
        self.assertIn("ASSERTIONS FAIL controller/test_shared", output.getvalue())
        self.assertIn("ASSERTIONS PASS view/test_shared", output.getvalue())

    def test_invalid_suite_is_rejected(self):
        with mock.patch.object(run_tests, "run_godot") as run:
            with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as exc:
                run_tests.main(["--suite", "invalid"])
            self.assertEqual(exc.exception.code, 2)
            run.assert_not_called()

    def test_empty_discovery_is_not_success(self):
        discovery = {"suite": "controller", "tests": []}
        with mock.patch.object(run_tests, "run_godot", return_value=(discovery, "", None)):
            with contextlib.redirect_stdout(io.StringIO()):
                code = run_tests.main([])
        self.assertEqual(code, 1)

    def test_test_timeout_is_not_success(self):
        discovery = {"suite": "controller", "tests": ["test_example"]}
        with mock.patch.object(run_tests, "run_godot", side_effect=[
            (discovery, "", None), (None, "partial output", "Timed out")
        ]), contextlib.redirect_stdout(io.StringIO()):
            code = run_tests.main([])
        self.assertEqual(code, 1)

    def test_discovery_errors_make_passing_run_unsuccessful(self):
        discovery = {"suite": "controller", "tests": ["test_example"]}
        result = {"suite": "controller", "result": {
            "test": "test_example", "passed": True, "error": "", "duration_ms": 10
        }}
        with mock.patch.object(run_tests, "run_godot", side_effect=[
            (discovery, "ERROR: Startup failure\n", None), (result, "", None)
        ]), contextlib.redirect_stdout(io.StringIO()):
            code = run_tests.main([])
        self.assertEqual(code, 1)

    def test_runs_tests_concurrently_and_collects_all_results(self):
        discovery = {"suite": "controller", "tests": ["test_one", "test_two"]}
        barrier = threading.Barrier(2, timeout=5)

        def fake_run(_godot, suite, name, _timeout):
            if name == "--list":
                return discovery, "", None
            barrier.wait()
            return {"suite": suite, "result": {
                "test": name, "passed": name == "test_one",
                "error": "" if name == "test_one" else "expected failure",
                "duration_ms": 10
            }}, "", None

        output = io.StringIO()
        with mock.patch.object(run_tests, "run_godot", side_effect=fake_run):
            with contextlib.redirect_stdout(output):
                code = run_tests.main(["--jobs", "2"])
        self.assertEqual(code, 1)
        self.assertIn("ASSERTIONS PASS controller/test_one", output.getvalue())
        self.assertIn("ASSERTIONS FAIL controller/test_two", output.getvalue())
        self.assertIn("1 assertion passes, 1 assertion failures", output.getvalue())

    def test_rejects_nonpositive_jobs(self):
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as exc:
            run_tests.main(["--jobs", "0"])
        self.assertEqual(exc.exception.code, 2)


if __name__ == "__main__":
    unittest.main()
