#!/usr/bin/env python3
"""Run test suites with fresh games in batched Godot processes."""

import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor, as_completed
import fnmatch
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time

PROJECT = Path(__file__).resolve().parent.parent
DEFAULT_LOG_ROOT = PROJECT / "Test" / ".test-logs"
MACOS_GODOT = "/Applications/Godot.app/Contents/MacOS/Godot"
PREFIX = "CARDGAME_TEST_RESULT:"
TEST_START_PREFIX = "CARDGAME_TEST_START:"
ERROR_LINE = re.compile(r"^(?:SCRIPT ERROR|ERROR):", re.MULTILINE)
EXPECTED_ERRORS = {
    **{
        ("view", name): Counter({"ERROR: Game: could not leave combat: Can't open": 2})
        for name in [
            "test_combat_transition_retry_preserves_normal_victory_rewards",
            "test_combat_transition_retry_preserves_boss_victory_rewards",
            "test_combat_transition_retry_preserves_final_boss_victory",
            "test_combat_transition_retry_preserves_defeat",
            "test_standalone_combat_transition_retry_returns_to_menu",
        ]
    },
    ("view", "test_adventure_menu_transition_failure_keeps_run_until_retry_succeeds"): Counter({
        "ERROR: Adventure: unable to open main menu: Can't open": 2,
    }),
    ("view", "test_adventure_failed_combat_entry_retries_without_active_run_menu_exit"): Counter({
        "ERROR: Adventure: unable to open combat: Can't open": 1,
    }),
    ("controller", "test_lki_choice_invalid_bounds_fail_without_effect"): Counter({
        "ERROR: Effect: invalid ChoiceMode 'other'": 1,
        "ERROR: Effect: ChoiceMin cannot be negative": 1,
        "ERROR: Effect: inconsistent player choice bounds": 1,
    }),
    ("controller", "test_reduce_cost_dsl_selector_and_duration_validation"): Counter({
        "ERROR: CardLoader: E: ReduceCost requires Defined$ LastDrafted or Affected$ Card.Remembered on Reduction DSL": 1,
        "ERROR: CardLoader: E: unsupported ReduceCost duration on Reduction DSL": 1,
        "ERROR: CardLoader: E: UntilPlayed is only supported by ReduceCost and IncreaseCost on Reduction DSL": 1,
    }),
    ("controller", "test_increase_cost_and_sacrifice_count_dsl_validation"): Counter({
        "ERROR: CardLoader: E: unsupported IncreaseCost duration on Cost DSL": 1,
        "ERROR: CardLoader: AC: SacrificePermanent cannot specify both Count and MinCount on Cost DSL": 1,
        "ERROR: CardLoader: AC: unsupported additional cost field 'MaxCount 2' on Cost DSL": 1,
    }),
    ("controller", "test_lki_lingering_gold_fizzles_without_known_controller"): Counter({
        "ERROR: GameEvent: this operation requires an event owner": 1,
    }),
    ("controller", "test_lki_bound_source_rejects_mismatched_execution_context"): Counter({
        "ERROR: MatchAbilities: effect source does not match its bound source": 1,
        "ERROR: MatchAbilities: effect context does not match its bound source": 1,
        "ERROR: InstructionSequence: effect source does not match its bound source": 1,
    }),
    ("controller", "test_lki_dsl_invalid_numeric_expressions_fail_without_effects"): Counter({
        "ERROR: CardLoader: E: invalid numeric expression 'Card.Source.Invalid' in NumCard on Invalid numeric spell": 1,
        "ERROR: CardLoader: E: invalid numeric expression 'Card.Source.Invalid' in Pow on Invalid numeric spell": 1,
        "ERROR: InstructionSequence: could not resolve Card.SourceTarget.Power for effect": 2,
    }),
    ("controller", "test_dsl_contract_rejects_unknown_instructions_and_cycles"): Counter({
        "ERROR: CardLoader: E: unsupported field 'Bogus' on Strict fixture": 1,
        "ERROR: CardLoader: T: unsupported or missing Mode 'Unknown' on Strict fixture": 1,
        "ERROR: CardLoader: T: unknown Execute 'Missing' on Strict fixture": 1,
        "ERROR: CardLoader: cyclic SVar reference at 'Loop' on Strict fixture": 1,
        "ERROR: CardLoader: E: invalid boolean in 'Mandatory' on Strict fixture": 1,
        "ERROR: CardLoader: E: unsupported effect 'Discard' on Strict fixture": 1,
        "ERROR: CardLoader: A: unsupported activation cost 'Pay.not_a_number' on Strict fixture": 1,
        "ERROR: CardLoader: A: unsupported activation cost 'Sac<bad:Creature>' on Strict fixture": 1,
        "ERROR: CardLoader: E: invalid choice bound in 'ChoiceMin' on Strict fixture": 1,
        "ERROR: CardLoader: E: inconsistent choice bounds on Strict fixture": 1,
        "ERROR: CardLoader: E: invalid or missing required parameters for CreateToken on Strict fixture": 1,
        "ERROR: CardLoader: invalid or missing required parameters for CreateToken on Strict fixture": 2,
        "ERROR: CardLoader: E: delayed invalid or missing required parameters for CreateToken on Strict fixture": 1,
        "ERROR: CardLoader: E: invalid or missing required parameters for Destroy on Strict fixture": 1,
        "ERROR: CardLoader: E: unsupported Target 'Opponent' on Strict fixture": 2,
        "ERROR: CardLoader: E: invalid or missing required parameters for Cast on Strict fixture": 1,
        "ERROR: CardLoader: E: unknown SVar 'Missing' in SubAbility on Strict fixture": 1,
        "ERROR: CardLoader: E: invalid numeric expression 'rubbish' in Pow on Strict fixture": 1,
        "ERROR: CardLoader: E: unknown SVar 'Missing' in IfPaid on Strict fixture": 1,
        "ERROR: CardLoader: E: conflicting continuation fields 'SubAbility' and 'IfPaid' on Strict fixture": 1,
        "ERROR: CardLoader: E: subAbility: alternativeResolve: invalid or missing required parameters for CreateToken on Strict fixture": 1,
        "ERROR: CardLoader: T: unsupported trigger condition 'Self.Unknown+Now' on Strict fixture": 1,
    }),
    ("controller", "test_dsl_contract_validates_casting_conditions_before_loading"): Counter({
        "ERROR: CardLoader: CC: invalid casting condition 'InPlayCount<=not-a-number:Creature' on Invalid casting condition fixture": 3,
        "ERROR: CardLoader: CC: invalid casting condition 'LocationCount>=1:Card.Unknown' on Invalid casting condition fixture": 3,
    }),
    ("controller", "test_dsl_contract_validates_effect_zones_before_loading"): Counter({
        **{
            f"ERROR: CardLoader: E: unsupported zone '{zone}' in {field} on Invalid effect zone fixture": 1
            for field in ["Origin", "Destination", "AlternativeOrigin", "AlternativeDestination"]
            for zone in ["Bogus", "Graveyard.Any", "Graveyard.Player.Opponent", "Graveyard."]
        },
        "ERROR: CardLoader: A: unsupported zone 'Bogus' in Origin on Invalid effect zone fixture": 1,
        "ERROR: CardLoader: SVar Move: unsupported zone 'Bogus' in Destination on Invalid effect zone fixture": 1,
        "ERROR: CardLoader: E: unsupported zone 'Bogus' in Origin on Invalid effect zone fixture": 2,
        "ERROR: CardLoader: E: unsupported zone 'Bogus' in Destination on Invalid effect zone fixture": 2,
    }),
    ("controller", "test_lki_lingering_dsl_invalid_options_reject_card"): Counter({
        "ERROR: CardLoader: CreateDelayedEffect invalid Bind$ Amount:Soon:1 on Invalid phase": 1,
        "ERROR: CardLoader: CreateDelayedEffect duplicate Timing on Duplicate option": 1,
        "ERROR: CardLoader: E: unsupported field 'Bogus' on Unknown option": 1,
        "ERROR: CardLoader: CreateDelayedEffect duplicate binding for NumDamage on Duplicate binding": 1,
        "ERROR: CardLoader: CreateDelayedEffect AmountFrom$ conflicts with Bind$ Amount on Alias conflict": 1,
        "ERROR: CardLoader: CreateDelayedEffect invalid Bind$ Amount:Schedule:Literal<text> on Wrong binding type": 1,
        "ERROR: CardLoader: CreateDelayedEffect invalid Bind$ Duration:Schedule:Literal<Forever> on Invalid bound duration": 1,
    }),
    ("controller", "test_lki_lingering_dsl_missing_schedule_binding_is_atomic"): Counter({
        "ERROR: LingeringEffect: could not bind Amount at SCHEDULE": 1,
    }),
    ("controller", "test_lki_lingering_dsl_missing_trigger_binding_can_retry"): Counter({
        "ERROR: LingeringEffect: could not bind Amount at TRIGGER": 1,
    }),
    ("controller", "test_lki_lingering_dsl_missing_resolution_binding_fails_instruction"): Counter({
        "ERROR: LingeringEffect: could not bind Amount": 1,
    }),
    ("controller", "test_refresh_invalid_syntax_is_rejected"): Counter({
        "ERROR: CardLoader: malformed Refresh on Invalid Refresh Fixture": 1,
        "ERROR: CardLoader: missing Refresh mode on Invalid Refresh Fixture": 1,
        "ERROR: CardLoader: unsupported Refresh ValidPlayer 'Opponent' on Invalid Refresh Fixture": 1,
        "ERROR: CardLoader: unsupported Refresh mode 'Other' on Invalid Refresh Fixture": 1,
        "ERROR: CardLoader: duplicate Refresh parameter 'Mode' on Invalid Refresh Fixture": 1,
        "ERROR: CardLoader: unsupported Refresh parameter 'Unknown' on Invalid Refresh Fixture": 1,
    }),
    ("controller", "test_general_timing_invalid_file_is_rejected"): Counter({
        "ERROR: CardLoader: invalid GeneralTiming 'DuringLieutenants' on Invalid Timing Fixture": 1,
    }),
    ("controller", "test_player_deck_config_counts_reject_invalid_atomically"): Counter({
        "ERROR: DeckConfig: invalid card entry in 'user://player_deck_count_regression.json'": 6,
        "ERROR: DeckConfig: invalid limit entry in 'user://player_deck_count_regression.json'": 3,
        "ERROR: DeckConfig: empty or duplicate card name in 'user://player_deck_count_regression.json'": 1,
    }),
    ("controller", "test_zone_cleanup_rejected_moves_are_atomic"): Counter({
        "ERROR: GameData.move_card: Cannot move to UNKNOWN or invalid zone": 1,
        "ERROR: GameData.add_card_to_zone: Cannot add to UNKNOWN or invalid zone": 1,
    }),
}


def run_godot(godot, suite, test_name, timeout):
    command = [
        godot, *(["--headless"] if suite != "graphical" else []), "--path", str(PROJECT),
        "--script", "res://Test/CliTestRunner.gd", "--", suite,
        *([test_name] if isinstance(test_name, str) else test_name),
    ]
    try:
        with tempfile.TemporaryDirectory(prefix="cardgame-test-") as home:
            env = os.environ.copy()
            env.update(
                HOME=home, USERPROFILE=home, APPDATA=home, LOCALAPPDATA=home,
                XDG_DATA_HOME=home, XDG_CONFIG_HOME=home, XDG_CACHE_HOME=home,
            )
            completed = subprocess.run(
                command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                text=True, encoding="utf-8", errors="replace", timeout=timeout,
                env=env,
            )
    except subprocess.TimeoutExpired as exc:
        output = exc.stdout or ""
        if isinstance(output, bytes):
            output = output.decode("utf-8", errors="replace")
        return None, output, f"Timed out after {timeout:g}s"
    except OSError as exc:
        return None, "", f"Could not start Godot: {exc}"

    output = completed.stdout
    records = [line[len(PREFIX):] for line in output.splitlines() if line.startswith(PREFIX)]
    if completed.returncode != 0:
        return None, output, f"Godot exited with code {completed.returncode}"
    if len(records) != 1:
        return None, output, f"Expected one result record, got {len(records)}"
    try:
        record = json.loads(records[0])
    except json.JSONDecodeError as exc:
        return None, output, f"Invalid result record: {exc}"
    if not isinstance(record, dict) or record.get("suite") != suite:
        return None, output, "Result record has an invalid suite"
    return record, output, None


def engine_errors(output):
    return [line for line in output.splitlines() if ERROR_LINE.match(line)]


def valid_test_result(record, test_name):
    result = record.get("result")
    return (
        isinstance(result, dict)
        and result.get("test") == test_name
        and isinstance(result.get("passed"), bool)
        and isinstance(result.get("error"), str)
        and isinstance(result.get("duration_ms"), (int, float))
        and not isinstance(result.get("duration_ms"), bool)
    )


def run_test_batch(godot, suite, names, timeout):
    if len(names) == 1:
        return [run_godot(godot, suite, names[0], timeout)]
    record, output, problem = run_godot(godot, suite, names, timeout)
    if problem is None:
        results = record.get("results")
        if (not isinstance(results, list) or len(results) != len(names)
                or not all(valid_test_result({"result": result}, name)
                           for result, name in zip(results, names))):
            problem = "Invalid or missing batch results"
    sections = re.split(r"^" + TEST_START_PREFIX + r"([^\r\n]+)\r?\n",
                        output, flags=re.MULTILINE)
    if problem is None and sections[1::2] != names:
        problem = "Invalid or missing batch output boundaries"
    if problem:
        return [(None, output if index == 0 else "", problem)
                for index in range(len(names))]
    outputs = sections[2::2]
    outputs[0] = sections[0] + outputs[0]
    return [({"suite": suite, "result": result}, log, None)
            for result, log in zip(results, outputs)]


def resolve_godot(executable):
    """Resolve the standard macOS command on Windows and discover a desktop install."""
    if sys.platform != "win32":
        return executable
    if executable == "godot":
        found = shutil.which(executable)
        if found:
            return found
    elif executable != MACOS_GODOT:
        return executable

    candidates = sorted((Path.home() / "Desktop").glob("Godot*win64.exe"))
    if len(candidates) > 1:
        raise ValueError("Multiple Godot executables found on Desktop; specify one with --godot")
    return str(candidates[0]) if candidates else executable


def main(argv=None):
    started = time.monotonic()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"),
                        help="Godot executable (default: GODOT_BIN or godot on PATH)")
    parser.add_argument("--suite", choices=("controller", "view", "both", "graphical"), default="controller",
                        help="Suite to run (default: controller; both = controller and view; graphical requires a display)")
    selection = parser.add_mutually_exclusive_group()
    selection.add_argument("--test", help="Run an exact test name in the selected suite(s)")
    selection.add_argument("--match", action="append", default=[],
                           help="Run matching test names (shell glob; repeat to select multiple groups)")
    parser.add_argument("--timeout", type=float, default=30,
                        help="Maximum seconds per Godot process (default: 30)")
    parser.add_argument("--jobs", type=int,
                        help="Maximum concurrent Godot processes (default: up to 8; "
                             "up to 4 for graphical; 1 for serial)")
    parser.add_argument("--batch-size", type=int,
                        help="Tests per Godot process (default: 64 for controller, 16 for view, "
                             "8 for graphical; "
                             "1 for process-per-test isolation)")
    parser.add_argument("--log-dir", type=Path,
                        help="Directory for per-test logs (default: a new directory in Test/.test-logs)")
    parser.add_argument("--verbose", action="store_true",
                        help="Print passing tests and complete Godot output")
    args = parser.parse_args(argv)
    try:
        args.godot = resolve_godot(args.godot)
    except ValueError as exc:
        parser.error(str(exc))
    if args.jobs is None:
        args.jobs = min(4 if args.suite == "graphical" else 8, os.cpu_count() or 1)
    if args.timeout <= 0 or not args.timeout < float("inf"):
        parser.error("--timeout must be a positive finite number")
    if args.jobs < 1:
        parser.error("--jobs must be positive")
    if args.batch_size is not None and args.batch_size < 1:
        parser.error("--batch-size must be positive")
    if args.log_dir is None:
        DEFAULT_LOG_ROOT.mkdir(parents=True, exist_ok=True)
        args.log_dir = Path(tempfile.mkdtemp(prefix=time.strftime("%Y%m%d-%H%M%S-"),
                                             dir=DEFAULT_LOG_ROOT))
    else:
        args.log_dir.mkdir(parents=True, exist_ok=True)
    print(f"Logs: {args.log_dir}", flush=True)

    error_counts = Counter()
    infrastructure_failures = 0
    passed = 0
    failed = 0
    tests_with_engine_errors = 0
    suites = ("controller", "view") if args.suite == "both" else (args.suite,)
    test_found = False
    discovery_failed = False
    matched_patterns = set()

    def collect(suite, name, outcome):
        record, output, problem = outcome
        actual = Counter(engine_errors(output))
        expected = EXPECTED_ERRORS.get((suite, name), Counter())
        missing = expected - actual
        if missing:
            detail = ", ".join(f"{count}x {error}" for error, count in missing.items())
            problem = (problem + "; " if problem else "") + f"Missing expected Godot errors: {detail}"
        errors = list((actual - expected).elements())
        error_counts.update(errors)
        if args.verbose:
            print(f"\n--- {suite} / {name} Godot output ---\n{output}", flush=True)
        label = "discovery" if name == "--list" else name
        (args.log_dir / f"{suite}-{label}.log").write_text(output, encoding="utf-8")
        return record, problem, len(errors)

    for suite in suites:
        record, problem, _ = collect(
            suite, "--list", run_godot(args.godot, suite, "--list", args.timeout)
        )
        if problem:
            print(f"ERROR {suite} discovery: {problem}", flush=True)
            infrastructure_failures += 1
            discovery_failed = True
            continue
        tests = record.get("tests")
        if (not isinstance(tests, list) or not tests
                or not all(isinstance(name, str) and name.startswith("test_") for name in tests)
                or len(tests) != len(set(tests))):
            print(f"ERROR {suite} discovery: invalid or empty test list", flush=True)
            infrastructure_failures += 1
            discovery_failed = True
            continue
        if args.test:
            if args.test not in tests:
                continue
            test_found = True
            tests = [args.test]
        elif args.match:
            for pattern in args.match:
                if any(fnmatch.fnmatchcase(name, pattern) for name in tests):
                    matched_patterns.add(pattern)
            tests = [name for name in tests
                     if any(fnmatch.fnmatchcase(name, pattern) for pattern in args.match)]
            if not tests:
                continue
        print(f"\nRunning {len(tests)} {suite} test(s) with up to {args.jobs} workers", flush=True)
        default_batch_size = {"controller": 64, "view": 16, "graphical": 8}[suite]
        batch_size = args.batch_size if args.batch_size is not None else default_batch_size
        batches = [tests[index:index + batch_size]
                   for index in range(0, len(tests), batch_size)]
        with ThreadPoolExecutor(max_workers=args.jobs) as executor:
            futures = {
                executor.submit(run_test_batch, args.godot, suite, batch, args.timeout): batch
                for batch in batches
            }
            for future in as_completed(futures):
                for test_name, outcome in zip(futures[future], future.result()):
                    record, problem, error_count = collect(suite, test_name, outcome)
                    if error_count:
                        tests_with_engine_errors += 1
                    error_suffix = f"; {error_count} Godot error messages" if error_count else ""
                    if problem is None and not valid_test_result(record, test_name):
                        problem = "Invalid test result record"
                    if problem:
                        infrastructure_failures += 1
                        print(f"ERROR {suite}/{test_name}: {problem}{error_suffix}", flush=True)
                    elif record["result"]["passed"]:
                        passed += 1
                        if error_count:
                            print(f"ERROR {suite}/{test_name}: "
                                  f"{error_count} unexpected Godot error messages", flush=True)
                        elif args.verbose:
                            print(f"ASSERTIONS PASS {suite}/{test_name} "
                                  f"({record['result']['duration_ms']}ms)", flush=True)
                    else:
                        failed += 1
                        print(f"ASSERTIONS FAIL {suite}/{test_name}: "
                              f"{record['result']['error']}{error_suffix}", flush=True)

    if args.test and not test_found and not discovery_failed:
        print(f"ERROR {args.suite}: unknown test {args.test} in selected suite(s)", flush=True)
        infrastructure_failures += 1
    for pattern in args.match:
        if pattern not in matched_patterns and not discovery_failed:
            print(f"ERROR {args.suite}: no tests match {pattern}", flush=True)
            infrastructure_failures += 1

    if error_counts:
        print("\nGodot errors (counts across discovery and test processes):")
        for error, count in error_counts.most_common():
            print(f"  {count}x {error}")
    print(f"\nResults: {passed} assertion passes, {failed} assertion failures, "
          f"{infrastructure_failures} process/discovery errors, "
          f"{tests_with_engine_errors} tests with Godot errors, "
          f"{sum(error_counts.values())} Godot error messages")
    print(f"Elapsed: {time.monotonic() - started:.2f}s")
    return 1 if failed or infrastructure_failures or error_counts else 0


if __name__ == "__main__":
    sys.exit(main())
