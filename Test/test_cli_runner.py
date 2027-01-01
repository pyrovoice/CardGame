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
    def setUp(self):
        logs = tempfile.TemporaryDirectory(dir=run_tests.PROJECT / "Test")
        self.addCleanup(logs.cleanup)
        patcher = mock.patch.object(run_tests, "DEFAULT_LOG_ROOT", Path(logs.name))
        patcher.start()
        self.addCleanup(patcher.stop)

    def test_resolve_godot_on_windows(self):
        with tempfile.TemporaryDirectory() as home:
            desktop = Path(home) / "Desktop"
            desktop.mkdir()
            executable = desktop / "Godot_v4.8-stable_win64.exe"
            executable.touch()
            with mock.patch.object(run_tests.sys, "platform", "win32"), \
                    mock.patch.object(run_tests.Path, "home", return_value=Path(home)), \
                    mock.patch.object(run_tests.shutil, "which", return_value=None):
                self.assertEqual(run_tests.resolve_godot(run_tests.MACOS_GODOT), str(executable))
                self.assertEqual(run_tests.resolve_godot("godot"), str(executable))
                self.assertEqual(run_tests.resolve_godot("custom.exe"), "custom.exe")
                (desktop / "Godot_other_win64.exe").touch()
                with self.assertRaises(ValueError):
                    run_tests.resolve_godot(run_tests.MACOS_GODOT)

    def test_resolve_godot_preserves_non_windows_and_path(self):
        with mock.patch.object(run_tests.sys, "platform", "darwin"):
            self.assertEqual(run_tests.resolve_godot(run_tests.MACOS_GODOT), run_tests.MACOS_GODOT)
        with mock.patch.object(run_tests.sys, "platform", "win32"), \
                mock.patch.object(run_tests.shutil, "which", return_value="C:\\tools\\godot.exe"):
            self.assertEqual(run_tests.resolve_godot("godot"), "C:\\tools\\godot.exe")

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

    def test_graphical_process_uses_display_and_isolated_home(self):
        record = {"suite": "graphical", "tests": ["test_pixels"]}
        completed = subprocess.CompletedProcess(
            [], 0, stdout=run_tests.PREFIX + json.dumps(record) + "\n")
        with mock.patch.object(run_tests.subprocess, "run", return_value=completed) as run:
            actual, _, problem = run_tests.run_godot("godot", "graphical", "--list", 5)
        self.assertEqual(actual, record)
        self.assertIsNone(problem)
        self.assertNotIn("--headless", run.call_args.args[0])
        self.assertEqual(run.call_args.args[0][-2:], ["graphical", "--list"])
        self.assertNotEqual(run.call_args.kwargs["env"]["HOME"], str(Path.home()))

    def test_graphical_renderer_unavailable_is_not_success(self):
        completed = subprocess.CompletedProcess(
            [], 2, stdout="ERROR: Graphical suite requires a real display and renderer\n")
        with mock.patch.object(run_tests.subprocess, "run", return_value=completed):
            output = io.StringIO()
            with contextlib.redirect_stdout(output):
                code = run_tests.main(["--suite", "graphical"])
        self.assertEqual(code, 1)
        self.assertIn("ERROR graphical discovery", output.getvalue())

    def test_graphical_pixel_or_control_failure_is_not_success(self):
        test = "test_pixels"
        discovery = {"suite": "graphical", "tests": [test]}
        result = {"suite": "graphical", "result": {
            "test": test, "passed": False, "error": "old shader control did not reproduce",
            "duration_ms": 10,
        }}
        output = io.StringIO()
        with mock.patch.object(run_tests, "run_godot", side_effect=[
                (discovery, "", None), (result, "", None)
        ]), contextlib.redirect_stdout(output):
            code = run_tests.main(["--suite", "graphical", "--test", test])
        self.assertEqual(code, 1)
        self.assertIn("ASSERTIONS FAIL graphical/test_pixels", output.getvalue())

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

    def test_default_output_is_concise_and_logs_are_kept_per_run(self):
        discovery = {"suite": "controller", "tests": ["test_example"]}
        result = {"suite": "controller", "result": {
            "test": "test_example", "passed": True, "error": "", "duration_ms": 10
        }}
        outputs = []
        for _ in range(2):
            output = io.StringIO()
            with mock.patch.object(run_tests, "run_godot", side_effect=[
                (discovery, "discovery output", None), (result, "test output", None)
            ]), contextlib.redirect_stdout(output):
                self.assertEqual(run_tests.main([]), 0)
            outputs.append(output.getvalue())

        directories = list(run_tests.DEFAULT_LOG_ROOT.iterdir())
        self.assertEqual(len(directories), 2)
        for directory in directories:
            self.assertEqual((directory / "controller-discovery.log").read_text(), "discovery output")
            self.assertEqual((directory / "controller-test_example.log").read_text(), "test output")
        for output in outputs:
            self.assertIn("Logs:", output)
            self.assertIn("1 assertion passes", output)
            self.assertNotIn("ASSERTIONS PASS", output)
            self.assertNotIn("test output", output)

    def test_verbose_output_includes_passing_tests_and_godot_output(self):
        discovery = {"suite": "controller", "tests": ["test_example"]}
        result = {"suite": "controller", "result": {
            "test": "test_example", "passed": True, "error": "", "duration_ms": 10
        }}
        output = io.StringIO()
        with mock.patch.object(run_tests, "run_godot", side_effect=[
            (discovery, "", None), (result, "test output", None)
        ]), contextlib.redirect_stdout(output):
            self.assertEqual(run_tests.main(["--verbose"]), 0)
        self.assertIn("ASSERTIONS PASS controller/test_example", output.getvalue())
        self.assertIn("test output", output.getvalue())

    def test_passing_assertion_with_engine_error_identifies_test(self):
        discovery = {"suite": "controller", "tests": ["test_example"]}
        result = {"suite": "controller", "result": {
            "test": "test_example", "passed": True, "error": "", "duration_ms": 10
        }}
        output = io.StringIO()
        with mock.patch.object(run_tests, "run_godot", side_effect=[
            (discovery, "", None), (result, "ERROR: Missing node\n", None)
        ]), contextlib.redirect_stdout(output):
            self.assertEqual(run_tests.main([]), 1)
        self.assertIn("ERROR controller/test_example: 1 unexpected Godot error", output.getvalue())
        self.assertIn("ERROR: Missing node", output.getvalue())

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
        for test in ("test_replacement_filters_reject_unsupported_syntax",
                     "test_player_deck_config_counts_reject_invalid_atomically"):
            with self.subTest(test=test):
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
            "graphical": ["test_pixels"],
        }
        cases = [
            ([], [("controller", "--list"), ("controller", "test_shared"),
                  ("controller", "test_controller")]),
            (["--suite", "view"], [("view", "--list"), ("view", "test_shared"),
                                   ("view", "test_view")]),
            (["--suite", "graphical"], [("graphical", "--list"), ("graphical", "test_pixels")]),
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
                        code = run_tests.main(arguments + ["--jobs", "1", "--batch-size", "1"])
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
        self.assertIn("1 assertion passes", output.getvalue())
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
        self.assertIn("1 assertion passes", output.getvalue())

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
                code = run_tests.main(["--jobs", "2", "--batch-size", "1"])
        self.assertEqual(code, 1)
        self.assertNotIn("ASSERTIONS PASS controller/test_one", output.getvalue())
        self.assertIn("ASSERTIONS FAIL controller/test_two", output.getvalue())
        self.assertIn("1 assertion passes, 1 assertion failures", output.getvalue())

    def test_rejects_nonpositive_jobs(self):
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as exc:
            run_tests.main(["--jobs", "0"])
        self.assertEqual(exc.exception.code, 2)

    def test_batch_outputs_preserve_startup_and_shutdown_diagnostics(self):
        names = ["test_one", "test_two"]
        results = [{"test": name, "passed": True, "error": "", "duration_ms": 1}
                   for name in names]
        output = ("ERROR: Startup\n" + run_tests.TEST_START_PREFIX + names[0] + "\nfirst\n"
                  + run_tests.TEST_START_PREFIX + names[1] + "\nERROR: Shutdown\n")
        with mock.patch.object(run_tests, "run_godot", return_value=(
            {"suite": "controller", "results": results}, output, None
        )):
            outcomes = run_tests.run_test_batch("godot", "controller", names, 30)
        self.assertEqual(outcomes[0][1], "ERROR: Startup\nfirst\n")
        self.assertEqual(outcomes[1][1], "ERROR: Shutdown\n")
        self.assertTrue(all(problem is None for _, _, problem in outcomes))

    def test_run_godot_passes_multiple_names_as_separate_arguments(self):
        names = ["test_one", "test_two"]
        record = {"suite": "controller", "results": []}
        completed = subprocess.CompletedProcess(
            [], 0, stdout=run_tests.PREFIX + json.dumps(record) + "\n")
        with mock.patch.object(run_tests.subprocess, "run", return_value=completed) as run:
            actual, _, problem = run_tests.run_godot("godot", "controller", names, 30)
        self.assertEqual(actual, record)
        self.assertIsNone(problem)
        self.assertEqual(run.call_args.args[0][-3:], ["controller", *names])

    def test_batched_assertions_and_expected_errors_remain_per_test(self):
        negative = "test_replacement_filters_reject_unsupported_syntax"
        names = [negative, "test_failure"]
        diagnostics = "".join(error + "\n" for error in
                              run_tests.EXPECTED_ERRORS[("controller", negative)].elements())
        results = [
            {"test": negative, "passed": True, "error": "", "duration_ms": 1},
            {"test": "test_failure", "passed": False, "error": "assertion", "duration_ms": 1},
        ]
        output = (run_tests.TEST_START_PREFIX + negative + "\n" + diagnostics
                  + run_tests.TEST_START_PREFIX + "test_failure\n")
        discovery = {"suite": "controller", "tests": names}
        captured = io.StringIO()
        with mock.patch.object(run_tests, "run_godot", side_effect=[
            (discovery, "", None),
            ({"suite": "controller", "results": results}, output, None),
        ]), contextlib.redirect_stdout(captured):
            code = run_tests.main([])
        self.assertEqual(code, 1)
        self.assertIn("1 assertion passes, 1 assertion failures, 0 process/discovery errors",
                      captured.getvalue())
        self.assertIn("0 Godot error messages", captured.getvalue())

    def test_invalid_or_incomplete_batches_fail_every_requested_test(self):
        names = ["test_one", "test_two"]
        results = [{"test": name, "passed": True, "error": "", "duration_ms": 1}
                   for name in names]
        output = "".join(run_tests.TEST_START_PREFIX + name + "\n" for name in names)
        cases = [
            (None, "partial output", "Timed out"),
            ({"suite": "controller", "results": results[:1]}, output, None),
            ({"suite": "controller", "results": results[::-1]}, output, None),
            ({"suite": "controller", "results": results}, "", None),
            ({"suite": "controller", "results": results},
             output.replace("test_two", "test_one"), None),
        ]
        for outcome in cases:
            with self.subTest(outcome=outcome):
                with mock.patch.object(run_tests, "run_godot", return_value=outcome):
                    actual = run_tests.run_test_batch("godot", "controller", names, 30)
                self.assertEqual(len(actual), 2)
                self.assertTrue(all(problem for _, _, problem in actual))

    def test_default_batches_and_group_selection(self):
        names = ["test_shutdown_one", "test_shutdown_two", "test_decline", "test_other"]

        def fake_run(_godot, suite, requested, _timeout):
            if requested == "--list":
                return {"suite": suite, "tests": names}, "", None
            batch = [requested] if isinstance(requested, str) else requested
            results = [{"test": name, "passed": True, "error": "", "duration_ms": 1}
                       for name in batch]
            record = {"suite": suite}
            record.update({"result": results[0]} if len(batch) == 1 else {"results": results})
            output = "".join(run_tests.TEST_START_PREFIX + name + "\n" for name in batch)
            return record, output, None

        for arguments, expected in [
            ([], [names]),
            (["--match", "*shutdown*", "--match", "*decline"], [names[:3]]),
            (["--batch-size", "2"], [names[:2], names[2:]]),
        ]:
            with self.subTest(arguments=arguments):
                with mock.patch.object(run_tests, "run_godot", side_effect=fake_run) as run:
                    with contextlib.redirect_stdout(io.StringIO()):
                        code = run_tests.main(arguments + ["--jobs", "1"])
                self.assertEqual(code, 0)
                self.assertEqual([call.args[2] for call in run.call_args_list[1:]], expected)

    def test_batch_defaults_and_override_for_both_suites(self):
        names = [f"test_{index}" for index in range(33)]

        def fake_run(_godot, suite, requested, _timeout):
            if requested == "--list":
                return {"suite": suite, "tests": names}, "", None
            batch = [requested] if isinstance(requested, str) else requested
            results = [{"test": name, "passed": True, "error": "", "duration_ms": 1}
                       for name in batch]
            record = {"suite": suite}
            record.update({"result": results[0]} if len(batch) == 1 else {"results": results})
            output = "".join(run_tests.TEST_START_PREFIX + name + "\n" for name in batch)
            return record, output, None

        for arguments, expected in [
            ([], {"controller": [32, 1], "view": [8, 8, 8, 8, 1]}),
            (["--batch-size", "16"], {"controller": [16, 16, 1], "view": [16, 16, 1]}),
        ]:
            with self.subTest(arguments=arguments):
                with mock.patch.object(run_tests, "run_godot", side_effect=fake_run) as run:
                    with contextlib.redirect_stdout(io.StringIO()):
                        code = run_tests.main(["--suite", "both", "--jobs", "1"] + arguments)
                self.assertEqual(code, 0)
                for suite, sizes in expected.items():
                    batches = [call.args[2] for call in run.call_args_list
                               if call.args[1] == suite and call.args[2] != "--list"]
                    self.assertEqual([len(batch) if isinstance(batch, list) else 1
                                      for batch in batches], sizes)

    def test_unmatched_group_is_not_success(self):
        discovery = {"suite": "controller", "tests": ["test_one"]}
        with mock.patch.object(run_tests, "run_godot", return_value=(discovery, "", None)) as run:
            with contextlib.redirect_stdout(io.StringIO()):
                code = run_tests.main(["--match", "*missing*"])
        self.assertEqual(code, 1)
        self.assertEqual(run.call_count, 1)

    def test_rejects_nonpositive_batch_size(self):
        with contextlib.redirect_stderr(io.StringIO()), self.assertRaises(SystemExit) as exc:
            run_tests.main(["--batch-size", "0"])
        self.assertEqual(exc.exception.code, 2)


if __name__ == "__main__":
    unittest.main()
