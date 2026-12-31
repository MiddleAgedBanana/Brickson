#!/usr/bin/env python3
"""Exercise test.sh's error reporting and simulator choice without booting a
simulator, check the simulator watcher it starts (simulator-load.py),
check that CI runs it with the newest released Xcode, and check what a
cancelled CI job keeps of GitHub's agent's log (github-agent-log.sh)."""
import argparse
import calendar
import contextlib
import ctypes
import importlib.util
import io
import itertools
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import textwrap
import time
import unittest
from unittest import mock

SCRIPT = Path(__file__).resolve().with_name("test.sh")
WORKFLOW = SCRIPT.parent.parent / ".github" / "workflows" / "tests.yml"
WORKFLOWS = WORKFLOW.parent
VERIFY_LOCKFILE = WORKFLOWS / "verify-lockfile.yml"
UI_TESTS = SCRIPT.parent.parent / "BricksonUITests"
AGENT_LOG = SCRIPT.with_name("github-agent-log.sh")

# Answers the version and build-settings queries from the fixture, and
# records every other xcodebuild run, one line of tab-separated arguments
# each. A build for testing leaves an app, and the strings the compiler
# found, where test.sh looks for them. The test's own body runs last and
# sees the run's last argument, its action, as $action.
FAKE_XCODEBUILD = """\
for argument in "$@"; do
    case "$argument" in
        -showBuildSettings)
            (IFS=$'\\t'; echo "$*") >> "$RUNNER_QUESTIONS"
            printf '[{"target":"Brickson","buildSettings":{"IPHONEOS_DEPLOYMENT_TARGET":"%s","DEVELOPMENT_TEAM":"%s"}}]\\n' \\
                "$FIXTURE_TARGET" "$FIXTURE_TEAM"
            exit 0 ;;
        -version)
            printf 'Xcode 99.1\\nBuild version 99A1\\n'
            exit 0 ;;
    esac
done
(IFS=$'\\t'; echo "$*") >> "$RUNNER_INVOCATIONS"
action="${!#}"
echo "$action" >> "$RUNNER_EVENTS"
if [ "$action" = build-for-testing ]; then
    # Which of the watcher's files test.sh had created by now.
    echo "build: $(cd "$TEST_RESULTS_DIR" 2>/dev/null && ls *.claimed *.started 2>/dev/null | tr '\n' ' ')" >> "$RUNNER_MARKERS"
    app="$DERIVED_DATA_DIR/Build/Products/Debug-iphonesimulator/Brickson.app"
    mkdir -p "$app"
    cp "$FIXTURE_INFO_PLIST" "$app/Info.plist"
    if [ "$FIXTURE_STRINGS" = yes ]; then
        objects="$DERIVED_DATA_DIR/Build/Intermediates.noindex/Brickson.build/Debug-iphonesimulator/Brickson.build/Objects-normal/arm64"
        mkdir -p "$objects"
        echo strings > "$objects/HomeView.stringsdata"
    fi
fi
"""

# The simulator list, the selected Xcode's simulator SDK, the result
# summary and the coverage report come from the fixture, a device's state
# from its last boot or shutdown (a failed shutdown leaves the state
# FIXTURE_SHUTDOWN_LEAVES names, or none changed); every simulator
# and String Catalog command is recorded. Syncing the catalog writes the
# fixture's catalog over the copy it is given, or leaves the copy as it was.
FAKE_XCRUN = """\
case "$*" in
    "simctl list devices available --json")
        # The fixture's devices, each in the state its last boot or
        # shutdown left it.
        /usr/bin/python3 -c '
import json, os
devices = json.load(open(os.environ["FIXTURE_DEVICES"]))
states = {}
if os.path.exists(os.environ["RUNNER_STATES"]):
    for line in open(os.environ["RUNNER_STATES"]):
        udid, state = line.split()
        states[udid] = state
for runtime in devices["devices"].values():
    for device in runtime:
        device["state"] = states.get(device["udid"], device["state"])
print(json.dumps(devices))
' ;;
    "--sdk iphonesimulator --show-sdk-version") echo "$FIXTURE_SDK" ;;
    "simctl boot "* | "simctl bootstatus "*" -b" | "simctl shutdown "* | "simctl spawn "* | "simctl install "* | \\
        "simctl terminate "*)
        echo "$*" >> "$RUNNER_SIMCTL"
        case "$2" in
            boot)
                [ "$FIXTURE_BOOT_STATUS" != 0 ] || echo "$3 Booted" >> "$RUNNER_STATES"
                exit "$FIXTURE_BOOT_STATUS" ;;
            bootstatus)
                # Which of the watcher's files test.sh had created by now.
                echo "bootstatus: $(cd "$TEST_RESULTS_DIR" 2>/dev/null && ls *.claimed *.started 2>/dev/null | tr '\n' ' ')" >> "$RUNNER_MARKERS"
                exit "$FIXTURE_BOOTSTATUS_STATUS" ;;
            shutdown)
                if [ "$FIXTURE_SHUTDOWN_STATUS" = 0 ]; then
                    echo "$3 Shutdown" >> "$RUNNER_STATES"
                elif [ -n "$FIXTURE_SHUTDOWN_LEAVES" ]; then
                    echo "$3 $FIXTURE_SHUTDOWN_LEAVES" >> "$RUNNER_STATES"
                fi
                exit "$FIXTURE_SHUTDOWN_STATUS" ;;
        esac ;;
    "simctl launch "*)
        echo "$*" >> "$RUNNER_SIMCTL"
        exit "${FIXTURE_LAUNCH_STATUS:-0}" ;;
    "xcresulttool get test-results summary --path "*)
        [ -n "$FIXTURE_SUMMARY" ] || exit 1
        printf '%s\\n' "$FIXTURE_SUMMARY" ;;
    "xccov view --report --only-targets --json "*)
        [ -n "$FIXTURE_COVERAGE" ] || exit 1
        printf '%s\\n' "$FIXTURE_COVERAGE" ;;
    "xcstringstool sync "*)
        echo "xcstringstool sync" >> "$RUNNER_SIMCTL"
        [ "$FIXTURE_SYNC_STATUS" = 0 ] || exit "$FIXTURE_SYNC_STATUS"
        if [ -n "$FIXTURE_SYNCED_CATALOG" ]; then
            printf '%s' "$FIXTURE_SYNCED_CATALOG" > "$3"
        fi ;;
    *) echo "unexpected: xcrun $*" >&2; exit 1 ;;
esac
"""

# Stands in for scripts/simulator-load.py: records each start, wait for
# the Mac to settle, return to normal priority and stop among the
# simulator commands, and the test run's pid it was given. The wait and the
# return are also recorded among xcodebuild's runs, to show where they come
# between them.
FAKE_SIMULATOR_LOAD = """\
import os, sys
from pathlib import Path
arguments = sys.argv[1:]
def value(name):
    return arguments[arguments.index(name) + 1]
with Path(os.environ["RUNNER_SIMCTL"]).open("a") as log:
    if arguments[0] == "settle":
        log.write(f"load settle {Path(value('--out')).name}\\n")
        with Path(os.environ["RUNNER_EVENTS"]).open("a") as events:
            events.write("settle\\n")
        status = int(os.environ.get("FIXTURE_LOAD_SETTLE_STATUS", "0"))
        if status == 0:
            print("The Mac has settled (fixture).")
        sys.exit(status)
    if arguments[0] == "restore":
        watcher = f" {value('--pid')}" if "--pid" in arguments else ""
        log.write(f"load restore {value('--udid')}{watcher} {Path(value('--out')).name}\\n")
        with Path(os.environ["RUNNER_EVENTS"]).open("a") as events:
            events.write("restore\\n")
        status = int(os.environ.get("FIXTURE_LOAD_RESTORE_STATUS", "0"))
        if status == 0:
            print("Returned the simulator's processes to normal priority (fixture).")
        else:
            print("error: could not confirm (fixture)", file=sys.stderr)
        sys.exit(status)
    if arguments[0] == "start":
        Path(os.environ["RUNNER_LOAD_PARENT"]).write_text(value("--parent"))
        if "--claim-file" in arguments:
            out = value("--out")
            files = value("--claim-file") == out + ".claimed" and value("--started-file") == out + ".started"
            plan = "claiming" if files and {"--pause-posters", "--background"} <= set(arguments) else "?"
        else:
            plan = "pausing" if "--pause-posters" in arguments else "watching"
        log.write(f"load start {value('--udid')} {plan} {Path(value('--out')).name}\\n")
        status = int(os.environ.get("FIXTURE_LOAD_START_STATUS", "0"))
        if status == 0:
            print(4242)
        sys.exit(status)
    log.write(f"load stop {value('--pid')} {Path(value('--out')).name}\\n")
    print("Processor time the simulator's processes used while watched: (fixture)")
"""

INFO_PLIST = """\
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>fixture.brickson</string>
</dict></plist>
"""


CATALOG = '{\n  "sourceLanguage" : "en",\n  "strings" : {\n\n  },\n  "version" : "1.0"\n}\n'
SYNCED_CATALOG = CATALOG.replace('"strings" : {\n\n  }', '"strings" : {\n    "Yes" : {\n\n    }\n  }')

# What xccov reports for the app target.
COVERAGE = json.dumps([{"name": "Brickson.app", "lineCoverage": 0.4567,
                        "coveredLines": 457, "executableLines": 1000}])


def summary(total, passed=None, failed=0):
    """An xcresulttool summary of a run of `total` tests on one iPad."""
    return json.dumps({
        "totalTestCount": total,
        "passedTests": total - failed if passed is None else passed,
        "failedTests": failed, "skippedTests": 0, "expectedFailures": 0,
        "devicesAndConfigurations": [{"device": {
            "deviceName": "iPad Pro 13-inch (M5)", "platform": "iOS Simulator",
            "osVersion": "27.1"}}],
    })


def lines(path):
    return path.read_text().splitlines() if path.exists() else []


def run_script(build_body, mode="ui", destination="id=fixture-simulator",
               target="26.0", sdk="27.1", devices=None, team="",
               test_summary=summary(3), family=None, arguments=(),
               coverage=COVERAGE, strings=True, synced_catalog=None,
               sync_status=0, on_ci=True, boot_status=0, part=None,
               bootstatus_status=0, shutdown_status=0, shutdown_leaves="",
               docs_status=0, hooks_status=0,
               privacy_status=0, bridge_status=0, forbidden_status=0, copilot_status=0,
               wait_scale=None):
    with tempfile.TemporaryDirectory() as directory:
        # Exercise the exact checked-in runner and selector in an isolated
        # checkout. The Python checks are dependencies, like the mocked
        # Apple tools: verify their order and failures here; their real
        # suites run in `scripts/test.sh checks`, with its normal PATH
        # (including gh for alias reads).
        fixture_scripts = Path(directory, "repo", "scripts")
        fixture_scripts.mkdir(parents=True)
        for name in ("test.sh", "choose-simulator.py", "ui-test-parts.py"):
            (fixture_scripts / name).write_bytes((SCRIPT.parent / name).read_bytes())
        # The UI tests' own classes, which scripts/ui-test-parts.py reads.
        fixture_ui_tests = Path(directory, "repo", "BricksonUITests")
        fixture_ui_tests.mkdir()
        for path in UI_TESTS.rglob("*.swift"):
            copy = fixture_ui_tests / path.relative_to(UI_TESTS)
            copy.parent.mkdir(parents=True, exist_ok=True)
            copy.write_bytes(path.read_bytes())
        (fixture_scripts / "simulator-load.py").write_text(FAKE_SIMULATOR_LOAD)
        for name, status in (("docs", docs_status), ("hooks", hooks_status),
                             ("privacy", privacy_status), ("agent-bridge", bridge_status),
                             ("forbidden-code", forbidden_status),
                             ("copilot-review", copilot_status)):
            (fixture_scripts / f"test-{name}.py").write_text(
                "import os, sys\nfrom pathlib import Path\n"
                'with Path(os.environ["RUNNER_EVENTS"]).open("a") as log:\n'
                f"    log.write({name!r} + '\\n')\n"
                f"sys.exit({status})\n")
        for name, body in {
            "xcodegen": 'if [ "${1:-}" = --version ]; then echo "Version: 9.9.9"; fi',
            "xcodebuild": FAKE_XCODEBUILD + build_body,
            "xcrun": FAKE_XCRUN,
            # Model the formatter discarding destination-detail lines.
            "xcbeautify": "cat >/dev/null",
            # The warm-up waits for the app; the tests need not.
            "sleep": 'echo "sleep $*" >> "$RUNNER_SIMCTL"',
        }.items():
            path = Path(directory, name)
            path.write_text("#!/bin/bash\n" + body + "\n")
            path.chmod(0o755)
        devices_path = Path(directory, "devices.json")
        devices_path.write_text(json.dumps({"devices": devices or {}}))
        plist_path = Path(directory, "Info.plist")
        plist_path.write_text(INFO_PLIST)
        catalog_path = Path(directory, "Localizable.xcstrings")
        catalog_path.write_text(CATALOG)
        environment = dict(os.environ, PATH=f"{directory}:/usr/bin:/bin",
                           RUNNER_INVOCATIONS=f"{directory}/invocations",
                           RUNNER_QUESTIONS=f"{directory}/questions",
                           RUNNER_EVENTS=f"{directory}/events",
                           RUNNER_SIMCTL=f"{directory}/simctl",
                           RUNNER_LOAD_PARENT=f"{directory}/load-parent",
                           RUNNER_MARKERS=f"{directory}/markers",
                           FIXTURE_DEVICES=str(devices_path),
                           FIXTURE_INFO_PLIST=str(plist_path),
                           FIXTURE_TARGET=target, FIXTURE_SDK=sdk,
                           FIXTURE_TEAM=team, FIXTURE_SUMMARY=test_summary or "",
                           FIXTURE_COVERAGE=coverage or "",
                           FIXTURE_STRINGS="yes" if strings else "no",
                           FIXTURE_SYNCED_CATALOG=synced_catalog or "",
                           FIXTURE_SYNC_STATUS=str(sync_status),
                           FIXTURE_BOOT_STATUS=str(boot_status),
                           FIXTURE_BOOTSTATUS_STATUS=str(bootstatus_status),
                           FIXTURE_SHUTDOWN_STATUS=str(shutdown_status),
                           FIXTURE_SHUTDOWN_LEAVES=shutdown_leaves,
                           RUNNER_STATES=f"{directory}/states",
                           CI="true" if on_ci else "",
                           STRING_CATALOG=str(catalog_path),
                           DERIVED_DATA_DIR=f"{directory}/DerivedData",
                           TEST_RESULTS_DIR=f"{directory}/TestResults")
        for name in ("DESTINATION", "SIMULATOR_FAMILY", "UI_TEST_PART",
                     "BRICKSON_UI_WAIT_SCALE", "TEST_RUNNER_BRICKSON_UI_WAIT_SCALE"):
            environment.pop(name, None)
        if wait_scale is not None:
            environment["BRICKSON_UI_WAIT_SCALE"] = wait_scale
        if part is not None:
            environment["UI_TEST_PART"] = part
        if destination is not None:
            environment["DESTINATION"] = destination
        if family is not None:
            environment["SIMULATOR_FAMILY"] = family
        stale = Path(directory, "TestResults", f"{mode}-ipad.xcresult", "stale")
        stale.parent.mkdir(parents=True)
        stale.write_text("from an earlier run")
        stale_record = Path(directory, "TestResults", "simulator-load-ipad.txt")
        stale_record.write_text("from an earlier run")
        result = subprocess.run(["/bin/bash", str(fixture_scripts / "test.sh"), mode, *arguments],
                                env=environment, capture_output=True, text=True)
        result.events = lines(Path(directory, "events"))
        result.preflights = [event for event in result.events
                             if event in ("docs", "hooks", "privacy", "agent-bridge",
                                          "forbidden-code", "copilot-review")]
        result.calls = lines(Path(directory, "invocations"))
        result.invocations = len(result.calls)
        result.questions = [line.split('\t') for line in lines(Path(directory, "questions"))]
        result.derived_data = environment["DERIVED_DATA_DIR"]
        result.simctl = lines(Path(directory, "simctl"))
        result.markers = [line.rstrip() for line in lines(Path(directory, "markers"))]
        result.markers_left = sorted(path.name for pattern in ("*.claimed", "*.started")
                                     for path in Path(directory, "TestResults").glob(pattern))
        result.stale_bundle_kept = stale.exists()
        result.stale_record_kept = stale_record.exists()
        result.results_dir = f"{directory}/TestResults"
        result.catalog = catalog_path.read_text()
        return result


def runtime(version):
    return "com.apple.CoreSimulator.SimRuntime.iOS-" + version.replace(".", "-")


def device(name, udid, kind=None, state="Shutdown"):
    """A simulator as simctl lists it. Its type comes from its name unless
    given: "iPad Pro 13-inch (M5)" is of type iPad-Pro-13-inch-M5."""
    if kind is None:
        kind = re.sub(r"[^A-Za-z0-9]+", "-", name).strip("-")
    return {"name": name, "udid": udid, "isAvailable": True, "state": state,
            "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType." + kind}


def arguments_of(call):
    return call.split("\t")


def actions(result):
    """Each xcodebuild run's action and -destination, in order."""
    found = []
    for call in result.calls:
        words = arguments_of(call)
        destination = words[words.index("-destination") + 1] if "-destination" in words else None
        found.append((words[-1], destination))
    return found


class ScriptChecksTests(unittest.TestCase):
    """`scripts/test.sh checks` runs the Python checks that need no build
    or simulator; CI runs it in a job of its own beside the unit tests
    (docs/DECISIONS.md, "Tests", 2026-12-13). The real suites run in that
    job; here they are stand-ins that record that they ran."""

    CHECKS = ["docs", "hooks", "privacy", "agent-bridge", "forbidden-code", "copilot-review"]

    # Dropping or reordering a check, building, generating the project or
    # starting a simulator in this mode, or not saying that every check
    # passed, fails this test.
    def test_every_check_runs_in_order_and_nothing_else(self):
        result = run_script("exit 0", mode="checks", destination=None)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.events, self.CHECKS)
        self.assertEqual(result.calls, [])
        self.assertEqual(result.simctl, [])
        self.assertIn("All script checks passed.", result.stdout)

    # Swallowing a check's exit status, stopping at the first failure (so
    # one run hides the next failure), or not naming the failed check
    # fails this test.
    def test_a_failed_check_fails_the_run_after_every_check_has_run(self):
        for failing in self.CHECKS:
            with self.subTest(failing=failing):
                statuses = {name: (37 if name == failing else 0) for name in self.CHECKS}
                result = run_script("exit 0", mode="checks", destination=None,
                                    docs_status=statuses["docs"],
                                    hooks_status=statuses["hooks"],
                                    privacy_status=statuses["privacy"],
                                    bridge_status=statuses["agent-bridge"],
                                    forbidden_status=statuses["forbidden-code"],
                                    copilot_status=statuses["copilot-review"])
                self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
                self.assertEqual(result.events, self.CHECKS)
                self.assertEqual(result.calls, [])
                self.assertIn(f"These script checks failed: scripts/test-{failing}.py",
                              result.stderr)
                self.assertNotIn("All script checks passed.", result.stdout)
        result = run_script("exit 0", mode="checks", destination=None,
                            docs_status=1, forbidden_status=2)
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn("These script checks failed: scripts/test-docs.py "
                      "scripts/test-forbidden-code.py", result.stderr)

    # A test filter or a part handed to this mode would otherwise be
    # ignored without a word, and a run that checked less would look
    # whole; accepting either fails this test.
    def test_arguments_and_parts_are_refused(self):
        for arguments, part in (("-only-testing:BricksonTests/PaletteTests",), None), ((), "1"):
            with self.subTest(arguments=arguments, part=part):
                result = run_script("exit 0", mode="checks", destination=None,
                                    arguments=arguments, part=part)
                self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
                self.assertEqual(result.events, [])
                self.assertIn("takes no arguments", result.stderr)

    # Running the checks again before the unit tests (where they once
    # made the unit job outlast its time limit) or in any other mode
    # fails this test.
    def test_no_other_mode_runs_the_checks(self):
        for mode in ["unit", "ui", "device"]:
            with self.subTest(mode=mode):
                result = run_script("exit 0", mode=mode)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(result.preflights, [])
                self.assertGreater(result.invocations, 0)


class RunnerTests(unittest.TestCase):
    def run_script(self, build_body):
        return run_script(build_body)

    # Removing the raw-log fallback hides the reason and fails this test.
    def test_failed_build_preserves_status_and_destination_details(self):
        result = self.run_script(
            "echo 'Unavailable destination: iOS runtime is not installed' >&2\nexit 70")
        self.assertEqual(result.returncode, 70)
        self.assertIn("Unavailable destination: iOS runtime is not installed",
                      result.stdout + result.stderr)
        self.assertNotIn("All UI tests passed.", result.stdout)

    # Ignoring xcodebuild's result or retrying assertion failures fails this.
    def test_test_failure_is_not_retried_or_called_success(self):
        result = self.run_script(
            'if [ "$action" = test-without-building ]; then echo "assertion failure"; exit 65; fi')
        self.assertEqual(result.returncode, 65)
        self.assertEqual([name for name, _ in actions(result)],
                         ["build-for-testing", "test-without-building"])
        self.assertEqual((result.stdout + result.stderr).count("assertion failure"), 1)
        self.assertNotIn("All UI tests passed.", result.stdout)

    def test_success_still_reports_success(self):
        result = self.run_script("exit 0")
        self.assertEqual(result.returncode, 0)
        self.assertIn("All UI tests passed.", result.stdout)


class SimulatorChoiceTests(unittest.TestCase):
    """With no DESTINATION, test.sh picks the simulator itself. The range it
    picks from comes from the project and the Xcode in use, never from a
    version written into the script (docs/DECISIONS.md, "Build with Apple's
    current Xcode")."""

    def choose(self, devices, target="26.0", sdk="27.1"):
        result = run_script("exit 0", mode="unit", destination=None,
                            target=target, sdk=sdk, devices=devices)
        return result

    # Dropping the upper bound picks the iOS 27.2 simulator, which an Xcode
    # with the 27.1 SDK cannot run, and fails this test.
    def test_newest_simulator_the_selected_xcode_can_run(self):
        result = self.choose({
            runtime("26.5"): [device("iPad Pro 13-inch (M5)", "OLDER")],
            runtime("27.1"): [device("iPad Pro 13-inch (M5)", "NEWEST-USABLE")],
            runtime("27.2"): [device("iPad Pro 13-inch (M5)", "TOO-NEW")],
        }, sdk="27.1")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Testing Brickson on: id=NEWEST-USABLE", result.stdout)

    # A floor written into the script (it used to say 26) refuses this
    # simulator although the project runs on it, and fails this test.
    def test_the_floor_is_the_projects_deployment_target(self):
        result = self.choose({
            runtime("18.6"): [device("iPad Pro 13-inch (M4)", "EIGHTEEN")],
        }, target="18.0", sdk="27.1")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Testing Brickson on: id=EIGHTEEN", result.stdout)

    # Asking by the target makes Xcode leave a folder in its shared
    # DerivedData, one for each checkout, and fails this test; so does
    # leaving -derivedDataPath out.
    def test_reading_a_setting_leaves_nothing_in_xcodes_shared_folder(self):
        result = self.choose({
            runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PRO")],
        })
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(result.questions)
        for words in result.questions:
            self.assertNotIn("-target", words)
            self.assertEqual(words[words.index("-scheme") + 1], "Brickson")
            self.assertEqual(words[words.index("-derivedDataPath") + 1], result.derived_data)

    # Choosing a simulator older than the deployment target, or naming a
    # floor other than the project's, fails this test.
    def test_no_simulator_in_range_names_the_range(self):
        result = self.choose({
            runtime("26.5"): [device("iPad Pro 13-inch (M5)", "TOO-OLD")],
        }, target="27.0", sdk="27.1")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("iOS 27.0 to 27.1", result.stderr)
        self.assertNotIn("Testing Brickson on:", result.stdout)
        self.assertEqual(result.invocations, 0)

    # Carrying on without a deployment target (a command substitution does
    # not stop at errors under set -e) picks a simulator and fails this test.
    def test_unreadable_deployment_target_stops_the_run(self):
        result = self.choose({
            runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PRO")],
        }, target="")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Could not read IPHONEOS_DEPLOYMENT_TARGET", result.stderr)
        self.assertNotIn("Testing Brickson on:", result.stdout)
        self.assertEqual(result.invocations, 0)

    # Letting an iPhone stand in for the default iPad fails this test.
    def test_never_chooses_an_iphone(self):
        result = self.choose({
            runtime("27.1"): [device("iPhone 17 Pro", "PHONE")],
        })
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("Testing Brickson on:", result.stdout)

    # Ranking any iPad above the 13-inch iPad Pro fails this test.
    def test_prefers_the_13_inch_ipad_pro(self):
        result = self.choose({
            runtime("27.1"): [device("iPad Air 11-inch (M3)", "AIR"),
                              device("iPad Pro 13-inch (M5)", "PRO"),
                              device("iPad mini (A17 Pro)", "MINI"),
                              device("iPhone 17", "PHONE")],
        })
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Testing Brickson on: id=PRO", result.stdout)


IPAD_AND_IPHONE = {
    runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PAD"),
                      device("iPhone 17", "PHONE")],
}

# The owner's Mac with Xcode 27.2 (2026-10-30): two iOS 27.2 runtimes, one
# for iPhone Duo alone, whose key names the device after the version.
XCODE_27_2_RUNTIMES = {
    runtime("27.0"): [device("iPad Pro 13-inch (M5)", "OLDER-PAD")],
    runtime("27.2"): [device("iPad Pro 13-inch (M5)", "PAD"),
                      device("iPhone 17", "PHONE")],
    runtime("27.2") + "-iPhone19-4": [device("iPhone Duo", "DUO")],
}


class FamilyTests(unittest.TestCase):
    """Which simulators each mode runs on. UI tests run on an iPad and an
    iPhone, both first-class (AGENTS.md, "Build and test")."""

    # Choosing by name skips a renamed simulator (a Mac's own iPad Pro may
    # be called anything) and fails this test.
    def test_a_renamed_simulator_is_chosen_by_its_type(self):
        result = run_script("exit 0", mode="unit", destination=None, devices={
            runtime("27.1"): [device("iPad Air 11-inch (M3)", "AIR"),
                              device("Website checks", "RENAMED", kind="iPad-Pro-13-inch-M5-12GB")],
        })
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Testing Brickson on: id=RENAMED", result.stdout)
        self.assertIn("Simulator: Website checks (iPad-Pro-13-inch-M5-12GB), iOS 27.1", result.stderr)

    # Dropping the iPhone from the default UI run, or stopping after the
    # iPad, fails this test.
    def test_ui_tests_run_on_an_ipad_then_an_iphone(self):
        result = run_script("exit 0", destination=None, devices=IPAD_AND_IPHONE)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(actions(result), [
            ("build-for-testing", "id=PAD"), ("test-without-building", "id=PAD"),
            ("build-for-testing", "id=PHONE"), ("test-without-building", "id=PHONE")])
        self.assertIn("All UI tests passed.", result.stdout)

    # Stopping at the first failure hides what is wrong on the iPhone;
    # reporting success after one fails this test too.
    def test_a_failure_on_the_ipad_still_tests_the_iphone(self):
        result = run_script(
            'if [ "$action" = test-without-building ] && [[ "$*" == *id=PAD* ]]; then exit 65; fi',
            destination=None, devices=IPAD_AND_IPHONE)
        self.assertEqual(result.returncode, 65)
        self.assertIn(("test-without-building", "id=PHONE"), actions(result))
        self.assertIn("The ui run failed on the ipad simulator (status 65).", result.stderr)
        self.assertNotIn("All UI tests passed.", result.stdout)

    # Unit tests run once, on the iPad; running them on every family fails
    # this test.
    def test_unit_tests_run_on_the_ipad_only(self):
        result = run_script("exit 0", mode="unit", destination=None, devices=IPAD_AND_IPHONE)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([destination for _, destination in actions(result)], ["id=PAD", "id=PAD"])

    # Ranking a Pro, Max, e or older iPhone above the newest standard one
    # fails this test.
    def test_the_iphone_family_is_the_newest_standard_iphone(self):
        result = run_script("exit 0", mode="unit", destination=None, family="iphone", devices={
            runtime("27.1"): [device("iPhone 16", "SIXTEEN"),
                              device("iPhone 17 Pro Max", "PRO-MAX"),
                              device("iPhone 17e", "E"),
                              device("iPhone 17", "SEVENTEEN"),
                              device("iPad Pro 13-inch (M5)", "PAD")],
        })
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Testing Brickson on: id=SEVENTEEN", result.stdout)

    # With Xcode 27.2's two iOS 27.2 runtimes, the default UI run stays on
    # the newest iPad Pro and the standard iPhone. Taking iPhone Duo, the
    # one device on its own runtime, as the iPhone fails this test.
    def test_the_duo_runtime_does_not_change_the_default_simulators(self):
        result = run_script("exit 0", destination=None, sdk="27.2",
                            devices=XCODE_27_2_RUNTIMES)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([destination for _, destination in actions(result)],
                         ["id=PAD", "id=PAD", "id=PHONE", "id=PHONE"])

    # Treating an unknown family as the default fails this test.
    def test_an_unknown_family_is_refused(self):
        result = run_script("exit 0", mode="unit", destination=None, family="android",
                            devices=IPAD_AND_IPHONE)
        self.assertEqual(result.returncode, 2)
        self.assertIn("SIMULATOR_FAMILY must be ipad or iphone", result.stderr)
        self.assertEqual(result.invocations, 0)


class DestinationTests(unittest.TestCase):
    """With DESTINATION set, the script waits for, prepares and tests that
    one simulator, by id, so the wait and the build use the same device."""

    # Waiting on one simulator while xcodebuild picks another by name, or
    # skipping the keyboard and warm-up for a named simulator, fails this.
    def test_a_named_simulator_is_prepared_and_tested_by_its_id(self):
        result = run_script("exit 0", destination="platform=iOS Simulator,name=iPhone 17",
                            devices={runtime("26.5"): [device("iPhone 17", "OLDER")],
                                     runtime("27.1"): [device("iPhone 17", "PHONE")]})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(actions(result), [("build-for-testing", "id=PHONE"),
                                           ("test-without-building", "id=PHONE")])
        self.assertEqual([call for call in result.simctl if call.startswith("simctl")][:2],
                         ["simctl boot PHONE", "simctl bootstatus PHONE -b"])
        self.assertIn("simctl spawn PHONE defaults write com.apple.keyboard.preferences "
                      "AutomaticMinimizationEnabled -bool false", result.simctl)
        self.assertIn("simctl spawn PHONE defaults write com.apple.keyboard.preferences "
                      "DidShowContinuousPathIntroduction -bool true", result.simctl)

    # Choosing the newest runtime by name without the SDK's bound picks a
    # simulator the Xcode in use cannot run, and fails this test.
    def test_a_name_without_os_gets_the_newest_runtime_the_xcode_can_run(self):
        result = run_script("exit 0", destination="platform=iOS Simulator,name=iPhone 17",
                            sdk="27.1",
                            devices={runtime("27.1"): [device("iPhone 17", "USABLE")],
                                     runtime("27.2"): [device("iPhone 17", "TOO-NEW")]})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(actions(result)[-1], ("test-without-building", "id=USABLE"))

    # From Xcode 27.2, iPhone Duo has a runtime of its own whose key names
    # the device after the version (seen on the owner's Mac, 2026-10-30).
    # Reading only plain version keys refuses the documented way to run
    # the UI tests on a Duo simulator, and fails this test.
    def test_a_duo_simulator_on_its_own_runtime_is_tested_by_its_id(self):
        result = run_script("exit 0", destination="platform=iOS Simulator,id=DUO",
                            sdk="27.2", devices=XCODE_27_2_RUNTIMES)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(actions(result)[-1], ("test-without-building", "id=DUO"))
        self.assertIn("iOS 27.2", result.stderr)

    # Testing on a named simulator older than the deployment target, which
    # the app cannot install on, fails this test.
    def test_a_simulator_outside_the_range_is_refused_before_building(self):
        for destination in ("platform=iOS Simulator,name=iPhone 16",
                            "platform=iOS Simulator,id=OLD-PHONE"):
            with self.subTest(destination=destination):
                result = run_script("exit 0", destination=destination, target="26.0",
                                    devices={runtime("18.6"): [device("iPhone 16", "OLD-PHONE")]})
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("has iOS 18.6; the tests need iOS 26.0 to 27.1", result.stderr)
                self.assertEqual(result.invocations, 0)

    # A typo in DESTINATION reaching xcodebuild, which then waits and fails
    # far later, fails this test.
    def test_a_missing_simulator_stops_before_building(self):
        result = run_script("exit 0", destination="platform=iOS Simulator,name=iPhone 99",
                            devices=IPAD_AND_IPHONE)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('No available iOS simulator is named "iPhone 99"', result.stderr)
        self.assertEqual(result.invocations, 0)

    # Trying to boot a real device as a simulator fails this test.
    def test_a_real_device_is_left_to_xcodebuild(self):
        result = run_script("exit 0", destination="platform=iOS,id=REAL-DEVICE",
                            devices=IPAD_AND_IPHONE)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.simctl, [])
        self.assertEqual(actions(result)[-1], ("test-without-building", "platform=iOS,id=REAL-DEVICE"))


class PreparationTests(unittest.TestCase):
    """Before UI tests: the full software keyboard and one warm-up launch
    of the app on test-only storage. Before any tests: a wait for the Mac
    to settle after the simulator's start
    (docs/log/2026-11-19-ui-tests-wait-for-a-settled-mac.md), and, on a
    simulator this run started, its processes returned from the background
    band and checked (docs/log/2026-11-22-simulator-start-in-the-background.md)."""

    def ui_run(self, build_body="exit 0", **options):
        return run_script(build_body, destination=None,
                          devices={runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PAD")]},
                          family="ipad", **options)

    # Dropping either keyboard setting, the warm-up, the wait for the Mac
    # to settle or the return to normal priority, warming up on the
    # person's own storage, warming up after the tests, starting the
    # watcher after the simulator, claiming the simulator only once it has
    # finished starting (on GitHub's busy Macs `bootstatus` began up to
    # five minutes after the boot), saying it has started before
    # `bootstatus` does, or leaving the watcher's files behind, fails this
    # test.
    def test_ui_tests_get_the_full_keyboard_and_a_warm_simulator(self):
        result = self.ui_run()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.markers, [
            "bootstatus: simulator-load-ipad.txt.claimed",
            "build: simulator-load-ipad.txt.claimed simulator-load-ipad.txt.started"])
        self.assertEqual(result.markers_left, [])
        self.assertEqual(result.simctl, [
            "load start PAD claiming simulator-load-ipad.txt",
            "simctl boot PAD",
            "simctl bootstatus PAD -b",
            "simctl spawn PAD defaults write com.apple.keyboard.preferences "
            "AutomaticMinimizationEnabled -bool false",
            "simctl spawn PAD defaults write com.apple.keyboard.preferences "
            "DidShowContinuousPathIntroduction -bool true",
            "simctl install PAD " + result.results_dir.replace(
                "TestResults", "DerivedData/Build/Products/Debug-iphonesimulator/Brickson.app"),
            "simctl launch PAD fixture.brickson --fresh-test-storage",
            "sleep 15",
            "simctl terminate PAD fixture.brickson",
            "load restore PAD 4242 simulator-load-ipad.txt",
            "load settle simulator-load-ipad.txt",
            "load stop 4242 simulator-load-ipad.txt",
            "simctl shutdown PAD",
        ])
        self.assertIn("Warm-up: launched Brickson once before the tests", result.stdout)
        warmed = result.stdout.index("Warm-up:")
        self.assertLess(result.stdout.index("Building Brickson-UI for testing"), warmed)
        self.assertLess(warmed, result.stdout.index("Testing Brickson-UI on: id=PAD"))

    # The UI tests starting before the Mac has settled (the wait dropped,
    # or moved before the build or after the tests), or the wait's own
    # words kept out of the log, fails this test. The tests' first minutes
    # are when a simulator that has just started for the first time keeps
    # GitHub's Mac busiest
    # (docs/log/2026-11-19-ui-tests-wait-for-a-settled-mac.md).
    def test_ui_tests_start_only_after_the_wait_for_the_mac_to_settle(self):
        result = self.ui_run()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.events,
                         ["build-for-testing", "restore", "settle", "test-without-building"])
        # The return comes before the wait: the Mac's load leaves out work
        # in the background band, so on pull request #132's first two CI
        # runs a wait with the simulator still lowered ended at once, and
        # the start-up work then met the tests.
        returned = result.stdout.index("Returned the simulator's processes to normal priority")
        self.assertLess(result.stdout.index("Warm-up:"), returned)
        settled = result.stdout.index("The Mac has settled (fixture).")
        self.assertLess(returned, settled)
        self.assertLess(settled, result.stdout.index("Testing Brickson-UI on: id=PAD"))

    # Testing a simulator whose processes cannot be confirmed back at
    # normal priority, in either mode, or stopping without saying why,
    # fails this test. The tests would run throttled, and a strict limit
    # that ran out there would read as the app's fault (docs/DECISIONS.md,
    # "Tests", 2026-11-22). The simulator is still shut down.
    def test_a_simulator_not_confirmed_back_at_normal_priority_is_not_tested(self):
        os.environ["FIXTURE_LOAD_RESTORE_STATUS"] = "1"
        try:
            for mode in ("ui", "unit"):
                with self.subTest(mode=mode):
                    result = self.ui_run(mode=mode)
                    self.assertEqual(result.returncode, 1, result.stderr)
                    self.assertNotIn("test-without-building", [name for name, _ in actions(result)])
                    self.assertIn("could not be confirmed back at normal priority, so no test runs "
                                  "on it", result.stderr)
                    self.assertEqual(result.simctl[-2:], ["load stop 4242 simulator-load-ipad.txt",
                                                          "simctl shutdown PAD"])
        finally:
            del os.environ["FIXTURE_LOAD_RESTORE_STATUS"]

    # A wait that cannot run (its command fails) stopping the tests, or
    # passing silently, fails this test.
    def test_a_failed_wait_to_settle_is_reported_and_the_tests_still_run(self):
        os.environ["FIXTURE_LOAD_SETTLE_STATUS"] = "1"
        try:
            result = self.ui_run()
        finally:
            del os.environ["FIXTURE_LOAD_SETTLE_STATUS"]
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("could not wait for the Mac to settle", result.stderr)
        self.assertIn(("test-without-building", "id=PAD"), actions(result))

    # Unit tests changing the keyboard or launching the app fails this;
    # so does a unit run that does not wait for the Mac to settle and
    # return the simulator's processes to normal priority before its
    # tests. Held in the background until then, the start-up work would
    # otherwise meet the unit tests at full priority (docs/DECISIONS.md,
    # "Tests", 2026-11-22).
    def test_unit_tests_wait_for_the_mac_and_leave_the_keyboard_and_app_alone(self):
        result = run_script("exit 0", mode="unit", destination=None, devices=IPAD_AND_IPHONE)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([call for call in result.simctl if call.startswith("simctl")],
                         ["simctl boot PAD", "simctl bootstatus PAD -b", "simctl shutdown PAD"])
        self.assertEqual(result.events,
                         ["build-for-testing", "restore", "settle", "test-without-building"])
        self.assertEqual(result.markers, [
            "bootstatus: simulator-load-ipad.txt.claimed",
            "build: simulator-load-ipad.txt.claimed simulator-load-ipad.txt.started"])

    # A failed warm-up that stops the run, or one that passes silently,
    # fails this test.
    def test_a_failed_warm_up_is_reported_and_the_tests_still_run(self):
        os.environ["FIXTURE_LAUNCH_STATUS"] = "1"
        try:
            result = self.ui_run()
        finally:
            del os.environ["FIXTURE_LAUNCH_STATUS"]
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("the warm-up launch failed", result.stderr)
        self.assertIn(("test-without-building", "id=PAD"), actions(result))

    # Testing after a failed build fails this test.
    def test_a_failed_build_is_not_tested(self):
        result = self.ui_run('if [ "$action" = build-for-testing ]; then exit 65; fi')
        self.assertEqual(result.returncode, 65)
        self.assertEqual([name for name, _ in actions(result)], ["build-for-testing"])
        self.assertNotIn("simctl launch PAD fixture.brickson --fresh-test-storage", result.simctl)
        self.assertFalse(any(call.startswith("load settle") for call in result.simctl), result.simctl)


class SimulatorLifecycleTests(unittest.TestCase):
    """Only devices booted by this invocation belong to its cleanup."""

    def phone_run(self, build_body="exit 0", state="Shutdown", **options):
        return run_script(build_body, destination="platform=iOS Simulator,id=PHONE",
                          devices={runtime("27.1"): [device("iPhone 17", "PHONE", state=state)]},
                          **options)

    # Omitting shutdown or waiting until both families finish fails this.
    def test_each_owned_device_stops_before_the_next_family_boots(self):
        result = run_script("exit 0", destination=None, devices=IPAD_AND_IPHONE)
        self.assertEqual(result.returncode, 0, result.stderr)
        lifecycle = [call for call in result.simctl if call.startswith(
            ("simctl boot ", "simctl shutdown "))]
        self.assertEqual(lifecycle, ["simctl boot PAD", "simctl shutdown PAD",
                                     "simctl boot PHONE", "simctl shutdown PHONE"])

    # Early returns after boot must still release only the owned device.
    def test_owned_device_stops_after_preparation_build_test_and_summary_failures(self):
        cases = [
            ("exit 0", {"bootstatus_status": 70}, 1),
            ('if [ "$action" = build-for-testing ]; then exit 65; fi', {}, 65),
            ('if [ "$action" = test-without-building ]; then exit 66; fi', {}, 66),
            ("exit 0", {"test_summary": None}, 1),
        ]
        for body, options, status in cases:
            with self.subTest(body=body, options=options):
                result = self.phone_run(body, **options)
                self.assertEqual(result.returncode, status, result.stderr)
                self.assertEqual(result.simctl.count("simctl shutdown PHONE"), 1)
                self.assertEqual(result.simctl[-1], "simctl shutdown PHONE")

    # A device already starting/running may belong to another session.
    def test_preexisting_device_is_waited_for_but_never_booted_or_stopped(self):
        for state in ("Booted", "Booting"):
            with self.subTest(state=state):
                result = self.phone_run(state=state)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("simctl bootstatus PHONE -b", result.simctl)
                self.assertNotIn("simctl boot PHONE", result.simctl)
                self.assertNotIn("simctl shutdown PHONE", result.simctl)

    # A boot that fails never gives this invocation ownership of the
    # device: its watcher, started before the boot, is never claimed, so it
    # pauses and lowers nothing there, and it is stopped.
    def test_failed_boot_does_not_claim_or_shutdown_the_device(self):
        result = self.phone_run(boot_status=70)
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("simctl shutdown PHONE", result.simctl)
        self.assertEqual(result.invocations, 0)
        self.assertFalse(any(call.startswith("load restore") for call in result.simctl), result.simctl)
        self.assertEqual((result.markers, result.markers_left), ([], []))
        self.assertIn("load stop 4242 simulator-load-destination.txt", result.simctl)

    # Ignoring cleanup errors can start two simulators and cause UI timeouts.
    def test_failed_shutdown_fails_the_run_and_does_not_start_another_family(self):
        for body, expected in (("exit 0", 1),
                               ('if [ "$action" = test-without-building ]; then exit 65; fi', 65)):
            with self.subTest(body=body):
                result = run_script(body, destination=None, devices=IPAD_AND_IPHONE,
                                    shutdown_status=70)
                self.assertEqual(result.returncode, expected, result.stderr)
                self.assertEqual(result.simctl.count("simctl shutdown PAD"), 1)
                self.assertNotIn("simctl boot PHONE", result.simctl)
                self.assertNotIn(("build-for-testing", "id=PHONE"), actions(result))
                self.assertIn("Could not shut down simulator PAD", result.stderr)
                self.assertNotIn("All UI tests passed.", result.stdout)


    # simctl refuses to shut down a simulator that has already stopped
    # (CoreSimulator error 405, "Unable to shutdown device in current
    # state: Shutdown"). On GitHub's iPhone on 2026-11-16 a run passed
    # every test and then failed there. Counting that refusal as a failed
    # clean-up, or no longer trying to shut the simulator down, fails this
    # test; a simulator still running after a failed shutdown fails the
    # run (above).
    def test_a_simulator_that_already_shut_down_counts_as_cleaned_up(self):
        result = run_script("exit 0", destination=None, devices=IPAD_AND_IPHONE,
                            shutdown_status=149, shutdown_leaves="Shutdown")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.simctl.count("simctl shutdown PAD"), 1)
        self.assertEqual(result.simctl.count("simctl shutdown PHONE"), 1)
        self.assertIn("simctl boot PHONE", result.simctl)
        self.assertIn("Simulator PAD had already shut down.", result.stdout)
        self.assertNotIn("Could not shut down", result.stderr)
        self.assertIn("All UI tests passed.", result.stdout)


class UITestPartTests(unittest.TestCase):
    """CI runs the UI tests in parts, each on a machine of its own
    (scripts/ui-test-parts.py; docs/DECISIONS.md, "Tests"). Every UI test
    class runs in exactly one part, and a part changes only which classes
    the test run runs."""

    def ipad_run(self, part=None, mode="ui", **options):
        return run_script("exit 0", mode=mode, destination=None, family="ipad",
                          devices={runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PAD")]},
                          part=part, **options)

    @staticmethod
    def parts_module():
        spec = importlib.util.spec_from_file_location(
            "ui_test_parts", SCRIPT.with_name("ui-test-parts.py"))
        module = importlib.util.module_from_spec(spec)
        writes, sys.dont_write_bytecode = sys.dont_write_bytecode, True
        try:
            spec.loader.exec_module(module)
        finally:
            sys.dont_write_bytecode = writes
        return module

    # Leaving a class out of every part, naming it in two, or a part that
    # names no class, fails this test: the parts together are every UI test
    # class, each once.
    def test_every_ui_test_class_runs_in_exactly_one_part(self):
        parts = self.parts_module()
        self.assertEqual(parts.problems(), [])
        classes = parts.test_classes()
        self.assertGreaterEqual(len(classes), 10, classes)
        count = len(parts.PARTS) + 1
        runs = {name: 0 for name in classes}
        for number in range(1, count + 1):
            words = parts.arguments(number)
            only = {w.split("/", 1)[1] for w in words if w.startswith("-only-testing:")}
            skip = {w.split("/", 1)[1] for w in words if w.startswith("-skip-testing:")}
            self.assertFalse(only and skip, words)
            ran = only if only else classes - skip
            self.assertTrue(ran, f"Part {number} runs nothing.")
            for name in ran:
                runs[name] += 1
        self.assertEqual({name: n for name, n in runs.items() if n != 1}, {})

    # A misspelled class (which would run in no part), a class named
    # twice, or naming every class (leaving the last part empty) is
    # reported; accepting any of them fails this test.
    def test_unsound_parts_are_reported(self):
        parts = self.parts_module()
        classes = sorted(parts.test_classes())
        cases = {
            "misspelled": ((("SettingTests",),), "not a UI test class"),
            "twice": (((classes[0],), (classes[0],)), "more than one part"),
            "empty": (((),), "names no class"),
            "all named": ((tuple(classes),), "would run nothing"),
        }
        for case, (named, words) in cases.items():
            with self.subTest(case=case):
                found = parts.problems(named)
                self.assertTrue(any(words in line for line in found), found)

    # LibraryTests audits a screen with the keyboard up and must run after
    # KeyboardProbeTests, in the same part, as in the full run (the
    # keyboard's suggestion bar is empty the first time it shows, and the
    # audit fails on it). Parting them, or a rule whose earlier class sorts
    # after the later one, fails this test unless it is reported.
    def test_a_class_parted_from_the_class_it_runs_after_is_reported(self):
        parts = self.parts_module()
        self.assertEqual(parts.RUNS_AFTER, {"LibraryTests": "KeyboardProbeTests"})
        cases = {
            "parted": ((("LibraryTests",),), None),
            "parted the other way": ((("KeyboardProbeTests",),), None),
            "earlier sorts after": ((("LibraryTests", "KeyboardProbeTests"),),
                                    {"KeyboardProbeTests": "LibraryTests"}),
        }
        for case, (named, rule) in cases.items():
            with self.subTest(case=case):
                found = parts.problems(named, runs_after=rule)
                self.assertTrue(any("must run after" in line for line in found), found)
        self.assertFalse([line for line in
                          parts.problems((("LibraryTests", "KeyboardProbeTests"),))
                          if "must run after" in line])

    # project.yml builds every Swift file under BricksonUITests, folders
    # inside it too; reading only the top folder fails this test (a class
    # in a folder would be missing from the last part's description, and
    # naming it in a part would be refused).
    def test_classes_in_folders_inside_the_ui_tests_count(self):
        parts = self.parts_module()
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            (folder / "Home").mkdir()
            (folder / "TopTests.swift").write_text("final class TopTests: XCTestCase {}\n")
            (folder / "Home" / "InnerTests.swift").write_text(
                "final class InnerTests: XCTestCase {}\n")
            self.assertEqual(parts.test_classes(folder), {"TopTests", "InnerTests"})
            self.assertEqual(parts.problems((("InnerTests",),), folder), [])
            self.assertIn("InnerTests", parts.describe(2, (("TopTests",),), folder))

    # Passing a part's classes to the build, or none to the test run,
    # fails this test; so does a part that keeps the full run's bundle.
    def test_a_named_part_runs_only_its_classes(self):
        parts = self.parts_module()
        result = self.ipad_run(part="1")
        self.assertEqual(result.returncode, 0, result.stderr)
        build, test = (arguments_of(call) for call in result.calls)
        self.assertEqual(build[-1], "build-for-testing")
        self.assertFalse([w for w in build if w.startswith(("-only-testing", "-skip-testing"))])
        expected = [f"-only-testing:BricksonUITests/{name}" for name in parts.PARTS[0]]
        self.assertEqual([w for w in test if w.startswith(("-only-testing", "-skip-testing"))],
                         expected)
        bundle = test[test.index("-resultBundlePath") + 1]
        self.assertTrue(bundle.endswith("TestResults/ui-ipad-part1.xcresult"), bundle)
        self.assertIn("load start PAD claiming simulator-load-ipad-part1.txt", result.simctl)
        self.assertIn("UI tests, part 1 of", result.stdout)
        self.assertIn("All UI tests in part 1 passed.", result.stdout)

    # The last part runs every class the others do not name: dropping one
    # of their names from its skips, or running it by name, fails this test.
    def test_the_last_part_runs_every_class_the_others_do_not_name(self):
        parts = self.parts_module()
        last = str(len(parts.PARTS) + 1)
        result = self.ipad_run(part=last)
        self.assertEqual(result.returncode, 0, result.stderr)
        test = arguments_of(result.calls[-1])
        expected = [f"-skip-testing:BricksonUITests/{name}"
                    for part in parts.PARTS for name in part]
        self.assertEqual([w for w in test if w.startswith(("-only-testing", "-skip-testing"))],
                         expected)

    # Without a part every class runs: a filter there fails this test.
    def test_without_a_part_every_class_runs(self):
        result = self.ipad_run()
        self.assertEqual(result.returncode, 0, result.stderr)
        for call in result.calls:
            self.assertFalse([w for w in arguments_of(call)
                              if w.startswith(("-only-testing", "-skip-testing"))], call)
        test = arguments_of(result.calls[-1])
        self.assertTrue(test[test.index("-resultBundlePath") + 1].endswith("ui-ipad.xcresult"))
        self.assertIn("All UI tests passed.", result.stdout)

    # A part that does not exist, or a part of the unit tests, stops the
    # run before anything is built or started; running anything fails
    # this test.
    def test_an_unknown_part_or_a_part_of_the_unit_tests_is_refused(self):
        for part, mode in (("0", "ui"), ("9", "ui"), ("two", "ui"), ("1", "unit")):
            with self.subTest(part=part, mode=mode):
                result = self.ipad_run(part=part, mode=mode)
                self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
                self.assertEqual(result.invocations, 0)
                self.assertEqual(result.simctl, [])


class UITestWaitTests(unittest.TestCase):
    """Every wait in the UI tests goes through BricksonUITests/Waiting.swift,
    with a limit from UIWait.swift that stretches on CI
    (scripts/ui-test-waits.py; docs/DECISIONS.md, "Tests")."""

    @staticmethod
    def waits_module():
        spec = importlib.util.spec_from_file_location(
            "ui_test_waits", SCRIPT.with_name("ui-test-waits.py"))
        module = importlib.util.module_from_spec(spec)
        writes, sys.dont_write_bytecode = sys.dont_write_bytecode, True
        try:
            spec.loader.exec_module(module)
        finally:
            sys.dont_write_bytecode = writes
        return module

    def problems_in(self, files):
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            for name, text in files.items():
                (folder / name).write_text(textwrap.dedent(text))
            return self.waits_module().problems(folder)

    # A bare wait added anywhere in the UI tests fails this test.
    def test_the_ui_tests_wait_only_through_the_helpers(self):
        self.assertEqual(self.waits_module().problems(), [])

    # Dropping any pattern from the check lets its wait through and fails
    # here: each line is one way XCTest, Foundation or Swift can wait for a
    # number of seconds.
    def test_each_kind_of_bare_wait_is_found(self):
        bare = [
            "XCTAssertTrue(button.waitForExistence(timeout: 5))",
            "_ = button.waitForExistence(timeout: limit)",
            "_ = button.waitForNonExistence(timeout: limit)",
            "_ = XCTWaiter.wait(for: [seen], timeout: limit)",
            "await fulfillment(of: [seen], timeout: limit)",
            "waitForExpectations(timeout: limit)",
            "wait(for: [seen], timeout: limit)",
            "_ = button.wait(for: \\.isHittable, toEqual: true, timeout: limit)",
            "let seen = expectation(for: shown, evaluatedWith: button)",
            "let seen = XCTNSPredicateExpectation(predicate: shown, object: button)",
            "sleep(2)",
            "usleep(500)",
            "Thread.sleep(forTimeInterval: pause)",
            "try await Task.sleep(for: pause)",
            "RunLoop.current.run(until: end)",
            "let end = clock.now + .seconds(5)",
            "let end = Date().addingTimeInterval(pause)",
            'XCTFail("seen: \\(button.waitForExistence(timeout: 1))")',
        ]
        for line in bare:
            with self.subTest(line=line):
                found = self.problems_in({"SomeTests.swift": f"func test() {{\n    {line}\n}}\n"})
                self.assertEqual(len(found), 1, found)
                self.assertTrue(found[0].startswith("SomeTests.swift:2: "), found)

    # Reading comments, the words of strings or a gesture's own length as a
    # wait, or the named strict limit, fails here: none of them waits.
    def test_comments_strings_gestures_and_the_helpers_waits_are_not_bare(self):
        found = self.problems_in({"SomeTests.swift": """\
            // _ = button.waitForExistence(timeout: 5)
            /* sleep(1) /* nested */ Thread.sleep(forTimeInterval: 1) */
            XCTFail("waitForExistence(timeout: 5) ran out after sleep(2)")
            let words = \"\"\"
                XCTWaiter.wait(for: [seen], timeout: 3)
                \"\"\"
            button.press(forDuration: 1.2)
            button.press(forDuration: 0.1, thenDragTo: other, withVelocity: .slow, thenHoldForDuration: 1)
            waitToAppear(button, "Settings did not open")
            waitUntil(within: .strict(seconds: 10), "Again stayed off") { again.isEnabled }
            _ = appears(message, within: .observation)
            """})
        self.assertEqual(found, [])

    # Reading one line at a time (a wait whose arguments run onto the next
    # line), counting one wait per line, not reading the code inside a raw
    # string's interpolation, or reading a raw string's words as code, fails
    # here.
    def test_waits_over_several_lines_beside_another_or_in_raw_strings_are_found(self):
        over_lines = self.problems_in({"SomeTests.swift": """\
            func test() {
                wait(
                    for: [seen],
                    timeout: limit
                )
            }
            """})
        self.assertEqual(over_lines, ["SomeTests.swift:2: XCTest's waiter; wait with Waiting.swift "
                                      "and a UIWait limit"])
        split_call = self.problems_in({"SomeTests.swift": """\
            func test() {
                _ = button.waitForExistence
                    (timeout: limit)
            }
            """})
        self.assertEqual(split_call, ["SomeTests.swift:2: XCTest's own wait for an element; wait with "
                                      "Waiting.swift and a UIWait limit"])
        both = "XCTAssertTrue(a.waitForExistence(timeout: 1) && b.waitForExistence(timeout: 1))\n"
        self.assertEqual(len(self.problems_in({"SomeTests.swift": both})), 2)
        raw = self.problems_in({"SomeTests.swift": """\
            func test() {
                XCTFail(#"a \\" sleep(1) \\(sleep(1))"#)
                XCTFail(#"seen: \\#(button.waitForExistence(timeout: 1))"#)
            }
            """})
        self.assertEqual(len(raw), 1, raw)
        self.assertTrue(raw[0].startswith("SomeTests.swift:3: "), raw)

    # Checking the helpers themselves fails here. Only the helpers at the
    # top of the folder are exempt, not another file with the same name.
    def test_only_the_helpers_wait_directly(self):
        two = "button.waitForExistence(timeout: 5)\nsleep(1)\n"
        self.assertEqual(self.problems_in({"Waiting.swift": two, "UIWait.swift": two}), [])
        with tempfile.TemporaryDirectory() as directory:
            nested = Path(directory) / "Probes"
            nested.mkdir()
            (nested / "Waiting.swift").write_text(two)
            found = self.waits_module().problems(Path(directory))
        self.assertEqual(found, ["Probes/Waiting.swift:1: XCTest's own wait for an element; wait with "
                                 "Waiting.swift and a UIWait limit",
                                 "Probes/Waiting.swift:2: a sleep; wait with Waiting.swift and a UIWait limit"])

    def test_the_check_exits_with_a_failure_when_it_finds_one(self):
        result = subprocess.run([sys.executable, "-I", str(SCRIPT.with_name("ui-test-waits.py"))],
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("Every UI test wait goes through Waiting.swift.", result.stdout)
        module = self.waits_module()
        with mock.patch.object(module, "problems", return_value=["SomeTests.swift:2: a sleep"]), \
                contextlib.redirect_stdout(io.StringIO()) as out, \
                contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(module.main(), 1)
        self.assertIn("SomeTests.swift:2: a sleep", out.getvalue())

    def scale_run(self, mode="ui", **options):
        return run_script(
            'if [ "$action" = test-without-building ]; then\n'
            '    echo "scale ${TEST_RUNNER_BRICKSON_UI_WAIT_SCALE-unset}" >> "$RUNNER_EVENTS"\n'
            'fi', mode=mode, **options)

    # Not passing the scale to the test runner, passing it on a Mac, or
    # ignoring a chosen one fails here; so does a scale that reaches the
    # build rather than the test run.
    def test_the_ui_tests_get_three_times_their_limits_on_ci_only(self):
        for on_ci, chosen, expected in [(True, None, "3"), (False, None, "1"),
                                        (True, "2", "2"), (False, "4", "4")]:
            with self.subTest(on_ci=on_ci, chosen=chosen):
                result = self.scale_run(on_ci=on_ci, wait_scale=chosen)
                self.assertEqual(result.returncode, 0, result.stderr)
                scales = [event for event in result.events if event.startswith("scale ")]
                self.assertEqual(scales, [f"scale {expected}"], result.events)
                self.assertIn(f"UI test waits: a scale of {expected} asked for", result.stdout)

    # Renaming the variable on one side only leaves the UI tests at their
    # normal limits on CI, silently; this test fails instead.
    def test_the_script_and_the_tests_name_the_same_variable(self):
        swift = (UI_TESTS / "UIWait.swift").read_text()
        name = re.search(r'static let scaleVariable = "([A-Z_]+)"', swift)
        self.assertIsNotNone(name)
        script = SCRIPT.read_text()
        self.assertIn(f'export TEST_RUNNER_{name.group(1)}="$ui_wait_scale"', script)
        self.assertIn(f"${{{name.group(1)}:-}}", script)


class WatcherTests(unittest.TestCase):
    """test.sh watches each simulator it tests on with
    scripts/simulator-load.py from before it starts, pausing the
    lock-screen wallpaper extensions and lowering its processes only on a
    simulator it started itself, and only once it has, and stops the
    watcher before the simulator in every way a run can end
    (docs/log/2026-11-03-ui-test-stall.md,
    docs/log/2026-11-22-simulator-start-in-the-background.md)."""

    def phone_run(self, build_body="exit 0", state="Shutdown", mode="ui", **options):
        return run_script(build_body, mode=mode, destination="platform=iOS Simulator,id=PHONE",
                          devices={runtime("27.1"): [device("iPhone 17", "PHONE", state=state)]},
                          **options)

    def load_calls(self, result):
        return [call for call in result.simctl
                if call.startswith(("load start ", "load stop ", "simctl boot ", "simctl shutdown "))]

    # Pausing or lowering processes of a simulator someone else started,
    # claiming it, or returning its processes (a run that never lowered
    # them has nothing to return), or not doing so on one this run
    # started, in either mode, fails this test.
    def test_wallpaper_extensions_are_paused_only_on_a_simulator_this_run_started(self):
        for mode in ("ui", "unit"):
            for state, expected in (("Shutdown", "claiming"), ("Booted", "watching")):
                with self.subTest(mode=mode, state=state):
                    result = self.phone_run(state=state, mode=mode)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertIn(f"load start PHONE {expected} simulator-load-destination.txt",
                                  result.simctl)
                    self.assertIn("load stop 4242 simulator-load-destination.txt", result.simctl)
                    self.assertIn("Processor time the simulator's processes used while watched",
                                  result.stdout)
                    owned = state == "Shutdown"
                    self.assertEqual(result.markers[0], "bootstatus: simulator-load-destination.txt"
                                     ".claimed" if owned else "bootstatus:")
                    self.assertEqual(
                        "load restore PHONE 4242 simulator-load-destination.txt" in result.simctl, owned)
                    self.assertIn("load settle simulator-load-destination.txt", result.simctl)

    # A watcher left running after its simulator stops, or started after
    # the simulator, which leaves its first minutes out of the record,
    # fails this test; so does one claimed when the simulator did not
    # finish starting.
    def test_the_watcher_stops_before_the_simulator_however_the_run_ends(self):
        cases = [
            ('if [ "$action" = build-for-testing ]; then exit 65; fi', {}, 65),
            ('if [ "$action" = test-without-building ]; then exit 66; fi', {}, 66),
            ("exit 0", {"test_summary": None}, 1),
            # Interrupted, as by Control-C or a cancelled CI job: the test
            # run's pid, given to the watcher, is the script itself.
            ('if [ "$action" = test-without-building ]; then kill -TERM "$(cat "$RUNNER_LOAD_PARENT")"; fi',
             {}, 143),
        ]
        for body, options, status in cases:
            with self.subTest(body=body, options=options):
                result = self.phone_run(body, **options)
                self.assertEqual(result.returncode, status, result.stderr)
                self.assertEqual(self.load_calls(result), [
                    "load start PHONE claiming simulator-load-destination.txt", "simctl boot PHONE",
                    "load stop 4242 simulator-load-destination.txt", "simctl shutdown PHONE"])
                self.assertEqual(result.markers[0],
                                 "bootstatus: simulator-load-destination.txt.claimed")
        result = self.phone_run(bootstatus_status=70)
        self.assertEqual(self.load_calls(result), [
            "load start PHONE claiming simulator-load-destination.txt", "simctl boot PHONE",
            "load stop 4242 simulator-load-destination.txt", "simctl shutdown PHONE"])
        # Claimed when the boot succeeded, never said to have started, and
        # its files gone with it.
        self.assertEqual(result.markers, ["bootstatus: simulator-load-destination.txt.claimed"])
        self.assertEqual(result.markers_left, [])

    # A watcher that cannot start stopping the tests, or passing silently,
    # fails this test.
    def test_a_watcher_that_does_not_start_is_reported_and_the_tests_still_run(self):
        os.environ["FIXTURE_LOAD_START_STATUS"] = "1"
        try:
            result = self.phone_run()
        finally:
            del os.environ["FIXTURE_LOAD_START_STATUS"]
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("the simulator watcher did not start", result.stderr)
        self.assertIn(("test-without-building", "id=PHONE"), actions(result))
        self.assertFalse(any(call.startswith("load stop") for call in result.simctl))
        self.assertEqual(result.markers, ["bootstatus:", "build:"])
        # Nothing was lowered, and the return is still made and checked.
        self.assertIn("load restore PHONE simulator-load-destination.txt", result.simctl)


class EvidenceTests(unittest.TestCase):
    """What a run leaves behind: the tools that made it, a result bundle
    per simulator, and how many tests ran."""

    def unit_run(self, **options):
        return run_script("exit 0", mode="unit", destination=None,
                          devices={runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PAD")]},
                          **options)

    # Removing the version lines fails this test.
    def test_the_tool_versions_are_printed(self):
        result = self.unit_run()
        self.assertIn("Xcode: Xcode 99.1 Build version 99A1", result.stdout)
        self.assertIn("XcodeGen: Version: 9.9.9", result.stdout)

    # Arguments after the mode lost, or placed after the action (where
    # xcodebuild reads them as another action), fail this test.
    def test_extra_arguments_reach_the_build_and_the_test_run(self):
        only = "-only-testing:BricksonTests/PaletteTests/theContrastFormulaMatchesWCAG()"
        result = self.unit_run(arguments=(only,))
        self.assertEqual(result.returncode, 0, result.stderr)
        for call in result.calls:
            words = arguments_of(call)
            self.assertIn(only, words)
            self.assertLess(words.index(only), len(words) - 1)

    # Keeping an earlier run's bundle (xcodebuild refuses to write over it)
    # or naming bundles so the iPad and iPhone overwrite each other fails
    # this test.
    def test_each_run_writes_a_fresh_result_bundle_per_simulator(self):
        result = self.unit_run()
        self.assertFalse(result.stale_bundle_kept)
        test_run = arguments_of(result.calls[-1])
        bundle = test_run[test_run.index("-resultBundlePath") + 1]
        self.assertTrue(bundle.endswith("TestResults/unit-ipad.xcresult"), bundle)
        self.assertNotIn("-resultBundlePath", arguments_of(result.calls[0]))

    # Not reporting the count fails this test.
    def test_the_number_of_tests_is_printed(self):
        result = self.unit_run(test_summary=summary(3))
        self.assertIn("3 tests ran on iPad Pro 13-inch (M5) (iOS Simulator 27.1): "
                      "3 passed, 0 failed, 0 skipped, 0 expected failures.", result.stdout)

    # A filter that matches nothing reports success from xcodebuild; letting
    # that through fails this test.
    def test_a_run_in_which_no_test_ran_fails(self):
        result = self.unit_run(test_summary=summary(0))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("No tests ran.", result.stderr)
        self.assertNotIn("All unit tests passed.", result.stdout)

    # Returning a test failure before counting hides how far the run got,
    # and fails this test.
    def test_a_failed_run_still_reports_its_count(self):
        result = run_script('if [ "$action" = test-without-building ]; then exit 65; fi',
                            mode="unit", destination=None,
                            devices={runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PAD")]},
                            test_summary=summary(3, failed=1))
        self.assertEqual(result.returncode, 65)
        self.assertIn("3 tests ran on iPad Pro 13-inch (M5)", result.stdout)
        self.assertIn("2 passed, 1 failed", result.stdout)

    # A green run whose summary cannot be read shows no evidence that any
    # test ran; passing it fails this test.
    def test_an_unreadable_summary_fails_the_run(self):
        result = self.unit_run(test_summary=None)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("could not read the test summary", result.stderr)
        self.assertNotIn("All unit tests passed.", result.stdout)

    # Likewise a summary without a count; passing it fails this test.
    def test_a_summary_without_a_count_fails_the_run(self):
        result = self.unit_run(test_summary=json.dumps({"passedTests": 3}))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("the test summary has no test count", result.stderr)

    # Removing the earlier bundle only just before testing leaves it in
    # place when the build fails, where it reads as this run's result, and
    # fails this test.
    def test_a_failed_build_leaves_no_earlier_result_bundle(self):
        result = run_script('if [ "$action" = build-for-testing ]; then exit 65; fi',
                            mode="unit", destination=None,
                            devices={runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PAD")]})
        self.assertEqual(result.returncode, 65)
        self.assertFalse(result.stale_bundle_kept)
        self.assertFalse(result.stale_record_kept)


class DeviceBuildTests(unittest.TestCase):
    """`scripts/test.sh device` builds for a real device: signed when
    project.yml names a team, otherwise unsigned, and says so."""

    # Signing without a team (the build fails for everyone without the
    # owner's account) or saying nothing about it fails this test.
    def test_without_a_team_the_build_is_unsigned_and_says_so(self):
        result = run_script("exit 0", mode="device", destination=None)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("No DEVELOPMENT_TEAM", result.stdout)
        self.assertEqual(len(result.calls), 1)
        words = arguments_of(result.calls[0])
        self.assertEqual(words[-1], "build")
        self.assertIn("CODE_SIGNING_ALLOWED=NO", words)
        self.assertEqual(words[words.index("-destination") + 1], "generic/platform=iOS")

    # Turning signing off when a team is set fails this test.
    def test_with_a_team_the_build_is_signed(self):
        result = run_script("exit 0", mode="device", destination=None, team="TEAM123456")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("CODE_SIGNING_ALLOWED=NO", arguments_of(result.calls[0]))
        self.assertNotIn("No DEVELOPMENT_TEAM", result.stdout)

    # Treating an unknown mode as unit tests fails this test.
    def test_an_unknown_mode_is_refused(self):
        result = run_script("exit 0", mode="uii", destination=None)
        self.assertEqual(result.returncode, 2)
        self.assertIn('Unknown mode "uii"', result.stderr)
        self.assertEqual(result.invocations, 0)


class StringCatalogTests(unittest.TestCase):
    """After a unit-test build, the String Catalog is brought up to date from
    the strings the compiler found: written on a Mac, checked on CI."""

    def unit_run(self, **options):
        return run_script("exit 0", mode="unit", destination=None,
                          devices={runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PAD")]},
                          **options)

    # Failing a catalog that matches the code fails this test.
    def test_a_catalog_that_matches_the_code_passes(self):
        result = self.unit_run()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("String Catalog: up to date with the code.", result.stdout)
        self.assertEqual(result.catalog, CATALOG)

    # Passing a stale catalog on CI, hiding what differs, or skipping the
    # tests because of it fails this test.
    def test_on_ci_a_stale_catalog_fails_shows_the_difference_and_still_tests(self):
        result = self.unit_run(synced_catalog=SYNCED_CATALOG, on_ci=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("does not match the code", result.stderr)
        self.assertIn('+    "Yes" : {', result.stderr)
        self.assertIn(("test-without-building", "id=PAD"), actions(result))
        self.assertEqual(result.catalog, CATALOG)
        self.assertNotIn("All unit tests passed.", result.stdout)

    # Leaving the catalog stale on a Mac, or failing the run there, fails
    # this test.
    def test_on_a_mac_a_stale_catalog_is_updated_in_place(self):
        result = self.unit_run(synced_catalog=SYNCED_CATALOG, on_ci=False)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.catalog, SYNCED_CATALOG)
        self.assertIn("Commit it with your change.", result.stdout)

    # A build that emitted no strings (SWIFT_EMIT_LOC_STRINGS turned off,
    # say) passing the check unchecked fails this test.
    def test_no_strings_from_the_build_fails(self):
        result = self.unit_run(strings=False)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("left no strings for the String Catalog", result.stderr)

    # Ignoring a failed sync fails this test.
    def test_a_failed_sync_fails(self):
        result = self.unit_run(sync_status=64)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("could not bring the String Catalog up to date", result.stderr)

    # Checking the catalog twice per change (it is the same app build) fails
    # this test.
    def test_ui_runs_leave_the_catalog_alone(self):
        result = run_script("exit 0", destination=None, family="ipad",
                            synced_catalog=SYNCED_CATALOG,
                            devices={runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PAD")]})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn("xcstringstool sync", result.simctl)


class CoverageTests(unittest.TestCase):
    """Unit runs print how much of the app's code the tests ran."""

    def unit_run(self, **options):
        return run_script("exit 0", mode="unit", destination=None,
                          devices={runtime("27.1"): [device("iPad Pro 13-inch (M5)", "PAD")]},
                          **options)

    # Dropping the coverage line fails this test.
    def test_the_apps_coverage_is_printed(self):
        result = self.unit_run()
        self.assertIn("Code coverage: the unit tests ran 45.7% of the app's lines (457 of 1000).",
                      result.stdout)

    # Failing a green run because coverage could not be read, or saying
    # nothing about it, fails this test.
    def test_unreadable_coverage_only_warns(self):
        result = self.unit_run(coverage=None)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("could not read code coverage", result.stderr)


# A stand-in for the Mac's process calls (simulator-load.py's
# ProcessFile): a JSON file the watcher reads afresh for each reading.
RUNTIME_ROOT = ("/Library/Developer/CoreSimulator/Volumes/iOS_24A/Library/Developer/CoreSimulator/"
                "Profiles/Runtimes/iOS 27.0.simruntime/Contents/Resources/RuntimeRoot")
LAUNCHD_SIM = "/Library/Developer/PrivateFrameworks/CoreSimulator.framework/Resources/bin/launchd_sim"
DEVICES = "/Users/runner/Library/Developer/CoreSimulator/Devices"
EXTENSIONS = f"{RUNTIME_ROOT}/System/Library/ExtensionKit/Extensions"


def launchd_sim_arguments(device):
    return [LAUNCHD_SIM, f"{DEVICES}/{device}/data/var/run/launchd_bootstrap.plist"]


def process_table(times, ticks=0, ended=(), without=(), extra=(), refuse=(), priorities=None):
    """Two simulators, PAD (launchd_sim 100) and OTHER (200), and the Mac,
    with each process's processor time in seconds and the processors'
    busy ticks. A process in `ended` ended before its details were read;
    one in `without` is not listed; `extra` adds rows, each of which may
    end with its priority and its threads running; `priorities` gives a
    listed process another priority than 31; one in `refuse` cannot have
    its priority changed."""
    rows = [
        (1, 0, "S", "/sbin/launchd", None),
        (100, 1, "S", LAUNCHD_SIM, launchd_sim_arguments("PAD")),
        (110, 100, "S", f"{RUNTIME_ROOT}/System/Library/CoreServices/SpringBoard.app/SpringBoard", None),
        (120, 100, "S", f"{RUNTIME_ROOT}/System/Library/CoreServices/PosterBoard.app/PosterBoard", None),
        (121, 120, "R", f"{EXTENSIONS}/EmojiPosterExtension.appex/EmojiPosterExtension", None),
        (122, 100, "S", f"{EXTENSIONS}/AegirPoster.appex/AegirPoster", None),
        (123, 100, "T", f"{EXTENSIONS}/PhotosPosterProvider.appex/PhotosPosterProvider", None),
        (200, 1, "S", LAUNCHD_SIM, launchd_sim_arguments("OTHER")),
        (221, 200, "R", f"{EXTENSIONS}/EmojiPosterExtension.appex/EmojiPosterExtension", None),
        (300, 1, "S", "/Applications/Example.app/Contents/MacOS/GradientPosterExtension", None),
    ]
    rows = [row for row in rows if row[0] not in without] + list(extra)
    priorities = priorities or {}
    return json.dumps({"ticks": ticks, "refuse": list(refuse), "processes": [
        [pid, ppid, state, None if pid in ended else times.get(pid, 0.0), path, arguments,
         *(rest or [priorities.get(pid, 31), 0])]
        for pid, ppid, state, path, arguments, *rest in rows]})


def simulator_load():
    """scripts/simulator-load.py as a module, without leaving a
    __pycache__ folder in the checkout."""
    spec = importlib.util.spec_from_file_location(
        "simulator_load", SCRIPT.with_name("simulator-load.py"))
    module = importlib.util.module_from_spec(spec)
    writes, sys.dont_write_bytecode = sys.dont_write_bytecode, True
    try:
        spec.loader.exec_module(module)
    finally:
        sys.dont_write_bytecode = writes
    return module


def wait_for(predicate, seconds=10):
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if predicate():
            return True
        time.sleep(0.05)
    return False


def end(pid):
    try:
        os.kill(pid, signal.SIGKILL)
    except ProcessLookupError:
        pass


class SimulatorLoadTests(unittest.TestCase):
    """scripts/simulator-load.py pauses the lock-screen wallpaper
    extensions of the one simulator it watches and nothing else, records
    the processor time each of its processes used, and never outlives the
    test run (docs/log/2026-11-03-ui-test-stall.md,
    docs/log/2026-11-04-watcher-without-ps.md)."""

    def setUp(self):
        self.module = simulator_load()
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)
        self.processes = self.folder / "processes.json"
        self.times({})
        self.record = self.folder / "record.txt"

    def times(self, times, **options):
        self.processes.write_text(process_table(times, **options))

    def watch(self, pause_posters, **options):
        self.kills, self.now = [], 0.0
        out = self.record.open("w")
        self.addCleanup(out.close)
        self.system = self.module.ProcessFile(str(self.processes))
        return self.module.Watch("PAD", out, pause_posters, self.system,
                                 clock=lambda: self.now,
                                 kill=lambda pid, number: self.kills.append((pid, number)),
                                 **options)

    def changes(self):
        """Each change of priority made so far, in order ("on 100")."""
        return lines(Path(str(self.processes) + ".background"))

    def arguments(self, **options):
        values = dict(udid="PAD", out=str(self.record), pause_posters=True,
                      processes=str(self.processes), parent=os.getpid())
        values.update(options)
        return argparse.Namespace(**values)

    # Matching PosterBoard, pausing another simulator's or the Mac's own
    # processes, pausing one already stopped, or pausing one twice fails
    # this test.
    def test_only_this_simulators_wallpaper_extensions_are_paused_once(self):
        watcher = self.watch(pause_posters=True)
        watcher.sample()
        watcher.sample()
        self.assertEqual(self.kills, [(121, signal.SIGSTOP), (122, signal.SIGSTOP)])
        record = self.record.read_text()
        self.assertIn("paused EmojiPosterExtension (121)", record)
        self.assertIn("paused AegirPoster (122)", record)
        watcher.summary()
        self.assertIn("Paused 2 lock-screen wallpaper extension processes.", self.record.read_text())

    # Each process is listed first and read in detail after, so it can end
    # in between. Pausing or counting one whose details are gone, or
    # raising (the watcher would die without its summary, as it did before
    # Copilot's review of pull request #76), fails this test; so does
    # taking a simulator whose launchd_sim's arguments can no longer be
    # read (it is stopping) for a running one.
    def test_a_process_that_ends_while_it_is_read_is_left_out(self):
        watcher = self.watch(pause_posters=True)
        self.times({110: 1.0}, ended=(121,))
        watcher.sample()
        self.now = 5.0
        self.times({110: 2.0}, ended=(121,))
        watcher.sample()
        self.assertEqual(self.kills, [(122, signal.SIGSTOP)])
        self.assertTrue(self.record.read_text().splitlines()[-1].endswith("| SpringBoard 20%"))
        watcher = self.watch(pause_posters=True)
        self.processes.write_text(process_table({}).replace(
            json.dumps(launchd_sim_arguments("PAD")), "null"))
        watcher.sample()
        self.assertEqual(self.kills, [])
        self.assertIn("the simulator PAD is not running", self.record.read_text())

    # Reading launchd_sim's arguments, which reads that process's own
    # memory, on every reading instead of once, or not finding the
    # simulator again once it has started over under a new launchd_sim,
    # fails this test.
    def test_the_simulator_is_found_once_and_again_after_it_starts_over(self):
        watcher = self.watch(pause_posters=True)
        read = []
        arguments = self.system.arguments
        self.system.arguments = lambda pid: read.append(pid) or arguments(pid)
        watcher.sample()
        watcher.sample()
        self.assertEqual(read, [100])
        restarted = [(150, 1, "S", LAUNCHD_SIM, launchd_sim_arguments("PAD")),
                     (151, 150, "R", f"{EXTENSIONS}/AegirPoster.appex/AegirPoster", None)]
        self.times({}, without=(100, 110, 120, 121, 122, 123), extra=restarted)
        watcher.sample()
        self.assertEqual(read, [100, 200, 150])
        self.assertEqual(self.kills, [(121, signal.SIGSTOP), (122, signal.SIGSTOP),
                                      (151, signal.SIGSTOP)])

    # Leaving the extensions stopped when the watcher stops, resuming any
    # other process, stopping at a process that is already gone, or not
    # naming the ones that had ended fails this test: a simulator that is not shut down after its run (a failed
    # shutdown) would keep its wallpaper extensions stopped (Copilot's
    # review).
    def test_the_paused_extensions_run_again_when_the_watcher_stops(self):
        watcher = self.watch(pause_posters=True)
        watcher.sample()
        gone = []

        def kill(pid, number):
            self.kills.append((pid, number))
            if pid in gone:
                raise ProcessLookupError(pid)

        watcher.kill = kill
        gone.append(121)
        watcher.resume()
        self.assertEqual(self.kills, [(121, signal.SIGSTOP), (122, signal.SIGSTOP),
                                      (121, signal.SIGCONT), (122, signal.SIGCONT)])
        self.assertIn("Resumed 1 of them; 1 had already ended: 121.", self.record.read_text())

    # A watcher that stops without resuming what it paused, or resumes
    # only after "Stopped." (when `stop` no longer waits), fails this test.
    def test_the_watcher_resumes_what_it_paused_before_it_says_stopped(self):
        for number in (signal.SIGTERM, signal.SIGINT):
            self.addCleanup(signal.signal, number, signal.getsignal(number))
        kills = []
        self.assertEqual(self.module.watch(self.arguments(), parent_alive=lambda pid: False,
                                           kill=lambda pid, number: kills.append((pid, number))), 0)
        self.assertEqual(kills, [(121, signal.SIGSTOP), (122, signal.SIGSTOP),
                                 (121, signal.SIGCONT), (122, signal.SIGCONT)])
        lines = self.record.read_text().splitlines()
        self.assertEqual(lines[-1], "Stopped.")
        self.assertIn("Resumed 2 of them.", lines)

    # Pausing anything without --pause-posters fails this test.
    def test_without_pausing_nothing_is_paused(self):
        watcher = self.watch(pause_posters=False)
        watcher.sample()
        watcher.sample()
        self.assertEqual(self.kills, [])

    # Reporting each process's total time instead of the time used since
    # the last line, counting the Mac's or another simulator's processes as
    # this simulator's, counting a new process under an old one's pid as
    # the old one, reading the Mac's busy time from anything but its
    # processors' counters (or tripping when a counter wraps), or a list
    # time that leaves out any part of the reading (listing, the details,
    # the processors' counts), fails this test.
    def test_each_line_reports_the_time_used_since_the_last(self):
        watcher = self.watch(pause_posters=False)

        def taking(call, seconds):
            def slow(*arguments):
                self.now += seconds
                return call(*arguments)
            return slow

        # A reading takes 0.2 s to list, 0.01 s for each of the
        # simulator's six processes and 0.05 s to count: 0.31 s.
        self.system.table = taking(self.system.table, 0.2)
        self.system.details = taking(self.system.details, 0.01)
        self.system.processor_ticks = taking(self.system.processor_ticks, 0.05)
        self.times({121: 60.0, 110: 3660.0, 221: 30.0, 300: 86400.0, 122: 7.0},
                   ticks=2**32 - 250)
        watcher.sample()
        self.now = 5.0
        reused = [(122, 100, "S", f"{EXTENSIONS}/KaleidoscopePoster.appex/KaleidoscopePoster", None)]
        self.times({121: 65.0, 110: 3660.5, 221: 32.5, 300: 86402.5, 122: 1.5},
                   ticks=800, without=(122,), extra=reused)
        watcher.sample()
        line = self.record.read_text().splitlines()[-1]
        # The newcomer under 122 counts 1.5 s over the 5.25 s from the
        # first list, which it was not in, to its own reading: 29%.
        self.assertRegex(line, r" simulator +139% mac +210% load +[\d.]+ list 0\.31 s \| ")
        self.assertTrue(line.endswith("| EmojiPosterExtension 100%, KaleidoscopePoster 29%, "
                                      "SpringBoard 10%"), line)
        watcher.summary()
        self.assertIn("     5.0 s  EmojiPosterExtension", self.record.read_text())

    # A reading reads each process's time at its own moment, and on a
    # starved Mac one reading took 13.67 s (run 41757279440's iPhone).
    # Counting every process over the time between the two lines' ends,
    # as the watcher did until then, put the simulator at 845% of a
    # three-processor Mac in the line after it. Counting a process over
    # anything but the time between its own two readings, or a new one
    # over the time since the last line ended rather than since its list
    # was read, fails this test.
    def test_a_slow_reading_does_not_swell_the_next_line(self):
        watcher = self.watch(pause_posters=False)
        details = self.system.details
        # Processors' worth each one uses, and when it started. The
        # newcomer starts during the first reading, after its list.
        rates, started = {121: 1.0, 124: 0.5}, {121: -100.0, 124: 3.0}
        step = [2.0]

        def reading(pid):
            self.now += step[0]
            found = details(pid)
            if found is None or pid not in rates:
                return found
            return (rates[pid] * (self.now - started[pid]), found[1])

        self.system.details = reading
        # Listed at 0, then its six processes read 2 s apart: 121 at 8,
        # the reading over at 12.
        watcher.sample()
        step[0], self.now = 0.0, 15.0
        newcomer = [(124, 100, "R", f"{EXTENSIONS}/KaleidoscopePoster.appex/KaleidoscopePoster", None)]
        self.times({}, extra=newcomer)
        watcher.sample()
        line = self.record.read_text().splitlines()[-1]
        # 121: 7 s over its own 7 s. 124: 6 s over the 15 s since the list
        # it was not in, the longest it can have run unseen. Over the 3 s
        # since the last line ended they were 233% and 200%.
        self.assertRegex(line, r" simulator +140% ")
        self.assertTrue(line.endswith("| EmojiPosterExtension 100%, KaleidoscopePoster 40%"), line)
        watcher.summary()
        record = self.record.read_text()
        self.assertIn("     7.0 s  EmojiPosterExtension", record)
        self.assertIn("     6.0 s  KaleidoscopePoster", record)

    # A check between lines (a reading made only to find new wallpaper
    # extensions) that misses a new one, writes a line of its own, or
    # moves the time the next line counts from fails this test; so does a
    # "paused" line that does not say how much processor time the
    # extension had used.
    def test_a_check_between_lines_pauses_new_extensions_and_leaves_the_line_alone(self):
        watcher = self.watch(pause_posters=True)
        watcher.sample()
        written = len(self.record.read_text().splitlines())
        self.now = 1.0
        newcomer = [(124, 120, "R", f"{EXTENSIONS}/KaleidoscopePoster.appex/KaleidoscopePoster", None)]
        self.times({124: 2.5}, extra=newcomer)
        watcher.sample(line=False)
        self.assertEqual(self.kills[-1], (124, signal.SIGSTOP))
        lines = self.record.read_text().splitlines()
        self.assertEqual(len(lines), written + 1, lines)
        self.assertRegex(lines[-1], r"\A\d\d:\d\d:\d\d paused KaleidoscopePoster \(124\) "
                                    r"after 2\.5 s of processor time\Z")
        self.now = 5.0
        self.times({124: 2.5, 110: 1.0}, extra=newcomer)
        watcher.sample()
        # Over the five seconds since the last line: counted from the
        # check instead, SpringBoard would be 25% and the newcomer nothing.
        line = self.record.read_text().splitlines()[-1]
        self.assertRegex(line, r" simulator +70% ")
        self.assertTrue(line.endswith("| KaleidoscopePoster 50%, SpringBoard 20%"), line)

    # A simulator that starts while watched gets a line at the first
    # reading that finds it, its processes counted from the reading that
    # found it not running. Raising there (the watcher would stop) or
    # writing no line fails this test.
    def test_a_simulator_that_starts_while_watched_is_counted_from_then(self):
        watcher = self.watch(pause_posters=False)
        self.times({}, without=(100,))
        watcher.sample()
        self.now = 5.0
        self.times({110: 1.0})
        watcher.sample()
        line = self.record.read_text().splitlines()[-1]
        self.assertTrue(line.endswith("| SpringBoard 20%"), line)

    # A check while the simulator is not running writes nothing: saying so
    # every second would bury the record's lines.
    def test_a_check_while_the_simulator_is_not_running_writes_nothing(self):
        watcher = self.watch(pause_posters=True)
        self.times({}, without=(100,))
        watcher.sample()
        watcher.sample(line=False)
        lines = self.record.read_text().splitlines()
        self.assertEqual(len(lines), 1, lines)
        self.assertRegex(lines[0], r"the simulator PAD is not running\Z")

    # While pausing, the watcher looks for new wallpaper extensions every
    # second, between its five-second lines. Looking only when it writes a
    # line, as it did before 2026-11-04, fails this test. The extensions
    # here are this test's own children, since the watcher pauses them for
    # real.
    def test_a_new_extension_is_paused_at_the_next_check_not_the_next_line(self):
        children = [subprocess.Popen(["sleep", "60"]) for _ in range(2)]
        for child in children:
            self.addCleanup(child.wait)
            self.addCleanup(end, child.pid)
        rows = [(child.pid, 100, "S", f"{EXTENSIONS}/{name}.appex/{name}", None)
                for child, name in zip(children, ("AegirPoster", "MercuryPosterExtension"))]

        def stopped(child):
            pid, status = os.waitpid(child.pid, os.WNOHANG | os.WUNTRACED)
            return pid == child.pid and os.WIFSTOPPED(status)

        self.times({}, without=(121, 122), extra=rows[:1])
        started = self.run_script("start", "--udid", "PAD", "--out", str(self.record),
                                  "--parent", str(os.getpid()), "--pause-posters",
                                  "--processes", str(self.processes))
        self.assertEqual(started.returncode, 0, started.stderr)
        pid = int(started.stdout.split()[0])
        self.addCleanup(end, pid)
        self.assertTrue(wait_for(lambda: stopped(children[0])), self.record.read_text())
        self.times({}, without=(121, 122), extra=rows)
        added = time.monotonic()
        self.assertTrue(wait_for(lambda: stopped(children[1])), self.record.read_text())
        self.assertLess(time.monotonic() - added, 3.0, self.record.read_text())
        stop = self.run_script("stop", "--pid", str(pid), "--out", str(self.record))
        self.assertEqual(stop.returncode, 0, stop.stderr)
        self.assertIn("Resumed 2 of them.", self.record.read_text())

    def run_script(self, *arguments):
        return subprocess.run([sys.executable, "-I", str(SCRIPT.with_name("simulator-load.py")),
                               *arguments], capture_output=True, text=True, timeout=60)

    # `start` returning before the watcher is watching, or not seeing that
    # it is, `stop` returning before its summary is written, a first line
    # that does not say when the watcher began, or a summary that does not
    # say how much processor time the watcher itself used, fails this test.
    # (Without --pause-posters: the stand-in's pids may be real processes
    # here.)
    def test_start_waits_for_the_watcher_and_stop_for_its_summary(self):
        started = self.run_script("start", "--udid", "PAD", "--out", str(self.record),
                                  "--parent", str(os.getpid()), "--processes", str(self.processes))
        self.assertEqual(started.returncode, 0, started.stderr)
        self.assertNotIn("has not begun", started.stderr)
        pid = int(started.stdout)
        self.assertRegex(self.record.read_text(), r"\AWatching simulator PAD, from \d\d:\d\d:\d\d\n")
        stopped = self.run_script("stop", "--pid", str(pid), "--out", str(self.record))
        self.assertEqual(stopped.returncode, 0, stopped.stderr)
        self.assertEqual(self.record.read_text().splitlines()[-1], "Stopped.")
        self.assertIn("Processor time the simulator's processes used while watched:", stopped.stdout)
        self.assertRegex(stopped.stdout, r"\nProcessor time the watcher itself used: \d+\.\d s\n")

    # A Mac busy starting a simulator can take longer than `start` waits
    # to start Python: on GitHub's machine (run 41656480638) the iPad's
    # watcher had not written its first line after 15 s, `start` killed
    # it, nothing was paused and the iPad stalled again. Killing a watcher
    # that is still starting, or reporting it as not started, fails this
    # test. (wait=0: the watcher cannot have begun when `start` decides.)
    def test_a_watcher_slow_to_start_is_left_to_start(self):
        printed, errors = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(printed), contextlib.redirect_stderr(errors):
            status = self.module.start(self.arguments(pause_posters=False), wait=0)
        self.assertEqual(status, 0, errors.getvalue())
        pid = int(printed.getvalue())
        self.addCleanup(end, pid)
        self.assertIn("has not begun watching within 0 s; it is left to start", errors.getvalue())
        self.assertTrue(wait_for(
            lambda: self.record.read_text().startswith("Watching simulator PAD, from ")),
            self.record.read_text())
        stopped = self.run_script("stop", "--pid", str(pid), "--out", str(self.record))
        self.assertEqual(stopped.returncode, 0, stopped.stderr)
        self.assertEqual(self.record.read_text().splitlines()[-1], "Stopped.")

    # A watcher that ends before it begins (here its arguments are refused)
    # reported as started, as a watcher left to start would be, fails this
    # test.
    def test_a_watcher_that_ends_before_it_begins_is_reported_as_not_started(self):
        printed, errors = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(printed), contextlib.redirect_stderr(errors):
            status = self.module.start(self.arguments(pause_posters=False, parent="not-a-pid"),
                                       wait=10)
        self.assertEqual(status, 1, errors.getvalue())
        self.assertEqual(printed.getvalue(), "")
        self.assertIn("stopped as it started (status 2)", errors.getvalue())

    # `stop` reporting a watcher that never began (ended by `stop` while
    # still starting) as one that did not finish its record, which hides
    # that nothing was paused, fails this test.
    def test_stop_says_when_the_watcher_never_began(self):
        starting = subprocess.Popen(["/bin/sleep", "30"])
        self.addCleanup(starting.wait)
        self.addCleanup(end, starting.pid)
        self.record.write_text("")
        errors = io.StringIO()
        with contextlib.redirect_stderr(errors):
            status = self.module.stop(argparse.Namespace(pid=starting.pid, out=str(self.record)),
                                      wait=0.5)
        self.assertEqual(status, 1)
        self.assertIn("never began watching, so nothing was paused", errors.getvalue())

    # The watcher's stderr is its record. Opened without appending, an
    # error it writes after its lines (here a process list it cannot
    # parse) lands at the start and overwrites them; that fails this test.
    def test_the_watchers_own_errors_follow_its_lines(self):
        self.processes.write_text("{")
        started = self.run_script("start", "--udid", "PAD", "--out", str(self.record),
                                  "--parent", str(os.getpid()), "--processes", str(self.processes))
        self.assertEqual(started.returncode, 0, started.stderr)
        pid = int(started.stdout)
        self.addCleanup(end, pid)
        self.assertTrue(wait_for(lambda: "JSONDecodeError" in self.record.read_text()),
                        self.record.read_text())
        lines = self.record.read_text().splitlines()
        self.assertTrue(lines[0].startswith("Watching simulator PAD, from "), lines)
        self.assertIn("Traceback (most recent call last):", lines[1:])

    # A watcher that keeps running after the test run is gone (killed, say)
    # would go on pausing processes of simulators other runs start; that
    # fails this test.
    def test_the_watcher_stops_when_the_test_run_is_gone(self):
        gone = subprocess.Popen(["/bin/sh", "-c", "exit 0"])
        gone.wait()
        started = self.run_script("start", "--udid", "PAD", "--out", str(self.record),
                                  "--parent", str(gone.pid), "--processes", str(self.processes))
        self.assertEqual(started.returncode, 0, started.stderr)
        self.assertTrue(wait_for(
            lambda: self.record.read_text().splitlines()[-1:] == ["Stopped."]),
            self.record.read_text())
        self.assertIn(f"The test run ({gone.pid}) is gone.", self.record.read_text())

    # A process list the watcher cannot read must cost it one reading, not
    # the run: an error that escapes ends the watcher, so it pauses nothing
    # more and `stop` finds no summary, and a failure written without its
    # time cannot be placed against the test log. Either fails this test.
    def test_a_process_list_that_cannot_be_read_is_written_down_and_the_watcher_carries_on(self):
        self.processes.unlink()
        for number in (signal.SIGTERM, signal.SIGINT):
            self.addCleanup(signal.signal, number, signal.getsignal(number))
        self.assertEqual(self.module.watch(self.arguments(), parent_alive=lambda pid: False), 0)
        lines = self.record.read_text().splitlines()
        self.assertTrue(any(re.match(r"\d\d:\d\d:\d\d could not read the process list: ", line)
                            and "No such file" in line for line in lines), lines)
        self.assertEqual(lines[-1], "Stopped.")

    # Lowering or pausing anything before the run says it started the
    # simulator, lowering another simulator's or the Mac's own processes,
    # lowering launchd_sim after its processes (one started in between
    # would miss the band), or lowering a process twice fails this test.
    def test_the_simulator_is_lowered_only_once_claimed_and_its_launchd_sim_first(self):
        # A process whose pid is below its launchd_sim's, as a reused pid
        # can be.
        self.times({}, extra=[(90, 100, "S", f"{RUNTIME_ROOT}/usr/libexec/lsd", None)])
        watcher = self.watch(pause_posters=True, background=True, claimed=False)
        watcher.sample()
        self.assertEqual((self.changes(), self.kills), ([], []))
        watcher.claim()
        watcher.sample()
        watcher.sample()
        self.assertEqual(self.changes(), ["on 100", "on 90", "on 110", "on 120", "on 121", "on 122",
                                          "on 123"])
        self.assertEqual(self.kills, [(121, signal.SIGSTOP), (122, signal.SIGSTOP)])
        record = self.record.read_text()
        self.assertRegex(record, r"\d\d:\d\d:\d\d this run started the simulator: pausing its "
                                 r"lock-screen wallpaper extensions and running its processes in "
                                 r"the background until the tests, from when it has started or in "
                                 r"60 s\n")
        self.assertIn("put 7 of the simulator's processes in the background, its launchd_sim first",
                      record)
        watcher.summary()
        self.assertIn("Put 7 of the simulator's processes in the background while it started.",
                      self.record.read_text())

    # Lowering before the simulator has finished starting, while there is
    # still time (held in the band from the boot, a first start on the
    # owner's Mac had not finished after almost seven minutes), or waiting
    # for it longer than a minute after the claim (GitHub's agent kept in
    # touch for the first three minutes or so, and `bootstatus` began up to
    # five minutes after the boot), or not saying which it was, fails this
    # test.
    def test_lowering_waits_for_the_start_or_a_minute_whichever_comes_first(self):
        watcher = self.watch(pause_posters=False, background=True, claimed=False, started=False)
        watcher.claim()
        self.now = 59.0
        watcher.sample()
        self.assertEqual(self.changes(), [])
        watcher.mark_started()
        watcher.sample()
        self.assertEqual(len(self.changes()), 6)
        record = self.record.read_text()
        self.assertRegex(record, r"\d\d:\d\d:\d\d the simulator has finished starting\n")
        self.assertIn("its launchd_sim first (it had started)", record)
        self.processes.with_name("processes.json.background").unlink()
        late = self.watch(pause_posters=False, background=True, claimed=False, started=False)
        late.claim()
        self.now = 59.9
        late.sample()
        self.assertEqual(self.changes(), [])
        self.now = 60.0
        late.sample()
        self.assertEqual(len(self.changes()), 6)
        self.assertIn("its launchd_sim first (60 s after the claim, before it had started)",
                      self.record.read_text())

    # A process that starts after the first batch left at normal priority
    # until the next line, rather than the next check, fails this test.
    def test_a_process_started_after_the_first_batch_is_lowered_at_the_next_check(self):
        watcher = self.watch(pause_posters=False, background=True)
        watcher.sample()
        newcomer = [(124, 120, "S", f"{RUNTIME_ROOT}/usr/libexec/chronod", None)]
        self.times({}, extra=newcomer)
        watcher.sample(line=False)
        self.assertEqual(self.changes()[-1], "on 124")

    # Lowering after `restore` has asked the watcher to stop (the process
    # would run the tests in the background), or the watcher returning
    # processes itself then, which is `restore`'s to do and check, fails
    # this test.
    def test_lowering_stops_when_asked_and_says_so(self):
        watcher = self.watch(pause_posters=False, background=True)
        watcher.sample()
        watcher.stop_lowering()
        self.times({}, extra=[(124, 120, "S", f"{RUNTIME_ROOT}/usr/libexec/chronod", None)])
        watcher.sample()
        watcher.return_lowered()
        self.assertEqual(len(self.changes()), 6)
        self.assertRegex(self.record.read_text(),
                         r"\d\d:\d\d:\d\d stopped putting the simulator's processes in the "
                         r"background \(it had put 6 there\)\n")

    # A watcher that stops before `restore` ran (a failed build, say)
    # leaving the simulator in the background, or saying "Stopped." before
    # it has returned them, fails this test.
    def test_a_watcher_that_stops_first_returns_what_it_lowered(self):
        for number in (signal.SIGTERM, signal.SIGINT, signal.SIGUSR1, signal.SIGUSR2):
            self.addCleanup(signal.signal, number, signal.getsignal(number))
        arguments = self.arguments(pause_posters=False, background=True)
        self.assertEqual(self.module.watch(arguments, parent_alive=lambda pid: False), 0)
        self.assertEqual(self.changes(), ["on 100", "on 110", "on 120", "on 121", "on 122", "on 123",
                                          "off 100", "off 110", "off 120", "off 121", "off 122",
                                          "off 123"])
        lines_ = self.record.read_text().splitlines()
        self.assertIn("Returned 6 of the simulator's processes to normal priority (it had put 6 in "
                      "the background), as the watcher stopped before the tests.", lines_)
        self.assertEqual(lines_[-1], "Stopped.")

    # A watcher that stops first returning only the processes it lowered
    # fails this test: one started under a lowered parent after its last
    # reading took the band from it (CodeRabbit's review).
    def test_a_watcher_that_stops_first_returns_processes_started_since_its_last_reading(self):
        watcher = self.watch(pause_posters=False, background=True)
        watcher.sample()
        self.times({}, extra=[(124, 120, "S", f"{RUNTIME_ROOT}/usr/libexec/chronod", None)])
        watcher.return_lowered()
        self.assertEqual(self.changes()[6:], ["off 100", "off 110", "off 120", "off 121", "off 122",
                                              "off 123", "off 124"])

    # A process whose priority cannot be changed stopping the watcher,
    # passing without a word, or being tried again at every reading fails
    # this test.
    def test_a_process_that_cannot_be_lowered_is_written_down_once(self):
        self.times({}, refuse=(110,))
        watcher = self.watch(pause_posters=False, background=True)
        watcher.sample()
        watcher.sample(line=False)
        self.assertEqual(self.changes(), ["on 100", "on 120", "on 121", "on 122", "on 123"])
        record = self.record.read_text()
        self.assertEqual(record.count("could not put SpringBoard (110) in the background"), 1, record)

    # GitHub's agent's share of a processor, its priority and its threads
    # waiting left out of the line, the agent found by anything but the
    # kernel's names for its programs, or its processes not named once
    # with their priority, fails this test. Where no agent runs, nothing
    # is said (the tests above).
    def test_each_line_says_what_githubs_agent_got(self):
        agent = [(500, 1, "S", "/Users/runner/actions-runner/cached/bin/Runner.Listener", None, 31, 1),
                 (501, 500, "S", "/Users/runner/actions-runner/cached/bin/Runner.Worker", None, 20, 0),
                 (502, 1, "S", "/Users/runner/bin/Runner.Listener.helper", None, 31, 0)]
        watcher = self.watch(pause_posters=False)
        self.times({500: 1.0}, extra=agent)
        watcher.sample()
        self.now = 5.0
        self.times({500: 2.0, 110: 1.0}, extra=agent)
        watcher.sample()
        lines_ = self.record.read_text().splitlines()
        self.assertEqual([line for line in lines_ if "GitHub's agent" in line][0][9:],
                         "GitHub's agent: Runner.Listener (500) at priority 31, "
                         "Runner.Worker (501) at priority 20")
        self.assertRegex(lines_[-1], r" list [\d.]+ s agent 20% at 31, 1 running \| SpringBoard 20%$")

    # `restore` leaving any process of the simulator in the band, returning
    # launchd_sim after its processes, another simulator's or the Mac's
    # processes changed, a result that does not say what it read back, or
    # a process iOS itself runs in the background (here PosterBoard)
    # counted as a failure, fails this test.
    def test_restore_returns_every_process_and_reads_them_back(self):
        self.times({}, priorities={120: 4},
                   extra=[(90, 100, "S", f"{RUNTIME_ROOT}/usr/libexec/lsd", None)])
        system = self.module.ProcessFile(str(self.processes))
        for pid in (100, 90, 110, 120, 121, 122, 123):
            system.set_background(pid, True)
        printed, errors = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(printed), contextlib.redirect_stderr(errors):
            status = self.module.restore(self.restore_arguments(), system=system)
        self.assertEqual(status, 0, errors.getvalue())
        self.assertEqual(self.changes()[7:], ["off 100", "off 90", "off 110", "off 120", "off 121",
                                              "off 122", "off 123"])
        self.assertEqual(system.lowered(), set())
        said = ("returned the simulator's 7 processes to normal priority in 1 pass, until a pass "
                "found none it had not returned; read back: launchd_sim at 31, SpringBoard at 31, "
                "backboardd was not running; 1 of the 7 running now are in the background as iOS "
                "runs them")
        self.assertEqual(printed.getvalue(), said + "\n")
        self.assertRegex(self.record.read_text(), r"\A\d\d:\d\d:\d\d " + re.escape(said) + r"\n\Z")

    def restore_arguments(self, **options):
        values = dict(udid="PAD", out=str(self.record), pid=None, processes=str(self.processes))
        values.update(options)
        return argparse.Namespace(**values)

    def restore(self, system, pid=None, **options):
        printed, errors = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(printed), contextlib.redirect_stderr(errors):
            status = self.module.restore(self.restore_arguments(pid=pid), system=system, **options)
        return status, printed.getvalue(), errors.getvalue()

    # A process started under a lowered parent while a pass was returning
    # the others (it took the band from its parent) left in the band, or a
    # result that does not say it took another pass, fails this test.
    def test_a_process_started_during_a_pass_is_returned_by_the_next(self):
        system = self.module.ProcessFile(str(self.processes))
        for pid in (100, 110, 120, 121, 122, 123):
            system.set_background(pid, True)
        returning = system.set_background

        def set_background(pid, background):
            returning(pid, background)
            if pid == 123 and not background:
                self.times({}, extra=[(130, 110, "S", f"{RUNTIME_ROOT}/usr/libexec/chronod", None)])
                returning(130, True)

        system.set_background = set_background
        status, printed, errors = self.restore(system)
        self.assertEqual(status, 0, errors)
        self.assertEqual(system.lowered(), set())
        self.assertIn("returned the simulator's 7 processes to normal priority in 2 passes", printed)

    # A simulator that may still be in the background reported as back
    # at normal priority, quietly, or without saying why, fails this
    # test: for each way the return cannot be confirmed, `restore` fails
    # and says so in the log and the record.
    def test_a_return_that_cannot_be_confirmed_fails_loudly(self):
        never_still = self.module.ProcessFile(str(self.processes))
        cases = {
            "SpringBoard (110) is still in the background": dict(priorities={110: 4}),
            "AegirPoster (122) could not be returned: [Errno 1] Operation not permitted":
                dict(refuse=(122,)),
            "the simulator PAD's launchd_sim was not found": dict(without=(100,)),
        }
        for expected, options in cases.items():
            with self.subTest(expected=expected):
                self.times({}, **options)
                self.record.write_text("")
                status, printed, errors = self.restore(self.module.ProcessFile(str(self.processes)))
                self.assertEqual(status, 1, printed)
                self.assertIn("error: could not confirm that the simulator's processes are back at "
                              "normal priority: ", errors)
                self.assertIn(expected, errors)
                self.assertIn(expected, self.record.read_text())
        # New processes still appearing after five passes: a sixth reading
        # would be needed to confirm none was left.
        self.times({})
        appearing = itertools.count(600)
        returning = never_still.set_background

        def set_background(pid, background):
            returning(pid, background)
            born = next(appearing)
            self.times({}, extra=[(born, 100, "S", f"{RUNTIME_ROOT}/usr/libexec/chronod", None)])

        never_still.set_background = set_background
        status, _, errors = self.restore(never_still)
        self.assertEqual(status, 1)
        self.assertIn("after 5 passes new processes were still appearing", errors)

    # `restore` returning processes while the watcher may still lower new
    # ones, or a watcher that never answers left running (it could lower a
    # process after the return), fails this test.
    def test_restore_first_stops_the_watcher_lowering(self):
        self.record.write_text("Watching simulator PAD, from 00:00:00\n")
        system = self.module.ProcessFile(str(self.processes))
        signals = []

        def answering(pid, number):
            signals.append((pid, number))
            if number == signal.SIGUSR1:
                self.module.add_to_record(str(self.record), self.module.STOPPED_LOWERING + " (it had put 0 there)")

        status, printed, errors = self.restore(system, pid=4242, kill=answering,
                                               is_alive=lambda pid: True)
        self.assertEqual((status, signals), (0, [(4242, signal.SIGUSR1)]), errors)
        record = self.record.read_text()
        self.assertLess(record.index("stopped putting"), record.index("returned the simulator's"))
        # One that never answers is asked to stop, so it lets what it paused
        # run again, and killed only if it does not.
        signals.clear()
        self.record.write_text("Watching simulator PAD, from 00:00:00\n")
        status, printed, errors = self.restore(
            system, pid=4242, kill=lambda pid, number: signals.append((pid, number)),
            is_alive=lambda pid: True, wait=0.2)
        self.assertEqual((status, signals), (0, [(4242, signal.SIGUSR1), (4242, signal.SIGTERM),
                                                 (4242, signal.SIGKILL)]), errors)
        self.assertIn("the simulator watcher (4242) did not say within 0 s that it had stopped putting "
                      "processes in the background, so it was stopped; nothing is paused from now on",
                      self.record.read_text())
        signals.clear()
        self.record.write_text("Watching simulator PAD, from 00:00:00\n")

        def stopping(pid, number):
            signals.append((pid, number))
            if number == signal.SIGTERM:
                self.module.add_to_record(str(self.record), "x")
                with open(self.record, "a") as record:
                    record.write("Stopped.\n")

        status, printed, errors = self.restore(system, pid=4242, kill=stopping,
                                               is_alive=lambda pid: True, wait=0.2)
        self.assertEqual((status, signals), (0, [(4242, signal.SIGUSR1), (4242, signal.SIGTERM)]), errors)

    # A watcher still starting when `restore` runs (`start` leaves one to
    # start on a busy Mac) left running fails this test: once it began it
    # would find the claim and lower the simulator during the tests
    # (Codex's, CodeRabbit's and Gitar's reviews).
    def test_restore_ends_a_watcher_that_has_not_begun(self):
        self.record.write_text("")
        system = self.module.ProcessFile(str(self.processes))
        signals = []
        status, printed, errors = self.restore(system, pid=4242, wait=0.2, is_alive=lambda pid: True,
                                               kill=lambda pid, number: signals.append((pid, number)))
        self.assertEqual((status, signals), (0, [(4242, signal.SIGKILL)]), errors)
        self.assertIn("the simulator watcher (4242) had not begun within 0 s, so it was stopped; it "
                      "had paused and lowered nothing", self.record.read_text())

    # The watcher and `restore` as the separate programs scripts/test.sh
    # runs, with the files it creates: nothing lowered before the claim,
    # nor after it until the simulator has started, everything then, the
    # watcher answering `restore`, and every process back at normal
    # priority before it stops. (Without --pause-posters: the stand-in's
    # pids may be real processes here.)
    def test_the_commands_lower_and_return_the_simulator_together(self):
        claim, begun = Path(f"{self.record}.claimed"), Path(f"{self.record}.started")
        started = self.run_script("start", "--udid", "PAD", "--out", str(self.record),
                                  "--parent", str(os.getpid()), "--background",
                                  "--claim-file", str(claim), "--started-file", str(begun),
                                  "--processes", str(self.processes))
        self.assertEqual(started.returncode, 0, started.stderr)
        pid = int(started.stdout)
        self.addCleanup(end, pid)
        self.assertTrue(wait_for(lambda: "simulator " in self.record.read_text()), self.record.read_text())
        claim.touch()
        self.assertTrue(wait_for(lambda: "this run started the simulator" in self.record.read_text()),
                        self.record.read_text())
        time.sleep(1.5)
        self.assertEqual(self.changes(), [])
        begun.touch()
        self.assertTrue(wait_for(lambda: len(self.changes()) == 6), self.changes())
        # A newcomer is lowered at the next check, a second later, not at
        # the next line.
        self.times({}, extra=[(124, 120, "S", f"{RUNTIME_ROOT}/usr/libexec/chronod", None)])
        added = time.monotonic()
        self.assertTrue(wait_for(lambda: "on 124" in self.changes()), self.changes())
        self.assertLess(time.monotonic() - added, 3.0, self.changes())
        restored = self.run_script("restore", "--udid", "PAD", "--out", str(self.record),
                                   "--pid", str(pid), "--processes", str(self.processes))
        self.assertEqual(restored.returncode, 0, restored.stderr)
        self.assertEqual(self.module.ProcessFile(str(self.processes)).lowered(), set())
        stopped = self.run_script("stop", "--pid", str(pid), "--out", str(self.record))
        self.assertEqual(stopped.returncode, 0, stopped.stderr)
        record = self.record.read_text()
        self.assertTrue(record.startswith("Watching simulator PAD, once this run has started it, "
                                          "running its processes in the background until the tests, "
                                          "from "), record)
        self.assertLess(record.index("stopped putting"), record.index("returned the simulator's 7"))
        self.assertNotIn("Returned ", record)
        self.assertEqual(record.splitlines()[-1], "Stopped.")

    # The structures are read straight from the kernel's bytes, so a field
    # of the wrong size shifts every field after it. A size that differs
    # from xnu's bsd/sys/proc_info.h (struct proc_bsdshortinfo, 64 bytes;
    # struct proc_taskinfo, 96) or mach/mach_time.h, or a field the watcher
    # reads at another place or of another length, fails this test.
    def test_the_structures_have_the_kernels_sizes(self):
        sizes = {name: ctypes.sizeof(getattr(self.module, name))
                 for name in ("ShortInfo", "TaskInfo", "Timebase")}
        self.assertEqual(sizes, {"ShortInfo": 64, "TaskInfo": 96, "Timebase": 8})
        # Where each field the watcher reads starts, and how long it is:
        # padding can hide a field that is too short from the sizes alone.
        fields = {name: (getattr(structure, name).offset, getattr(structure, name).size)
                  for structure, names in ((self.module.ShortInfo, ("ppid", "status", "comm")),
                                           (self.module.TaskInfo, ("total_user", "total_system",
                                                                   "numrunning", "priority")),
                                           (self.module.Timebase, ("numer", "denom")))
                  for name in names}
        self.assertEqual(fields, {"ppid": (4, 4), "status": (12, 4), "comm": (16, 16),
                                  "total_user": (16, 8), "total_system": (24, 8),
                                  "numrunning": (88, 4), "priority": (92, 4),
                                  "numer": (0, 4), "denom": (4, 4)})


class SettleTests(unittest.TestCase):
    """Before the UI tests start, scripts/simulator-load.py waits until
    the Mac's load has stayed under 50 for each of its processors, for at
    most twenty minutes, and says what it did in the log and in the
    simulator's record
    (docs/log/2026-11-19-ui-tests-wait-for-a-settled-mac.md)."""

    def setUp(self):
        self.module = simulator_load()
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.record = Path(folder.name) / "record.txt"

    def settle(self, loads, processors=3, arguments=()):
        """Waits on a Mac whose load reads `loads`, one a reading and the
        last one from then on (an OSError is raised, not returned), with a
        clock only the wait's own sleeps move. Returns the status, what
        was printed and the warnings."""
        self.now = 0.0
        readings = list(loads)

        def load():
            reading = readings.pop(0) if len(readings) > 1 else readings[0]
            if isinstance(reading, OSError):
                raise reading
            return reading

        def sleep(seconds):
            self.now += seconds

        printed, warnings = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(printed), contextlib.redirect_stderr(warnings):
            status = self.module.settle(
                self.module.parse(["settle", "--out", str(self.record), *arguments]),
                load=load, processors=lambda: processors, clock=lambda: self.now, sleep=sleep)
        return status, printed.getvalue(), warnings.getvalue()

    # Ending the wait on the first reading under the limit (149), counting
    # readings under it that are not in a row (149, then 140 and 120), a
    # limit that is not 50 for each processor, or leaving the wait out of
    # the simulator's record, fails this test.
    def test_the_wait_ends_once_the_load_has_stayed_under_the_limit(self):
        status, printed, warnings = self.settle([500, 400, 160, 149, 151, 140, 120, 100])
        self.assertEqual((status, warnings), (0, ""))
        self.assertEqual(self.now, 35.0)
        self.assertIn("its load is 500, and they start once it has stayed under 150 "
                      "(50 for each of its 3 processors), or after 20 min", printed)
        self.assertIn("The Mac settled after 35 s: load 100.", printed)
        record = self.record.read_text().splitlines()
        self.assertRegex(record[0], r"^\d\d:\d\d:\d\d waiting for the Mac to settle before the tests: "
                                    r"load 500\.0, wanted under 150$")
        self.assertRegex(record[1], r"^\d\d:\d\d:\d\d the Mac settled after 35 s: load 100\.0$")
        self.assertEqual(len(record), 2)

    # A fixed limit, which would hold up every run on a Mac with more
    # processors than GitHub's three while its simulator starts, or a
    # reading at the limit counted as under it, fails this test.
    def test_the_limit_follows_the_macs_processors(self):
        status, printed, warnings = self.settle([400], processors=14)
        self.assertEqual((status, warnings, self.now), (0, "", 10.0))
        self.assertIn("under 700 (50 for each of its 14 processors)", printed)
        status, printed, warnings = self.settle([150, 150, 150, 149])
        self.assertEqual((status, warnings, self.now), (0, "", 25.0))

    # Waiting without end, stopping the run, staying silent while it
    # waits (a log with no line for twenty minutes reads as a hung job),
    # or giving up without a warning, fails this test. So does a limit
    # other than twenty minutes, which the record of the decision counts
    # on for a job's longest time (docs/DECISIONS.md, "Tests").
    def test_a_mac_that_does_not_settle_is_reported_and_the_tests_wait_no_longer(self):
        status, printed, warnings = self.settle([500])
        self.assertEqual(status, 0)
        self.assertEqual(self.now, 20 * 60.0)
        self.assertEqual(warnings, "warning: the Mac had not settled after 20 min (load 500, wanted "
                                   "under 150); the tests run anyway.\n")
        self.assertEqual(re.findall(r"still settling after (\d+) min: load 500\n", printed),
                         [str(minute) for minute in range(1, 20)])
        self.assertRegex(self.record.read_text().splitlines()[-1],
                         r"^\d\d:\d\d:\d\d the Mac had not settled after 1200 s: load 500\.0; "
                         r"the tests run anyway$")

    # A load the Mac cannot give (os.getloadavg raises OSError) ending the
    # run, holding the tests, or passing without a word, fails this test.
    def test_a_load_that_cannot_be_read_neither_holds_nor_stops_the_tests(self):
        status, printed, warnings = self.settle([400, OSError("unobtainable")])
        self.assertEqual((status, self.now), (0, 5.0))
        self.assertIn("warning: the Mac's load could not be read (unobtainable), so the tests "
                      "start without waiting for it to settle.", warnings)
        self.assertIn("the Mac's load could not be read", self.record.read_text())

    # A sleep before the limit is looked at, or `--limit` not reaching the
    # wait, fails this test: with no time allowed the wait reads the load
    # once and does not sleep at all.
    def test_the_wait_is_no_longer_than_its_limit(self):
        status, printed, warnings = self.settle([400], arguments=("--limit", "0"))
        self.assertEqual((status, self.now), (0, 0.0))
        self.assertIn("or after 0 s.", printed)
        self.assertEqual(warnings, "warning: the Mac had not settled after 0 s (load 400, wanted "
                                   "under 150); the tests run anyway.\n")

    # The command missing from the script's own, or its `--limit` not
    # reaching the wait, fails this test: with no time allowed, the real
    # command reads this machine's load once and says it did not wait. How
    # long that took is the machine's to say (a busy one can take a second
    # over one reading), so the seconds are not pinned here; the test
    # above pins them on its own clock.
    def test_the_command_reads_the_real_load_and_its_limit(self):
        ran = subprocess.run([sys.executable, "-I", str(SCRIPT.with_name("simulator-load.py")),
                              "settle", "--out", str(self.record), "--limit", "0"],
                             capture_output=True, text=True, timeout=60)
        self.assertEqual(ran.returncode, 0, ran.stderr)
        self.assertIn("Waiting for the Mac to settle before the tests", ran.stdout)
        self.assertRegex(ran.stderr, r"the Mac had not settled after \d+ s \(load \d+, ")
        self.assertRegex(self.record.read_text(),
                         r"the Mac had not settled after \d+ s: load \d+\.\d; the tests run anyway")


@unittest.skipUnless(sys.platform == "darwin",
                     "the Mac's process calls exist only on a Mac; CI's unit job runs these on one")
class MacProcessesTests(unittest.TestCase):
    """The process calls the watcher makes on a Mac read what /bin/ps reads,
    give processor time in seconds, and start no process
    (docs/log/2026-11-04-watcher-without-ps.md)."""

    def setUp(self):
        self.module = simulator_load()
        self.system = self.module.MacProcesses()

    def child(self, *command):
        process = subprocess.Popen(command)
        self.addCleanup(process.wait)
        self.addCleanup(end, process.pid)
        return process

    # Reading a field from the wrong place, the wrong process's details,
    # a stopped process as running, another user's process (launchd's) not
    # at all, or a process's arguments wrongly, fails this test.
    def test_each_process_reads_as_ps_reads_it(self):
        sleeper = self.child("/bin/sleep", "60")
        os.kill(sleeper.pid, signal.SIGSTOP)
        self.assertTrue(wait_for(lambda: self.system.table().get(sleeper.pid, (0, False))[1]))
        table = self.system.table()
        self.assertEqual(table[sleeper.pid], (os.getpid(), True, "sleep"))
        self.assertFalse(table[os.getpid()][1])
        self.assertEqual(table[1][2], "launchd")
        self.assertEqual(self.system.arguments(sleeper.pid), ["/bin/sleep", "60"])
        _, path = self.system.details(sleeper.pid)
        self.assertEqual(os.path.realpath(path), os.path.realpath("/bin/sleep"))
        ppid, state, command = subprocess.run(
            ["/bin/ps", "-o", "ppid=,stat=,comm=", "-p", str(sleeper.pid)],
            capture_output=True, text=True, check=True).stdout.split(None, 2)
        self.assertEqual((int(ppid), "T" in state, os.path.basename(command.strip())),
                         (os.getpid(), True, "sleep"))

    # Task times are in Mach time units, which are not nanoseconds on Apple
    # silicon. Reading them as nanoseconds, or the processors' busy time
    # from a copy that does not grow with the work done (host_statistics
    # gave the same counts before and after this test's half second of work
    # on GitHub's machine, run 41748946044), fails this test.
    def test_processor_time_is_in_seconds(self):
        # More asks than the kernel answers afresh in a second
        # (HOST_STATISTICS_MAX_REQUESTS, 10), so a copy would be caught
        # however few other programs are asking.
        for _ in range(12):
            self.system.processor_ticks()
        own, used, ticks = (self.system.details(os.getpid())[0], time.process_time(),
                            self.system.processor_ticks())
        deadline = time.process_time() + 0.3
        while time.process_time() < deadline:
            pass
        own = self.system.details(os.getpid())[0] - own
        used = time.process_time() - used
        busy = sum((after - before) % 2**32 for after, before
                   in zip(self.system.processor_ticks(), ticks)) / self.system.ticks_per_second
        self.assertAlmostEqual(own, used, delta=0.25 * used)
        self.assertGreater(busy, 0.5 * used)

    # A process put in the background band reading back at any priority
    # but the band's, one returned still reading there, or an ended one
    # changed without ProcessLookupError (the watcher would write it down
    # as refused), fails this test.
    def test_a_process_is_lowered_and_returned_for_real(self):
        sleeper = self.child("/bin/sleep", "60")
        before = self.system.state(sleeper.pid)[1]
        self.assertGreater(before, self.module.BACKGROUND_PRIORITY)
        self.system.set_background(sleeper.pid, True)
        self.assertEqual(self.system.state(sleeper.pid)[1], self.module.BACKGROUND_PRIORITY)
        self.system.set_background(sleeper.pid, False)
        self.assertEqual(self.system.state(sleeper.pid)[1], before)
        finished = subprocess.Popen(["/usr/bin/true"])
        finished.wait()
        with self.assertRaises(ProcessLookupError):
            self.system.set_background(finished.pid, True)
        self.assertIsNone(self.system.state(finished.pid))

    # A process that has ended has no details: reading something for it
    # anyway (a reused buffer's last contents, say) fails this test.
    def test_an_ended_process_has_no_details(self):
        finished = subprocess.Popen(["/usr/bin/true"])
        finished.wait()
        self.assertIsNone(self.system.details(finished.pid))
        self.assertNotIn(finished.pid, self.system.table())

    # Starting a process to read anything (going back to ps, whose
    # time-outs left the watcher blind for minutes on GitHub's machines)
    # fails this test. Each call a reading makes runs, on this process
    # (CI boots no simulator before this test, so a reading alone would
    # not reach launchd_sim's arguments or a process's details), and then
    # a whole reading: a simulator that is not running is said to be not
    # running.
    def test_a_reading_starts_no_process(self):
        expected = subprocess.run(["/bin/ps", "-ww", "-o", "args=", "-p", str(os.getpid())],
                                  capture_output=True, text=True, check=True).stdout.strip()
        refuse = mock.Mock(side_effect=AssertionError("the watcher started a process"))
        with tempfile.TemporaryFile("w+") as out, \
                mock.patch.object(subprocess, "Popen", refuse), \
                mock.patch.object(os, "posix_spawn", refuse), \
                mock.patch.object(os, "fork", refuse), \
                mock.patch.object(os, "system", refuse):
            self.assertIn(os.getpid(), self.system.table())
            self.assertEqual(" ".join(self.system.arguments(os.getpid())), expected)
            self.assertIsNotNone(self.system.details(os.getpid()))
            self.assertIsNotNone(self.system.state(os.getpid()))
            self.system.set_background(os.getpid(), False)
            self.assertTrue(self.system.processor_ticks())
            watcher = self.module.Watch("NO-SUCH-SIMULATOR", out, True, self.system)
            watcher.sample()
            out.seek(0)
            # On GitHub's Macs the watcher also names GitHub's agent first.
            self.assertRegex(out.read(), r"\A(\d\d:\d\d:\d\d GitHub's agent: [^\n]*\n)?"
                                         r"\d\d:\d\d:\d\d the simulator NO-SUCH-SIMULATOR is not running\n\Z")
        refuse.assert_not_called()

    # scripts/test.sh runs the watcher with the Mac's own /usr/bin/python3,
    # which can be older than the python3 running these tests (3.9 on
    # GitHub's machines). A call or syntax that interpreter lacks, or a
    # process call that fails on a real Mac, fails this test: the record
    # would end in a traceback or say the list could not be read.
    def test_the_watcher_runs_under_the_macs_own_python(self):
        with tempfile.TemporaryDirectory() as folder:
            record = Path(folder) / "simulator-load.txt"
            command = ["/usr/bin/python3", "-I", str(SCRIPT.with_name("simulator-load.py"))]
            started = subprocess.run(
                command + ["start", "--udid", "NO-SUCH-SIMULATOR", "--out", str(record),
                           "--parent", str(os.getpid()), "--pause-posters"],
                capture_output=True, text=True, timeout=120)
            self.assertEqual(started.returncode, 0, started.stderr)
            pid = int(started.stdout.split()[0])
            self.addCleanup(end, pid)
            self.assertTrue(wait_for(lambda: "is not running" in record.read_text(), seconds=30),
                            record.read_text())
            stopped = subprocess.run(command + ["stop", "--pid", str(pid), "--out", str(record)],
                                     capture_output=True, text=True, timeout=120)
            text = record.read_text()
            self.assertEqual(stopped.returncode, 0, stopped.stderr + text)
            self.assertEqual(text.splitlines()[-1], "Stopped.")
            self.assertNotIn("Traceback", text)
            self.assertNotIn("could not read", text)


def ui_test_part_count():
    """How many parts scripts/ui-test-parts.py splits the UI tests into."""
    ran = subprocess.run([sys.executable, "-I", str(SCRIPT.with_name("ui-test-parts.py")), "count"],
                         capture_output=True, text=True, timeout=60)
    if ran.returncode != 0:
        raise AssertionError(ran.stderr)
    return int(ran.stdout)


def workflow_jobs(text):
    """Each job's id and its lines, without comments. Reads the layout
    tests.yml uses: job ids two spaces in, under a top-level `jobs:`."""
    jobs, current, inside = {}, None, False
    for line in text.splitlines():
        if line.lstrip().startswith("#") or not line.strip():
            continue
        if not line.startswith(" "):
            inside, current = line.rstrip() == "jobs:", None
            continue
        job = re.match(r"  (\S+):\s*$", line)
        if inside and job:
            current = job.group(1)
            jobs[current] = []
        elif inside and current:
            jobs[current].append(line)
    return jobs


def job_steps(lines):
    """A job's steps, in order: each step's name or action, its condition,
    whether its failure is let through (`continue-on-error`), its `with`
    and `env` values, and its script. Reads the layout tests.yml uses."""
    steps, step, block, script_indent = [], None, None, None
    for line in lines:
        start = re.match(r"      - (.*)$", line)
        if start:
            step = {"name": None, "uses": None, "if": None, "continue-on-error": None,
                    "with": {}, "env": {}, "run": []}
            steps.append(step)
            line, block, script_indent = "        " + start.group(1), None, None
        if step is None:
            continue
        if script_indent is not None:
            if line.startswith(" " * script_indent):
                step["run"].append(line[script_indent:])
                continue
            script_indent = None
        field = re.match(r"        (\w[\w-]*): *(.*)$", line)
        if field:
            key, value = field.groups()
            block = key if key in ("with", "env") and not value else None
            if key == "run":
                if value in ("|", "|-"):
                    script_indent = 10
                else:
                    step["run"].append(value)
            elif key in ("name", "uses", "if", "continue-on-error"):
                step[key] = value
            continue
        nested = re.match(r"          ([\w-]+): *(.*)$", line)
        if nested and block:
            step[block][nested.group(1)] = nested.group(2)
    for step in steps:
        step["run"] = "\n".join(step["run"]) + ("\n" if step["run"] else "")
    return steps


def stub_checker(record, copy):
    """A stand-in for scripts/privacy-check.py that records which copy ran,
    how and with what environment."""
    return ("import json, os, sys\n"
            f"with open({str(record)!r}, 'w') as file:\n"
            f"    json.dump({{'copy': {copy!r}, 'argv': sys.argv[1:], 'env': dict(os.environ),\n"
            "               'isolated': sys.flags.isolated}, file)\n")


REPOSITORY = SCRIPT.parent.parent
STEPS_KEY = re.compile(r"steps:\s*(&[^\s#]+\s*)?(#.*)?")
USES = re.compile(r"""uses:\s*["']?([^\s#"']+)""")
WITH_KEY = re.compile(r"with:\s*(&[^\s#]+\s*)?(#.*)?")
NO_TOKEN = re.compile(r"""persist-credentials:\s*(["']?)(?i:false)\1\s*(#.*)?""")
FLOW_NO_TOKEN = re.compile(r"""with:\s*(&[^\s#]+\s*)?\{([^{}"']*,)?\s*"""
                           r"""persist-credentials\s*:\s*(["']?)(?i:false)\3\s*[,}]""")
# actions/checkout in any spelling GitHub may accept: any case, a backslash
# or a doubled slash, spaces; but not another action whose name holds it.
CHECKOUT = re.compile(r"(?<![\w.-])actions\s*[/\\]+\s*checkout(?![\w.-])", re.I)
LOCKED_PATH = re.compile(r"\s+'(\.github/workflows/[^']+)':\s*")
LOCKED_ACTION = re.compile(r"\s+- '([^']+)'\s*")


def workflow_steps(text):
    """Every step of every job, as (number, column, line) triples: the
    line's number in the file, the column where its text starts (for a
    step's first line, after its `- `) and the line stripped, leaving out
    blank lines and whole-line comments. A step starts at a `- ` item
    under a `steps:` key (which may carry an anchor or a comment), at the
    key's own depth or deeper, and runs to the next item at that depth or
    the end of the steps. Flow lists (`steps: [...]`) and other forms are
    not read; unread_checkouts reports a checkout written in one."""
    steps, current, steps_indent, item_indent = [], None, None, None
    for number, line in enumerate(text.splitlines(), 1):
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        indent = len(line) - len(line.lstrip())
        is_item = stripped == "-" or stripped.startswith("- ")
        if steps_indent is not None and (
                indent < steps_indent or (indent == steps_indent and not is_item)):
            steps_indent, item_indent, current = None, None, None
        if steps_indent is None and STEPS_KEY.fullmatch(stripped):
            steps_indent = indent
        elif steps_indent is not None and is_item and item_indent in (None, indent):
            item_indent = indent
            content = stripped[1:].lstrip()
            current = [(number, indent + len(stripped) - len(content), content)] if content else []
            steps.append(current)
        elif current is not None:
            current.append((number, indent, stripped))
    return steps


def uses_line(step):
    """The number of a step's own `uses:` line and what it names, quotes
    and comment removed, or (None, "")."""
    column = step[0][1] if step else 0
    for number, col, line in step:
        found = USES.match(line) if col == column else None
        if found:
            return number, found.group(1)
    return None, ""


def step_uses(step):
    return uses_line(step)[1]


def step_keeps_no_token(step):
    """True when `persist-credentials` is false directly under the step's
    own `with:`, or in its own flow `with: {...}`, and nowhere else counts."""
    column = step[0][1] if step else 0
    inside, child = False, None
    for _, col, line in step:
        if col <= column:
            if col == column and FLOW_NO_TOKEN.match(line):
                return True
            inside, child = col == column and WITH_KEY.fullmatch(line) is not None, None
        elif inside:
            child = col if child is None else child
            if col == child and NO_TOKEN.fullmatch(line):
                return True
    return False


def unconditional(condition):
    """Whether a job's or step's `if:` lets it run on every pull request:
    none, `always()` or `!cancelled()`, with or without `${{ }}`."""
    if condition is None:
        return True
    bare = re.sub(r"^\$\{\{\s*(.*?)\s*\}\}$", r"\1", condition.strip())
    return bare in ("always()", "!cancelled()")


def suites_no_required_job_runs(workflow, script, suites):
    """The suites (file names in scripts/) that no required job runs on
    every pull request. A job is required when the `main` ruleset names
    it ("Unit tests", "UI tests"), or when one of those waits for it and
    fails unless its result was success (a step reads
    `${{ needs.<job>.result }}` and fails on anything else: waiting alone
    lets a failure through). A step counts only when neither it nor its
    job has a condition that could skip it (`unconditional`) or lets a
    failure through (`continue-on-error`), and only when the workflow runs
    on pull requests. `scripts/test.sh checks` counts for each suite its
    checks mode runs with the failure recorded for that file
    (docs/DECISIONS.md, "Tests", 2026-12-13)."""
    if not re.search(r"(?m)^  pull_request:", workflow):
        return sorted(suites)
    jobs = workflow_jobs(workflow)

    def field(lines, key):
        return next((line.split(":", 1)[1].strip() for line in lines
                     if re.match(rf"    {key}:", line)), None)

    def failing_fails(value):
        return value is None or value.strip() == "false"

    def steps_that_count(job):
        if not (unconditional(field(jobs[job], "if"))
                and failing_fails(field(jobs[job], "continue-on-error"))):
            return []
        return [step for step in job_steps(jobs[job])
                if unconditional(step["if"]) and failing_fails(step["continue-on-error"])]

    named = {job for job, lines in jobs.items()
             if field(lines, "name") in ("Unit tests", "UI tests")}
    required = set(named)
    for job in named:
        waits_for = {name.strip()
                     for name in (field(jobs[job], "needs") or "").strip("[]").split(",")}
        for step in steps_that_count(job):
            for variable, value in step["env"].items():
                needed = re.fullmatch(r"\$\{\{ *needs\.([\w-]+)\.result *\}\}", value)
                if (needed and needed.group(1) in jobs and needed.group(1) in waits_for
                        and re.search(r'"\$' + re.escape(variable) + r'" *!= *"?success"?',
                                      step["run"])):
                    required.add(needed.group(1))
    commands = [step["run"] for job in sorted(required) for step in steps_that_count(job)]
    block = re.search(r'(?ms)^if \[ "\$mode" = checks \]; then\n(.*?)^fi$', script)
    in_checks = set(re.findall(
        r"(?m)^    /usr/bin/python3 scripts/(test-[\w-]+\.py) \|\| failed\+=\(scripts/\1\)$",
        block.group(1))) if block else set()
    checks_run = any(command.strip() == "scripts/test.sh checks" for command in commands)
    return sorted(suite for suite in suites
                  if not (suite in in_checks and checks_run)
                  and not any(re.fullmatch(r"(/usr/bin/)?python3 scripts/" + re.escape(suite),
                                           command.strip()) for command in commands))


def checkout_steps(text):
    return [step for step in workflow_steps(text) if CHECKOUT.search(step_uses(step))]


def unread_checkouts(text):
    """The numbers of the lines that name actions/checkout, outside
    whole-line comments, but are not the `uses:` line of a step read as a
    checkout: a checkout in a form workflow_steps does not read (a flow
    list, an anchor or alias, a quoted key, a block scalar), or text that
    only names it. Lines, not counts, are compared, so a step read where
    none runs cannot stand in for one that was not read. The reader guards
    against mistakes, not against a file written to fool it."""
    named = {number for number, line in enumerate(text.splitlines(), 1)
             if not line.lstrip().startswith("#") and CHECKOUT.search(line)}
    return sorted(named - {uses_line(step)[0] for step in checkout_steps(text)})


def read_checked(path):
    """A checked file's text, or None when it cannot be read (missing, or
    not UTF-8)."""
    try:
        return path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return None


def checked_files(root):
    """The workflows, every action.yml or action.yaml under .github, and
    each local action (`uses: ./path`) that any of them runs, in the order
    found. A local action whose folder holds neither file is listed as its
    action.yml, which does not exist. A file that cannot be read is still
    listed, for checkout_problems to report."""
    github = root / ".github"
    files = list(dict.fromkeys(sorted((github / "workflows").glob("*.y*ml"))
                               + sorted(github.rglob("action.y*ml"))))
    for path in files:  # grows as local actions are found
        for step in workflow_steps(read_checked(path) or ""):
            uses = step_uses(step)
            if uses.startswith("./"):
                folder = root / uses
                action = next((folder / name for name in ("action.yml", "action.yaml")
                               if (folder / name).is_file()), folder / "action.yml")
                if action not in files:
                    files.append(action)
    return files


def checkout_problems(root):
    """What is wrong with the checkouts in each file checked_files lists,
    as (file, line, message) triples in the order found, and how many
    checkouts were read. Each file is checked on its own text, read once;
    one that cannot be read is a problem of its own (line None) and never
    stops the others being checked."""
    problems, checkouts = [], 0
    for path in checked_files(root):
        name = str(path.relative_to(root))
        text = read_checked(path)
        if text is None:
            problems.append((name, None, f"{name} cannot be read: a step runs a local action "
                             "with no action.yml or action.yaml, or the file is not UTF-8."))
            continue
        for line in unread_checkouts(text):
            problems.append((name, line, f"Line {line} of {name} names actions/checkout "
                             "outside a step the reader read: a checkout in a form "
                             "workflow_steps does not know (a flow list, an anchor or alias, "
                             "a quoted key, a block scalar) or text that only names it. Write "
                             "the checkout as a plain block step, or reword the text."))
        for step in checkout_steps(text):
            checkouts += 1
            if not step_keeps_no_token(step):
                line = uses_line(step)[0]
                problems.append((name, line, f"The checkout at line {line} of {name} keeps "
                                 "the job's token: add `persist-credentials: false` under its "
                                 "own `with:`, written out (an alias is not followed)."))
    return problems, checkouts


def locked_workflows(text):
    """What actions.lock records for each workflow, as `gh actions-lock`
    writes it: a quoted path, then one quoted `- 'owner/repo@ref'` per
    action, until the next path or the next top-level key."""
    locked, current = {}, None
    for line in text.splitlines():
        path = LOCKED_PATH.fullmatch(line)
        entry = LOCKED_ACTION.fullmatch(line)
        if not line.startswith(" "):
            current = None
        elif path:
            current = locked.setdefault(path.group(1), set())
        elif entry and current is not None:
            current.add(entry.group(1))
    return locked


def lock_key(uses):
    """The name actions.lock records a step's `uses:` under: its owner and
    repository in lower case, without the path of an action in a folder of
    its repository."""
    name, _, ref = uses.partition("@")
    return "/".join(name.lower().split("/")[:2]) + "@" + ref


def lockfile_problems(root):
    """Each action a workflow's steps name that actions.lock does not
    record for that workflow, as (file, line, message) triples, and how
    many actions were read. It needs no network or `gh`, so a cloud thread
    can run this script too, as the unit job does. It covers only what
    workflow_steps reads, and proves nothing about commits: `gh
    actions-lock --verify`, in verify-lockfile.yml, is the real check."""
    name = ".github/workflows/actions.lock"
    text = read_checked(root / name)
    if text is None:
        return [(name, None, f"{name} cannot be read. Run `gh actions-lock`.")], 0
    locked = locked_workflows(text)
    if not locked:
        return [(name, None, f"{name} records no workflows: it is empty, or not in the "
                 "format locked_workflows reads.")], 0
    problems, actions = [], 0
    for path in sorted((root / ".github/workflows").glob("*.y*ml")):
        workflow = str(path.relative_to(root))
        steps = read_checked(path)
        if steps is None:
            problems.append((workflow, None, f"{workflow} cannot be read."))
            continue
        for step in workflow_steps(steps):
            number, uses = uses_line(step)
            if not uses or uses.startswith(("./", "$/", "docker://")):
                continue
            actions += 1
            if lock_key(uses) not in locked.get(workflow, ()):
                problems.append((workflow, number, f"Line {number} of {workflow} uses {uses}, "
                                 f"which {name} does not record for it. Run `gh actions-lock` "
                                 "on the owner's Mac and commit the lockfile with the workflow "
                                 "(AGENTS.md, *Gotchas*)."))
    return problems, actions


class WorkflowTests(unittest.TestCase):
    """CI runs test.sh only after switching to the newest released Xcode,
    and names no Xcode version (docs/DECISIONS.md, "Build with Apple's
    current Xcode")."""

    # Running test.sh on the machine image's default Xcode, as the workflow
    # did before 2026-10-21, fails this test.
    def test_every_job_that_runs_the_tests_first_switches_xcode(self):
        testing = {name: "\n".join(lines)
                   for name, lines in workflow_jobs(WORKFLOW.read_text()).items()
                   if any("scripts/test.sh" in line for line in lines)}
        self.assertTrue(testing, "No job in tests.yml runs scripts/test.sh.")
        for name, body in testing.items():
            with self.subTest(job=name):
                choose = body.find("scripts/select-xcode.py choose")
                switch = body.find("xcode-select --switch", max(choose, 0))
                self.assertTrue(
                    0 <= choose < switch < body.index("scripts/test.sh"),
                    f"Job {name} in .github/workflows/tests.yml runs scripts/test.sh "
                    "without first choosing the newest released Xcode "
                    "(python3 scripts/select-xcode.py choose, then sudo "
                    "xcode-select --switch).")

    # Renaming a job the `main` ruleset requires ("Unit tests", "UI tests"),
    # or making "UI tests" a check that can pass while a family's UI tests
    # failed, were cancelled or never ran, fails this test. "UI tests" is
    # either one job that tests both families, or a job that waits for the
    # jobs that test each family (or each part of the UI tests on each
    # family, scripts/ui-test-parts.py), runs however they ended, and fails
    # unless they all passed (docs/DECISIONS.md, "Tests").
    # Renaming a required job, a "UI tests" job without `if: always()`, a
    # family or a part missing on either family, a part named twice, a job
    # name that miscounts the parts, the jobs run as a matrix (whose one
    # summary result was reported as success with a family that never got
    # a machine), the gate not waiting for the script checks, not reading
    # each job's own result or not failing, or the jobs differing in
    # anything but the family and the part fails this test.
    def test_the_required_checks_stay_and_ui_tests_needs_both_families(self):
        jobs = {job: "\n".join(lines) for job, lines in workflow_jobs(WORKFLOW.read_text()).items()}

        def name(body):
            found = re.search(r"^    name: *(.+?) *$", body, re.M)
            return found.group(1) if found else None

        names = [name(body) for body in jobs.values()]
        self.assertEqual(names.count("Unit tests"), 1, names)
        self.assertEqual(names.count("UI tests"), 1, names)
        result = next(body for body in jobs.values() if name(body) == "UI tests")
        if "scripts/test.sh ui" in result:
            self.assertNotIn("SIMULATOR_FAMILY", result)
            return
        needs = re.search(r"^    needs: *\[?([^\]\n]+)\]? *$", result, re.M)
        self.assertIsNotNone(needs, "The UI tests job neither runs the tests nor waits for them.")
        needed = [job.strip() for job in needs.group(1).split(",")]
        self.assertRegex(result, r"(?m)^    if: *(\$\{\{ *)?always\(\)( *\}\})? *$",
                         "Without `if: always()`, a failed family skips the UI tests job, "
                         "and a skipped required check reads as passed.")
        count = ui_test_part_count()
        tested, steps, variables = [], set(), []
        # The script checks are required through "UI tests" (docs/DECISIONS.md,
        # "Tests", 2026-12-13): it waits for their job and reads its result
        # like a part's, and the gate below is run with it failing too.
        checks = [job for job in needed if "scripts/test.sh checks" in jobs[job]]
        self.assertEqual(len(checks), 1, "The UI tests job does not wait for the script checks.")
        variable = re.search(r"(?m)^ +(\w+): *\$\{\{ *needs\." + re.escape(checks[0])
                             + r"\.result *\}\} *$", result)
        self.assertIsNotNone(variable, "The UI tests job does not read the script checks' result.")
        self.assertRegex(result, r'"\$' + variable.group(1) + r'" *!= *"?success"?')
        variables.append(variable.group(1))
        for job in needed:
            if job in checks:
                continue
            with self.subTest(job=job):
                body = jobs[job]
                self.assertIn("scripts/test.sh ui", body)
                self.assertNotRegex(body, r"(?m)^    strategy:",
                                    "A matrix reports one result for every family together.")
                family = re.search(r"SIMULATOR_FAMILY: *(\w+) *$", body, re.M)
                self.assertIsNotNone(family, body)
                part = re.search(r'UI_TEST_PART: *"?(\d+)"? *$', body, re.M)
                variable = re.search(r"(?m)^ +(\w+): *\$\{\{ *needs\." + re.escape(job)
                                     + r"\.result *\}\} *$", result)
                self.assertIsNotNone(variable, f"The UI tests job does not read {job}'s result.")
                self.assertRegex(result, r'"\$' + variable.group(1) + r'" *!= *"?success"?')
                variables.append(variable.group(1))
                display = {"ipad": "iPad", "iphone": "iPhone"}.get(family.group(1), family.group(1))
                shape = body.replace(display, "FAMILY").replace(family.group(1), "family")
                if part:
                    number = part.group(1)
                    self.assertRegex(body, rf"(?m)^    name: .*, part {number} of {count} *$",
                                     "A part's job name miscounts the parts.")
                    for spelling in (f"part {number} of", f'UI_TEST_PART: "{number}"',
                                     f"-part{number}"):
                        self.assertIn(spelling, shape)
                        shape = shape.replace(spelling, spelling.replace(number, "N"))
                tested.append((family.group(1), int(part.group(1)) if part else None))
                steps.add(shape)
        parts = {number for _, number in tested}
        expected = ({(family, number) for family in ("ipad", "iphone")
                     for number in range(1, count + 1)} if parts != {None}
                    else {("ipad", None), ("iphone", None)})
        self.assertEqual(sorted(tested, key=str), sorted(expected, key=str),
                         "Each family runs every part of the UI tests, each part once.")
        self.assertEqual(len(steps), 1,
                         "The UI test jobs differ in more than the family and the part.")
        # The check runs on every pull request and its failure fails the
        # job: a condition on its step that could skip it (a skipped step
        # leaves the job passed), or `continue-on-error` on the step or the
        # job, fails here (found in Codex's review, 2026-12-13).
        self.assertNotRegex(result, r"(?m)^    continue-on-error:",
                            "The UI tests job lets a failure through.")
        gate = next(job for job, body in jobs.items() if body == result)
        for step in job_steps(workflow_jobs(WORKFLOW.read_text())[gate]):
            with self.subTest(gate_step=step["name"]):
                self.assertTrue(unconditional(step["if"]),
                                "A step of the UI tests job can be skipped on a pull request.")
                self.assertIn(step["continue-on-error"], (None, "false"),
                              "A step of the UI tests job lets a failure through.")
        # Run the check itself: it passes only when every job passed, so
        # `&&` for `||`, or one job left out, fails here. With two jobs,
        # every pair of results; with more, every job alone failing,
        # cancelled or skipped while the rest passed, and all alike.
        script = re.search(r"(?m)^( +)run: *\|\n((?:\1 +.*(?:\n|$))+)", result)
        self.assertIsNotNone(script, "The UI tests job has no script to check the results.")
        script = textwrap.dedent(script.group(2))
        outcomes = ["success", "failure", "cancelled", "skipped"]
        if len(variables) <= 2:
            combinations = list(itertools.product(outcomes, repeat=len(variables)))
        else:
            combinations = [tuple(outcome for _ in variables) for outcome in outcomes]
            combinations += [tuple(outcome if index == odd else "success"
                                   for index in range(len(variables)))
                             for odd in range(len(variables)) for outcome in outcomes[1:]]
        for chosen in combinations:
            with self.subTest(results=chosen):
                environment = dict(os.environ, **dict(zip(variables, chosen)))
                ran = subprocess.run(["bash", "-c", script], env=environment,
                                     capture_output=True, text=True, timeout=30)
                self.assertEqual(ran.returncode == 0, all(c == "success" for c in chosen),
                                 ran.stdout + ran.stderr)

    # The script checks run in a job of their own, at the same time as the
    # unit tests, on the same Mac image (docs/DECISIONS.md, "Tests",
    # 2026-12-13). Their job waiting for another, running on another
    # image, having no time limit of its own, letting a failure through
    # (`|| true`, `continue-on-error`) or running anything but
    # `scripts/test.sh checks` fails this test.
    def test_the_script_checks_run_beside_the_unit_tests_on_a_mac(self):
        jobs = workflow_jobs(WORKFLOW.read_text())
        bodies = {job: "\n".join(lines) for job, lines in jobs.items()}
        checks = [job for job, body in bodies.items() if "scripts/test.sh checks" in body]
        self.assertEqual(len(checks), 1, checks)
        body = bodies[checks[0]]
        unit = next(text for text in bodies.values()
                    if re.search(r"(?m)^    name: *Unit tests *$", text))
        self.assertRegex(body, r"(?m)^    name: *Script checks *$")
        self.assertNotRegex(body, r"(?m)^    needs:",
                            "The script checks would wait instead of running beside the unit tests.")
        self.assertNotIn("continue-on-error", body)
        image = re.search(r"(?m)^    runs-on: *(\S+) *$", body)
        self.assertIsNotNone(image)
        self.assertIn(f"    runs-on: {image.group(1)}\n", unit + "\n",
                      "The script checks need the Mac image the unit tests use.")
        self.assertRegex(body, r"(?m)^    timeout-minutes: *\d+ *$")
        runs = [step for step in job_steps(jobs[checks[0]]) if "scripts/test.sh" in step["run"]]
        self.assertEqual([step["run"] for step in runs], ["scripts/test.sh checks\n"])
        self.assertIsNone(runs[0]["if"])
        self.assertNotIn("scripts/test.sh checks", unit)

    # Every Python suite in scripts/ runs on every pull request, in a job
    # the ruleset requires: in the workflow itself or in
    # `scripts/test.sh checks`, which records each failure for its own
    # file. A suite no such job runs, one run only by a step or job that a
    # condition can skip, or a checks line that swallows its failure or
    # blames another file, fails this test.
    def test_every_python_suite_runs_on_every_pull_request(self):
        suites = sorted(path.name for path in SCRIPT.parent.glob("test-*.py"))
        self.assertGreaterEqual(len(suites), 8, suites)
        self.assertEqual(suites_no_required_job_runs(WORKFLOW.read_text(), SCRIPT.read_text(),
                                                     suites), [],
                         "No required job runs these on every pull request.")

    # Counting a step a condition skips, a job with such a condition, a
    # step or job whose failure is let through (`continue-on-error`), a
    # job nothing requires, a job a required job waits for without
    # failing on its result, the checks mode in a job nothing requires, a
    # checks line that does not record its own failure, or a workflow
    # that does not run on pull requests fails this test.
    def test_a_suite_run_only_where_a_pull_request_may_skip_it_counts_as_not_run(self):
        workflow = textwrap.dedent("""\
            on:
              pull_request:
              push:
                branches: [main]

            jobs:
              unit:
                name: Unit tests
                needs: privacy
                if: ${{ !cancelled() }}
                runs-on: xcode-27
                steps:
                  - name: Check website contrast and links
                    run: python3 scripts/test-site.py
              checks:
                name: Script checks
                runs-on: xcode-27
                steps:
                  - name: Run the script checks
                    run: scripts/test.sh checks
              ui-result:
                name: UI tests
                needs: [checks]
                if: always()
                runs-on: ubuntu-latest
                steps:
                  - name: Check
                    env:
                      CHECKS: ${{ needs.checks.result }}
                    run: |
                      if [ "$CHECKS" != success ]; then
                        exit 1
                      fi
            """)
        script = ('if [ "$mode" = checks ]; then\n'
                  '    /usr/bin/python3 scripts/test-docs.py || failed+=(scripts/test-docs.py)\n'
                  'fi\n')
        suites = ["test-docs.py", "test-site.py"]
        self.assertEqual(suites_no_required_job_runs(workflow, script, suites), [])
        site = "        run: python3 scripts/test-site.py\n"
        checks = "        run: scripts/test.sh checks\n"
        cases = {
            "a step skipped on pull requests": (workflow.replace(
                site, "        if: github.event_name == 'workflow_dispatch'\n" + site),
                script, ["test-site.py"]),
            "a job skipped on pull requests": (workflow.replace(
                "    name: Script checks\n",
                "    name: Script checks\n    if: github.event_name == 'push'\n"),
                script, ["test-docs.py"]),
            "a job nothing requires": (workflow.replace("    name: Unit tests\n",
                                                        "    name: Website\n"),
                                       script, ["test-site.py"]),
            "the checks mode in a job nothing requires": (workflow.replace(
                "needs: [checks]", "needs: [unit]"), script, ["test-docs.py"]),
            "a job waited for whose result is not read": (workflow.replace(
                "        env:\n          CHECKS: ${{ needs.checks.result }}\n", ""),
                script, ["test-docs.py"]),
            "a job waited for whose failure is not refused": (workflow.replace(
                '"$CHECKS" != success', '"$CHECKS" = never'), script, ["test-docs.py"]),
            "a result read by a step a condition skips": (workflow.replace(
                "      - name: Check\n",
                "      - name: Check\n        if: github.event_name == 'push'\n"),
                script, ["test-docs.py"]),
            "a checks step skipped on pull requests": (workflow.replace(
                checks, "        if: ${{ github.event_name != 'pull_request' }}\n" + checks),
                script, ["test-docs.py"]),
            "a step whose failure is let through": (workflow.replace(
                site, site + "        continue-on-error: true\n"), script, ["test-site.py"]),
            "a job whose failure is let through": (workflow.replace(
                "    name: Unit tests\n", "    name: Unit tests\n    continue-on-error: true\n"),
                script, ["test-site.py"]),
            "a checks step whose failure is let through": (workflow.replace(
                checks, checks + "        continue-on-error: ${{ github.event_name == 'pull_request' }}\n"),
                script, ["test-docs.py"]),
            "a checks line that swallows its failure": (workflow, script.replace(
                "|| failed+=(scripts/test-docs.py)", "|| true"), ["test-docs.py"]),
            "no pull request trigger": (workflow.replace("  pull_request:\n", ""), script,
                                        suites),
        }
        for case, (text, mode, expected) in cases.items():
            with self.subTest(case):
                self.assertNotEqual(text + mode, workflow + script)
                self.assertEqual(suites_no_required_job_runs(text, mode, suites), expected)

    # The privacy check (docs/DECISIONS.md, "Personal details stay out of
    # the repository"). A value a job is given stays in its machine's memory
    # for the whole job, so the private list gets a job of its own, where
    # nothing from the pull request runs. Giving it to the unit job or to
    # any other step, running another step or action beside it, fetching
    # less than the whole history, keeping the checkout's credentials,
    # running the pull request's copy of the check with the list, passing
    # it more of the environment than it needs, or naming the secrets in a
    # comment (GitHub reads ${{ }} even in a script's comments) fails this
    # test.
    def test_the_private_list_reaches_a_job_of_its_own_and_main_s_check_alone(self):
        text = WORKFLOW.read_text()
        jobs = workflow_jobs(text)
        names = {job: next((line.split(":", 1)[1].strip() for line in lines
                            if re.match(r"    name: ", line)), None)
                 for job, lines in jobs.items()}
        privacy = next((job for job, name in names.items() if name == "Privacy check"), None)
        self.assertIsNotNone(privacy, 'tests.yml has no job named "Privacy check".')
        steps = job_steps(jobs[privacy])
        self.assertEqual(len(steps), 2, "The privacy job runs only the checkout and the check.")
        checkout, check = steps
        self.assertTrue((checkout["uses"] or "").startswith("actions/checkout@"), checkout)
        self.assertEqual(checkout["with"].get("fetch-depth"), "0")
        self.assertEqual(checkout["with"].get("persist-credentials"), "false")
        self.assertEqual(check["name"], "Check for personal details")
        self.assertIsNone(check["uses"])
        self.assertEqual(check["env"], {
            "BRICKSON_PRIVATE_WORDS": "${{ secrets.BRICKSON_PRIVATE_WORDS }}"})
        self.assertIn("/usr/bin/python3 -I", check["run"])
        self.assertIn("env -i ", check["run"])
        # Every way of naming the secrets context (secrets.X, secrets['X'],
        # toJSON(secrets)) counts, on every line, comments included.
        self.assertEqual(len(re.findall(r"\bsecrets\b", text)), 1,
                         "The private list must reach the privacy step alone.")

    # "Unit tests" is a required check, so it carries the privacy check's
    # result. Not waiting for the privacy job, being skipped when it fails
    # (a skipped required check reads as passed), running in a cancelled
    # run, or passing when the privacy job did not succeed fails this test;
    # so does the first-run step leaving the unit job, where no list is.
    def test_unit_tests_wait_for_the_privacy_check_and_fail_unless_it_passed(self):
        jobs = workflow_jobs(WORKFLOW.read_text())
        names = {job: next((line.split(":", 1)[1].strip() for line in lines
                            if re.match(r"    name: ", line)), None)
                 for job, lines in jobs.items()}
        privacy = next((job for job, name in names.items() if name == "Privacy check"), None)
        self.assertIsNotNone(privacy, 'tests.yml has no job named "Privacy check".')
        unit = next(job for job, name in names.items() if name == "Unit tests")
        body = "\n".join(jobs[unit])
        needs = re.search(r"^    needs: *\[?([^\]\n]+)\]? *$", body, re.M)
        self.assertIsNotNone(needs, "Unit tests does not wait for the privacy check.")
        self.assertIn(privacy, [job.strip() for job in needs.group(1).split(",")])
        self.assertRegex(body, r"(?m)^    if: *\$\{\{ *!cancelled\(\) *\}\} *$",
                         "Without a status function, a failed privacy check skips Unit tests, "
                         "and a skipped required check reads as passed.")
        steps = job_steps(jobs[unit])
        self.assertEqual(steps[0]["with"].get("fetch-depth"), "0")
        self.assertEqual(steps[1]["name"], "Check for personal details (first run)")
        self.assertEqual(steps[1]["env"], {})
        result = steps[-1]
        self.assertEqual(result["name"], "Check that the privacy check passed")
        variable = [name for name, value in result["env"].items()
                    if re.fullmatch(r"\$\{\{ *needs\." + re.escape(privacy)
                                    + r"\.result *\}\}", value)]
        self.assertEqual(len(variable), 1, "The unit job does not read the privacy job's result.")
        self.assertIn("if: ${{ !cancelled() }}", "\n".join(jobs[unit]))
        for outcome in ["success", "failure", "cancelled", "skipped", ""]:
            with self.subTest(result=outcome):
                ran = subprocess.run(["bash", "-e", "-c", result["run"]],
                                     env=dict(os.environ, **{variable[0]: outcome}),
                                     capture_output=True, text=True, timeout=30)
                self.assertEqual(ran.returncode == 0, outcome == "success",
                                 ran.stdout + ran.stderr)

    def privacy_fixture(self, main_has_check=True, branch_has_check=True, fetched=True):
        holder = tempfile.TemporaryDirectory()
        self.addCleanup(holder.cleanup)
        folder = Path(holder.name)
        remote, repo = folder / "remote.git", folder / "repo"
        record = folder / "record.json"
        # Variables a git hook or the caller's shell may set would point git
        # at another repository than the one named with -C.
        clean = {key: value for key, value in os.environ.items() if key not in (
            "GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR",
            "GIT_OBJECT_DIRECTORY", "GIT_ALTERNATE_OBJECT_DIRECTORIES", "GIT_PREFIX")}

        def git(*args):
            subprocess.run(["git", "-C", str(repo), "-c", "user.name=t",
                            "-c", "user.email=t@example.com", "-c", "commit.gpgsign=false",
                            "-c", "core.hooksPath=/dev/null", *args],
                           check=True, capture_output=True, env=clean)

        subprocess.run(["git", "init", "-q", "--bare", "-b", "main", str(remote)], check=True,
                       env=clean)
        subprocess.run(["git", "init", "-q", "-b", "main", str(repo)], check=True, env=clean)
        checker = repo / "scripts" / "privacy-check.py"
        checker.parent.mkdir()
        (repo / "README.md").write_text("Brickson\n")
        git("add", "README.md")
        if main_has_check:
            checker.write_text(stub_checker(record, "main"))
            git("add", "scripts/privacy-check.py")
        git("commit", "-q", "-m", "main")
        git("remote", "add", "origin", str(remote))
        git("push", "-q", "origin", "main")
        if not fetched:
            git("update-ref", "-d", "refs/remotes/origin/main")
        git("checkout", "-q", "-b", "feature")
        if branch_has_check:
            checker.write_text(stub_checker(record, "pull request"))
            git("add", "scripts/privacy-check.py")
        else:
            git("rm", "-q", "--ignore-unmatch", "scripts/privacy-check.py")
        git("commit", "-q", "--allow-empty", "-m", "change")
        # A tag named origin/main, which git reads before the remote's
        # branch: it must not stand in for main's copy.
        git("tag", "origin/main", "HEAD")
        event = folder / "event.json"
        event.write_text("{}")
        (folder / "temp").mkdir()
        environment = {"PATH": os.environ["PATH"], "HOME": str(folder),
                       "RUNNER_TEMP": str(folder / "temp"), "GITHUB_WORKSPACE": str(repo),
                       "GITHUB_ACTIONS": "true", "GITHUB_ACTOR": "someone",
                       "GITHUB_EVENT_NAME": "pull_request", "GITHUB_EVENT_PATH": str(event),
                       "GITHUB_REPOSITORY": "owner/repo", "UNRELATED": "not for the check"}
        return repo, record, environment

    def run_privacy_steps(self, repo, environment):
        steps = {step["name"]: step for lines in workflow_jobs(WORKFLOW.read_text()).values()
                 for step in job_steps(lines) if step["name"]}
        results = []
        for name, secret in [("Check for personal details", "made-up words"),
                             ("Check for personal details (first run)", None)]:
            self.assertTrue(name in steps, f'tests.yml has no step named "{name}".')
            step_environment = dict(environment)
            if secret is not None:
                step_environment["BRICKSON_PRIVATE_WORDS"] = secret
            results.append(subprocess.run(["bash", "-e", "-c", steps[name]["run"]],
                                          cwd=repo, env=step_environment,
                                          capture_output=True, text=True, timeout=60))
        return results

    def test_the_privacy_step_runs_main_s_copy_with_only_what_it_needs(self):
        if not os.access("/usr/bin/python3", os.X_OK):
            self.skipTest("the workflow runs /usr/bin/python3, which this machine lacks")
        repo, record, environment = self.privacy_fixture()
        # macOS's /usr/bin/python3 is a stub that starts the developer
        # tools' Python through xcrun, which sets the SDK's paths for the
        # tool it starts (xcrun(1)). They are allowed there alone, and never
        # with the step's own values, which the step must not pass on.
        sdk_paths = {"SDKROOT", "CPATH", "LIBRARY_PATH", "MANPATH"}
        # Not SDKROOT: where git is also such a stub, a made-up SDK could
        # stop git itself.
        environment.update(dict.fromkeys(sdk_paths - {"SDKROOT"}, "/from/the/step"))
        check, first_run = self.run_privacy_steps(repo, environment)
        self.assertEqual(check.returncode, 0, check.stdout + check.stderr)
        ran = json.loads(record.read_text())
        self.assertEqual((ran["copy"], ran["argv"], ran["isolated"]),
                         ("main", ["--ci", str(repo)], 1))
        self.assertEqual(ran["env"].get("BRICKSON_PRIVATE_WORDS"), "made-up words")
        allowed = {"PATH", "HOME", "LANG", "GITHUB_ACTIONS", "GITHUB_ACTOR", "GITHUB_EVENT_NAME",
                   "GITHUB_EVENT_PATH", "GITHUB_REPOSITORY", "BRICKSON_PRIVATE_WORDS",
                   # What the system itself adds to a process: a text
                   # encoding on macOS, and Python's own locale choice.
                   "__CF_USER_TEXT_ENCODING", "LC_CTYPE"}
        if sys.platform == "darwin":
            allowed |= sdk_paths
        self.assertLessEqual(set(ran["env"]), allowed)
        for name in sdk_paths & set(ran["env"]):
            self.assertNotIn("/from/the/step", ran["env"][name], name)
        self.assertEqual(ran["env"]["PATH"], "/usr/bin:/bin")
        # With main's copy in place, the first-run step runs nothing.
        record.unlink()
        self.assertEqual(first_run.returncode, 0, first_run.stdout + first_run.stderr)
        self.assertFalse(record.exists())

    def test_until_main_has_the_check_its_pull_request_runs_without_the_list(self):
        if not os.access("/usr/bin/python3", os.X_OK):
            self.skipTest("the workflow runs /usr/bin/python3, which this machine lacks")
        repo, record, environment = self.privacy_fixture(main_has_check=False)
        check, first_run = self.run_privacy_steps(repo, environment)
        self.assertEqual((check.returncode, first_run.returncode), (0, 0),
                         check.stderr + first_run.stderr)
        ran = json.loads(record.read_text())
        self.assertEqual(ran["copy"], "pull request")
        self.assertEqual(ran["argv"], ["--ci", "--no-list", str(repo)])
        self.assertNotIn("BRICKSON_PRIVATE_WORDS", ran["env"])
        # Neither main nor the pull request has it, or main was not
        # fetched: the job fails.
        repo, record, environment = self.privacy_fixture(main_has_check=False,
                                                         branch_has_check=False)
        self.assertNotEqual(self.run_privacy_steps(repo, environment)[1].returncode, 0)
        repo, record, environment = self.privacy_fixture(fetched=False)
        self.assertTrue(all(step.returncode for step in self.run_privacy_steps(repo, environment)))
        self.assertFalse(record.exists())

    # A checkout without `persist-credentials: false`, in a workflow or in
    # a local action one runs, fails this test, and so does any line that
    # names actions/checkout outside a step the reader read. By default
    # actions/checkout leaves the job's token where every later step can
    # read it; no step here needs it (docs/DECISIONS.md, "Reviews, updates
    # and GitHub settings", *Dependencies*).
    def test_every_checkout_leaves_no_token_behind(self):
        problems, checkouts = checkout_problems(REPOSITORY)
        self.assertEqual([message for _, _, message in problems], [])
        self.assertGreater(checkouts, 0, "No workflow checks out the repository.")

    # Reading steps wrongly (missing one, merging two, or losing a line's
    # number or depth) fails this test, so the test above cannot pass by not
    # seeing a checkout. Each job uses a form the reader must know: an
    # indented list under `steps:` with a comment after the key, and a list
    # at the key's own depth under an anchored `steps:`.
    def test_workflow_steps_are_read_one_by_one(self):
        steps = workflow_steps(textwrap.dedent("""\
            jobs:
              one:
                steps:  # the first job
                  # a comment
                  - uses: actions/checkout@v7
                    with:
                      persist-credentials: false
                  - name: Run
                    run: |
                      echo uses: actions/checkout@v7
              two:
                runs-on: ubuntu-latest
                steps: &shared
                - name: Check out
                  uses: "actions/checkout@v7"
                - run: echo two
            """))
        self.assertEqual(steps, [
            [(5, 8, "uses: actions/checkout@v7"), (6, 8, "with:"),
             (7, 10, "persist-credentials: false")],
            [(8, 8, "name: Run"), (9, 8, "run: |"), (10, 10, "echo uses: actions/checkout@v7")],
            [(14, 6, "name: Check out"), (15, 6, 'uses: "actions/checkout@v7"')],
            [(16, 6, "run: echo two")],
        ])

    # Every line that names actions/checkout, in any spelling GitHub may
    # accept, is either the `uses:` line of a step the reader read as a
    # checkout or reported. Reading an anchored, aliased, quoted-key,
    # block-scalar, next-line or flow checkout as checked, or comparing
    # counts rather than lines (a step read inside a block scalar would
    # then balance a flow checkout), fails this test; so does missing a
    # checkout spelled with capitals or a backslash, or reporting a
    # whole-line comment or another action.
    def test_a_checkout_the_reader_cannot_see_is_reported(self):
        text = textwrap.dedent("""\
            jobs:
              plain:
                steps:
                  - uses: actions/checkout@v7  # read
                  - name: Two
                    uses: 'Actions/Checkout@v7'  # read
                  - uses: actions\\checkout@v7  # read
                  - uses: actions/checkout-other@v1
                  # - uses: actions/checkout@v7
              hidden:
                steps:
                  - uses: &checkout actions/checkout@v7  # unread
                  - uses: *checkout
                  - "uses": actions/checkout@v7  # unread
                  - uses: >-
                      actions/checkout@v7  # unread
                  - uses:
                      actions/checkout@v7  # unread
                  - {uses: actions/checkout@v7}  # unread
                  - run: echo actions/checkout  # unread
              flow:
                steps: [uses: actions/checkout@v7]  # unread
              decoy:
                env:
                  NOTE: |
                    steps:
                      - uses: actions/checkout@v7  # read
                        with:
                          persist-credentials: false
                steps: [{uses: actions/checkout@v7}]  # unread
            """)
        lines = text.splitlines()
        marked = {mark: [n for n, line in enumerate(lines, 1) if line.endswith("# " + mark)]
                  for mark in ("read", "unread")}
        self.assertEqual([uses_line(step)[0] for step in checkout_steps(text)], marked["read"])
        self.assertEqual(unread_checkouts(text), marked["unread"])

    # A step counts as keeping no token only when `persist-credentials` is
    # false directly under its own `with:` (which may carry an anchor or be a
    # flow mapping), in any case GitHub reads as false: the key anywhere
    # else, true, an expression, or a `with:` given by alias, fails, and a
    # quoted `uses:` is still read as a checkout.
    def test_a_checkout_keeps_no_token_only_through_its_with(self):
        def step(body):
            steps = workflow_steps("steps:\n" + textwrap.indent(textwrap.dedent(body), "  "))
            self.assertEqual(len(steps), 1)
            return steps[0]

        self.assertEqual(step_uses(step("""\
            - name: Check out
              uses: 'actions/checkout@v7'  # quoted
            """)), "actions/checkout@v7")
        kept = {
            "under with": """\
                - uses: actions/checkout@v7
                  with:
                    fetch-depth: 0
                    persist-credentials: 'false'  # why
                """,
            "with first": """\
                - with:
                    persist-credentials: false
                  uses: actions/checkout@v7
                """,
            "capital false": """\
                - uses: actions/checkout@v7
                  with:
                    persist-credentials: "False"
                """,
            "anchored with": """\
                - uses: actions/checkout@v7
                  with: &no-token  # shared
                    persist-credentials: FALSE
                """,
            "flow with": """\
                - uses: actions/checkout@v7
                  with: { fetch-depth: 0, persist-credentials: false }
                """,
        }
        leaked = {
            "no setting": "- uses: actions/checkout@v7\n",
            "true": """\
                - uses: actions/checkout@v7
                  with:
                    persist-credentials: true
                """,
            "an expression": """\
                - uses: actions/checkout@v7
                  with:
                    persist-credentials: ${{ false }}
                """,
            "at the step's own depth": """\
                - uses: actions/checkout@v7
                  persist-credentials: false
                """,
            "under env": """\
                - uses: actions/checkout@v7
                  env:
                    persist-credentials: false
                """,
            "nested below with": """\
                - uses: actions/checkout@v7
                  with:
                    other:
                      persist-credentials: false
                """,
            "with ended before it": """\
                - uses: actions/checkout@v7
                  with:
                    fetch-depth: 0
                  name: Check out
                  persist-credentials: false
                """,
            "flow with, true": """\
                - uses: actions/checkout@v7
                  with: { persist-credentials: true }
                """,
            "flow with, inside a string": """\
                - uses: actions/checkout@v7
                  with: { note: "a, persist-credentials: false, b" }
                """,
            "with by alias": """\
                - uses: actions/checkout@v7
                  with: *no-token
                """,
            "a capitalised With": """\
                - uses: actions/checkout@v7
                  With:
                    persist-credentials: false
                """,
        }
        for name, body in kept.items():
            with self.subTest(name):
                self.assertTrue(step_keeps_no_token(step(body)))
        for name, body in leaked.items():
            with self.subTest(name):
                self.assertFalse(step_keeps_no_token(step(body)))

    # Leaving out the actions under .github, a local action a workflow or an
    # action runs (`uses: ./path`, with action.yml or action.yaml), or one
    # whose folder holds neither, fails this test.
    def test_local_actions_are_checked_with_the_workflows(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            files = {
                ".github/workflows/ci.yml": "steps:\n  - uses: ./tools/build\n  - uses: ./missing\n",
                ".github/actions/setup/action.yml":
                    "runs:\n  steps:\n    - uses: ./tools/build\n",
                "tools/build/action.yaml": "runs:\n  steps:\n    - uses: actions/checkout@v7\n",
                "tools/unused/action.yml": "runs:\n  steps:\n    - uses: actions/checkout@v7\n",
            }
            for name, text in files.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_text(text)
            self.assertEqual([str(path.relative_to(root)) for path in checked_files(root)], [
                ".github/workflows/ci.yml",
                ".github/actions/setup/action.yml",
                "tools/build/action.yaml",
                "missing/action.yml",
            ])

    # Stopping at a file that cannot be read (not UTF-8, or a local action
    # that is missing), reusing the previous file's text for it, or not
    # reporting it, fails this test: each file is checked on its own text,
    # and one that cannot be read is a problem of its own.
    def test_a_file_that_cannot_be_read_is_reported_and_the_rest_checked(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            files = {
                ".github/workflows/a.yml": b"steps:\n  - uses: \xff\xfe\n",
                ".github/workflows/b.yml":
                    b"steps:\n  - uses: actions/checkout@v7\n  - uses: ./missing\n"
                    b"flow: [actions/checkout@v7]\n",
                ".github/workflows/c.yml":
                    b"steps:\n  - uses: actions/checkout@v7\n"
                    b"    with:\n      persist-credentials: false\n",
            }
            for name, data in files.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_bytes(data)
            problems, checkouts = checkout_problems(root)
        found = [(name, line, next(kind for kind in ("cannot be read", "outside a step",
                                                     "keeps the job's token")
                                   if kind in message))
                 for name, line, message in problems]
        self.assertEqual(found, [
            (".github/workflows/a.yml", None, "cannot be read"),
            (".github/workflows/b.yml", 4, "outside a step"),
            (".github/workflows/b.yml", 2, "keeps the job's token"),
            ("missing/action.yml", None, "cannot be read"),
        ])
        self.assertEqual(checkouts, 2)

    # Changing a `uses:` line, or adding a workflow or a step that runs an
    # action, without running `gh actions-lock` again fails this test; so
    # does a lockfile that is gone or that this reader no longer reads, and
    # a workflow with no actions read (docs/DECISIONS.md, *Dependencies*).
    def test_every_action_a_workflow_runs_is_in_the_lockfile(self):
        problems, actions = lockfile_problems(REPOSITORY)
        self.assertEqual([message for _, _, message in problems], [])
        self.assertGreater(actions, 0, "No workflow step that runs an action was read.")

    # Matching an action in another workflow's list or under `dependencies:`,
    # comparing names with their case or their path in the action's
    # repository, checking local actions, or stopping at a file that cannot
    # be read, fails this test.
    def test_an_action_the_lockfile_does_not_record_is_reported(self):
        lock = textwrap.dedent("""\
            # Do not edit by hand.
            version: 'v0.0.3'
            workflows:
                '.github/workflows/a.yml':
                    - 'actions/checkout@v7.0.1'
                    - 'github/codeql-action@v4.39.3'
                '.github/workflows/b.yml':
                    - 'actions/upload-artifact@v7.0.0'
            dependencies:
                'actions/deploy-pages@v5.0.0':
                    ref: 'v5.0.0'
                    uses:
                        - 'actions/cache@v4.0.0'
            """)
        self.assertEqual(locked_workflows(lock), {
            ".github/workflows/a.yml": {"actions/checkout@v7.0.1", "github/codeql-action@v4.39.3"},
            ".github/workflows/b.yml": {"actions/upload-artifact@v7.0.0"},
        })
        files = {
            ".github/workflows/actions.lock": lock.encode(),
            ".github/workflows/a.yml": b"""\
steps:
  - uses: Actions/Checkout@v7.0.1
  - uses: github/codeql-action/init@v4.39.3
  - uses: ./tools/build
  - uses: $/tools/build
  - uses: docker://alpine:3
  - run: echo no action here
  - uses: actions/checkout@v7
  - uses: actions/upload-artifact@v7.0.0
  - uses: actions/deploy-pages@v5.0.0
""",
            ".github/workflows/b.yaml": b"steps:\n  - uses: actions/upload-artifact@v7.0.0\n",
            ".github/workflows/c.yml": b"steps:\n  - uses: \xff\xfe\n",
            ".github/workflows/d.yml":
                b"steps:\n  - run: echo no action here\n  - uses: actions/cache@v4.0.0\n",
        }
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for name, data in files.items():
                (root / name).parent.mkdir(parents=True, exist_ok=True)
                (root / name).write_bytes(data)
            problems, actions = lockfile_problems(root)
        self.assertEqual([(name, line) for name, line, _ in problems], [
            (".github/workflows/a.yml", 8),
            (".github/workflows/a.yml", 9),
            (".github/workflows/a.yml", 10),
            (".github/workflows/b.yaml", 2),
            (".github/workflows/c.yml", None),
            (".github/workflows/d.yml", 3),
        ])
        self.assertEqual(actions, 7)

    # A lockfile that is missing, not UTF-8, empty, or in a format the
    # reader does not know must not read as "nothing to report".
    def test_a_lockfile_that_cannot_be_read_is_reported(self):
        for name, data in {"missing": None, "not UTF-8": b"\xff\xfe", "empty": b"",
                           "another format": b"workflows:\n  ci: [actions/checkout@v7]\n"}.items():
            with self.subTest(name), tempfile.TemporaryDirectory() as folder:
                root = Path(folder)
                (root / ".github/workflows").mkdir(parents=True)
                (root / ".github/workflows/a.yml").write_text(
                    "steps:\n  - uses: actions/checkout@v7\n")
                if data is not None:
                    (root / ".github/workflows/actions.lock").write_bytes(data)
                problems, actions = lockfile_problems(root)
                self.assertEqual([(file, line) for file, line, _ in problems],
                                 [(".github/workflows/actions.lock", None)])
                self.assertEqual(actions, 0)

    # Dropping the pull request trigger, narrowing it in any way (a required
    # check that never arrives leaves every pull request waiting), an `if:`
    # that skips the job or a step, a failure that does not fail the job,
    # widening the token, renaming the job, leaving the extension unpinned,
    # checking with --verify-local, which proves no commit, or putting a
    # flag that takes a moved tag's new commit in any workflow fails this
    # test.
    def test_the_lockfile_is_verified_on_every_pull_request(self):
        text = "\n".join(line for line in VERIFY_LOCKFILE.read_text().splitlines()
                         if not line.lstrip().startswith("#"))
        self.assertRegex(text, r"(?m)^on:\n  pull_request: *\n  \S")
        self.assertRegex(text, r"(?m)^  push:\n    branches: \[main\] *$")
        self.assertNotRegex(text, r"(?m)^ +(- )?(if|continue-on-error):")
        self.assertRegex(text, r"(?m)^permissions:\n  contents: read\n+\S")
        self.assertEqual(text.count("permissions:"), 1)
        self.assertNotIn("pull_request_target", text)
        jobs = workflow_jobs(text)
        self.assertEqual(len(jobs), 1, jobs)
        body = "\n".join(next(iter(jobs.values())))
        self.assertRegex(body, r"(?m)^    name: Verify lockfile *$")
        install = re.search(
            r"(?m)^ +(- )?run: gh extension install github/gh-actions-lock --pin v\d+\.\d+\.\d+ *$",
            body)
        self.assertIsNotNone(install, "The extension is not installed at a pinned release.")
        verify = re.search(r"(?m)^ +(- )?run: gh actions-lock --verify *$", body)
        self.assertIsNotNone(verify, "The job does not run `gh actions-lock --verify`.")
        self.assertLess(install.start(), verify.start())
        for path in sorted((REPOSITORY / ".github/workflows").glob("*.y*ml")):
            with self.subTest(workflow=path.name):
                self.assertNotRegex(path.read_text(), r"--accept-moved|--relock")

    # Writing an Xcode version or app path into the workflow fails this test.
    def test_the_workflow_names_no_xcode_version(self):
        pinned = [line.strip() for line in WORKFLOW.read_text().splitlines()
                  if not line.lstrip().startswith("#")
                  and re.search(r"Xcode_\d|DEVELOPER_DIR|xcode-version", line)]
        self.assertEqual(pinned, [])


# What GitHub's agent on the machine logs, as runner 2.338's
# Runner.Listener writes it (actions/runner, JobDispatcher.cs): the job
# arrives, its hold is renewed every minute, the service asks for the
# cancel, and the job ends. Between them, lines that say nothing about
# the job.
AGENT_RUNNER_LOG = """\
[2026-11-21 14:00:00Z INFO JobDispatcher] Job request 0 for plan p1 job j1 received.
[2026-11-21 14:00:00Z INFO MessageListener] Unrelated: the listener's own business
[2026-11-21 14:00:00Z INFO ProcessInvokerWrapper]   Force kill process on cancellation: 'True'
   at System.Threading.CancellationToken.ThrowOperationCanceledException() in a stack trace
[2026-11-21 14:00:01Z INFO JobDispatcher] Successfully renew job j1, job is valid till 2026-11-21 14:10:01Z
[2026-11-21 14:01:01Z ERR  JobDispatcher] Catch exception during renew runner job j1.
[2026-11-21 14:01:02Z INFO JobDispatcher] Retrying lock renewal for job j1. Job is valid until 2026-11-21 14:10:01Z.
[2026-11-21 14:01:20Z INFO JobDispatcher] Successfully renew job j1, job is valid till 2026-11-21 14:11:20Z
[2026-11-21 14:01:21Z ERR  JobDispatcher] HttpRequestException: Authorization: Bearer SECRET-ONE at https://x.example/up?sv=1&sig=SECRET-TWO&se=2 eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJTRUNSRVQifQ.c2lnbmF0dXJl ghs_SECRETTHREE0123456789abcdEF token=SECRET-FOUR eyJydW5uZXIiOiJTRUNSRVQifQ
[2026-11-21 14:05:00Z INFO JobDispatcher] Job cancellation request j1 received, cancellation timeout 5 minutes.
[2026-11-21 14:05:01Z INFO JobDispatcher] Send job cancellation message to worker for job j1.
""" + "".join(f"[2026-11-21 14:05:02Z INFO Terminal] quiet line {n}\n" for n in range(1, 51)) + """\
[2026-11-21 14:06:00Z INFO JobDispatcher] finish job request for job j1 with result: Canceled
"""

AGENT_WORKER_LOG = """\
[2026-11-21 14:00:02Z INFO Worker] Unrelated: the worker's own business
      "condition": "cancelled()", in the job's description
                      "v": "pull request text that mentions a cancel"
[2026-11-21 14:00:03Z INFO ProcessInvokerWrapper]   Force kill process on cancellation: 'False'
[2026-11-21 14:05:01Z INFO Worker] Cancellation/Shutdown message received.
[2026-11-21 14:05:02Z INFO StepsRunner] Job was CANCELLED by the user.
"""


class GitHubAgentLogTests(unittest.TestCase):
    """When GitHub cancels a job, scripts/github-agent-log.sh saves, beside
    the job's test results, what GitHub's agent on the machine logged about
    its hold on the job and its cancelling. It only reads, and always ends
    with status 0, so it never changes how a job ended."""

    def setUp(self):
        holder = tempfile.TemporaryDirectory()
        self.addCleanup(holder.cleanup)
        self.folder = Path(holder.name)
        self.agent = self.folder / "agent"
        diag = self.agent / "_diag"
        diag.mkdir(parents=True)
        (diag / "Runner_20261121-140000-utc.log").write_text(AGENT_RUNNER_LOG)
        (diag / "Worker_20261121-140001-utc.log").write_text(AGENT_WORKER_LOG)
        (diag / "pages").mkdir()
        (diag / "pages" / "Unrelated.log").write_text("renew from a page, not the agent's log\n")
        # A stand-in for ps, so a run here never finds the real agent of
        # the machine it runs on (GitHub's own, when CI runs these tests).
        # It records each call, lists FIXTURE_PS, or a program's arguments
        # with a secret in them when asked for those, and with
        # FIXTURE_PS_SLEEP set never answers in time.
        stubs = self.folder / "stubs"
        stubs.mkdir()
        self.ps_calls = self.folder / "ps-calls.txt"
        ps = stubs / "ps"
        ps.write_text('#!/bin/bash\n'
                      'echo "$*" >> "$FIXTURE_PS_CALLS"\n'
                      '[ -z "$FIXTURE_PS_SLEEP" ] || exec sleep "$FIXTURE_PS_SLEEP"\n'
                      'case "$*" in\n'
                      '    *args*|*command*) printf "%s" "  41 01:02 /opt/agent/bin/Runner.Listener '
                      'run --jitconfig SECRET-ARGUMENT\n" ;;\n'
                      '    *) printf "%s" "$FIXTURE_PS" ;;\n'
                      'esac\n')
        ps.chmod(0o755)
        self.environment = {
            "PATH": f"{stubs}{os.pathsep}{os.environ.get('PATH', '/usr/bin:/bin')}",
            "HOME": str(self.folder), "LANG": "C",
            "GITHUB_JOB": "unit", "GITHUB_RUN_ID": "1234", "GITHUB_RUN_ATTEMPT": "2",
            "GITHUB_AGENT_FOLDER": str(self.agent),
            "GITHUB_AGENT_KNOWN_FOLDERS": str(self.folder / "not-there"),
            "FIXTURE_PS": "", "FIXTURE_PS_CALLS": str(self.ps_calls),
        }

    def run_log(self, *arguments, cwd=None, **environment):
        variables = dict(self.environment, **environment)
        variables = {key: value for key, value in variables.items() if value is not None}
        return subprocess.run([str(AGENT_LOG), *arguments], cwd=cwd or self.folder,
                              env=variables, capture_output=True, text=True, timeout=60)

    def snapshot(self, folder):
        return {path: (path.stat().st_size, path.stat().st_mtime_ns)
                for path in sorted(folder.rglob("*"))}

    # Committing the script without its executable bit, so the workflow's
    # `scripts/github-agent-log.sh` fails with 126 behind its `|| true`,
    # fails this test.
    def test_the_script_can_be_run(self):
        self.assertTrue(os.access(AGENT_LOG, os.X_OK),
                        f"{AGENT_LOG.name} is not executable (git update-index --chmod=+x).")

    # Leaving out the lines about the agent's hold on the job (its renewals
    # and their failures), the service's cancel request or the job's end,
    # matching them only in one case, reading a file other than the
    # agent's Runner_ and Worker_ logs, copying lines that say nothing
    # about the job (the agent's note on every program it starts, a stack
    # trace, the job's description and the pull request text the Worker
    # log holds), a wrong time, or leaving out the job's ids or the load,
    # fails this test.
    def test_the_lines_about_the_hold_and_the_cancelling_are_kept(self):
        results = self.folder / "results"
        ran = self.run_log(str(results))
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        saved = (results / "github-agent-log.txt").read_text()
        for line in ["Successfully renew job j1, job is valid till 2026-11-21 14:10:01Z",
                     "Catch exception during renew runner job j1.",
                     "Retrying lock renewal for job j1.",
                     "Job cancellation request j1 received, cancellation timeout 5 minutes.",
                     "Send job cancellation message to worker for job j1.",
                     "finish job request for job j1 with result: Canceled",
                     "Cancellation/Shutdown message received.",
                     "Job was CANCELLED by the user."]:
            with self.subTest(line=line):
                self.assertIn(line, saved)
        for line in ["Unrelated: the listener's own business",
                     "Unrelated: the worker's own business",
                     "renew from a page", "Force kill process on cancellation",
                     "in a stack trace", "in the job's description",
                     "pull request text"]:
            with self.subTest(left_out=line):
                self.assertNotIn(line, saved)
        # The Runner log's last 40 lines come whole; its earlier quiet
        # lines do not.
        self.assertIn("quiet line 50", saved)
        self.assertIn("quiet line 12", saved)
        self.assertNotIn("quiet line 11\n", saved)
        self.assertIn(str(self.agent), saved)
        for field in ["unit", "1234", "attempt 2"]:
            self.assertIn(field, saved)
        written = re.search(r"Written: (\d{4}-\d\d-\d\dT\d\d:\d\d:\d\dZ)", saved)
        self.assertIsNotNone(written, saved)
        stamp = calendar.timegm(time.strptime(written.group(1), "%Y-%m-%dT%H:%M:%SZ"))
        self.assertLess(abs(stamp - time.time()), 120, written.group(1))
        self.assertRegex(saved, r"Load[^\n]*: \S")
        # The answer the record is for, ahead of the lines it comes from.
        self.assertRegex(saved, r"(?s)Last successful renewal: [^\n]*14:11:20Z.*"
                                r"First trouble renewing: [^\n]*Catch exception during renew.*"
                                r"Cancellation request: [^\n]*Job cancellation request j1 received")

    # Printing nothing, or something other than what was saved, so a
    # cancelled job's own log does not show it, fails this test.
    def test_what_is_saved_is_also_printed(self):
        results = self.folder / "results"
        ran = self.run_log(str(results))
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        self.assertEqual(ran.stdout, (results / "github-agent-log.txt").read_text())

    # Writing anywhere but the one file in the results folder it is given
    # (or build/TestResults with none), or changing anything in the
    # agent's folder, fails this test.
    def test_it_writes_one_file_in_the_results_folder_and_only_reads_the_agents(self):
        before = self.snapshot(self.agent)
        results = self.folder / "deep" / "results"
        ran = self.run_log(str(results))
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        self.assertEqual([path.name for path in results.iterdir()], ["github-agent-log.txt"])
        self.assertEqual(self.snapshot(self.agent), before)
        workspace = self.folder / "workspace"
        workspace.mkdir()
        ran = self.run_log(cwd=workspace)
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        self.assertEqual(sorted(str(path.relative_to(workspace)) for path in workspace.rglob("*")),
                         ["build", "build/TestResults", "build/TestResults/github-agent-log.txt"])

    # Stopping, or ending with an error, when the results folder cannot be
    # written fails this test; the record still reaches the job's log.
    def test_a_results_folder_that_cannot_be_written_still_ends_0(self):
        blocker = self.folder / "a-file"
        blocker.write_text("not a folder\n")
        ran = self.run_log(str(blocker / "results"))
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        self.assertIn("could not be written", ran.stdout + ran.stderr)
        self.assertIn("Job cancellation request j1 received", ran.stdout)

    # Ending with an error, or saying nothing, when the agent's folder is
    # not found, listing processes by a "runner" anywhere in their path
    # (every path under GitHub's home folder holds one) rather than in
    # their own name, or printing their arguments (GitHub's agent can be
    # started with its credentials in them), fails this test.
    def test_no_agent_folder_is_said_and_still_ends_0(self):
        results = self.folder / "results"
        ran = self.run_log(str(results), GITHUB_AGENT_FOLDER=str(self.folder / "nowhere"),
                           FIXTURE_PS="  41 01:02 /opt/agent/bin/Runner.Listener\n"
                                      "  42 00:10 /Users/runner/work/tool\n")
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        saved = (results / "github-agent-log.txt").read_text()
        self.assertIn("No folder of GitHub's agent", saved)
        self.assertIn(str(self.folder / "nowhere"), saved)
        self.assertIn("41 01:02 /opt/agent/bin/Runner.Listener", saved)
        self.assertNotIn("/Users/runner/work/tool", saved)
        self.assertNotIn("SECRET", saved)
        self.assertNotIn("Job cancellation request", saved)

    # Not finding the agent from its running Runner.Worker or
    # Runner.Listener, as on GitHub's machines, where no variable names
    # its folder, fails this test.
    def test_the_agents_folder_is_found_from_its_running_process(self):
        results = self.folder / "results"
        ran = self.run_log(str(results), GITHUB_AGENT_FOLDER=None,
                           FIXTURE_PS=f"  77 03:00 {self.agent}/bin/Runner.Worker\n")
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        saved = (results / "github-agent-log.txt").read_text()
        self.assertIn(f"Agent folder: {self.agent}", saved)
        self.assertIn("Job cancellation request j1 received", saved)

    # Starting ps before trying the folders GitHub's agent is known to
    # use, when one of them holds its log, fails this test: on GitHub's
    # busy Macs one `ps` has taken minutes (docs/DECISIONS.md, "Tests",
    # 2026-11-04), and the results' upload waits for this step.
    def test_a_known_folder_is_read_without_starting_ps(self):
        results = self.folder / "results"
        ran = self.run_log(str(results), GITHUB_AGENT_FOLDER=None,
                           GITHUB_AGENT_KNOWN_FOLDERS=f"{self.folder / 'not-there'}:{self.agent}",
                           FIXTURE_PS="  77 03:00 /elsewhere/bin/Runner.Worker\n")
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        self.assertIn(f"Agent folder: {self.agent}", (results / "github-agent-log.txt").read_text())
        self.assertFalse(self.ps_calls.exists(), self.ps_calls.read_text() if self.ps_calls.exists() else "")

    # Waiting for a ps that does not answer past its limit fails this
    # test.
    def test_a_ps_that_does_not_answer_is_given_up(self):
        results = self.folder / "results"
        started = time.monotonic()
        ran = self.run_log(str(results), GITHUB_AGENT_FOLDER=None, GITHUB_AGENT_PS_SECONDS="1",
                           FIXTURE_PS_SLEEP="30")
        self.assertLess(time.monotonic() - started, 20)
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        self.assertIn("No folder of GitHub's agent", (results / "github-agent-log.txt").read_text())

    # Starting any program but sysctl and awk where the agent's folder is
    # known fails this test. After a cancel GitHub gives a job's last
    # steps five minutes, and on its busy Macs each program started took
    # seconds: a first version, starting about forty, kept the results'
    # upload after it from finishing in two jobs of five
    # (docs/log/2026-11-21-github-agent-log.md).
    def test_only_sysctl_and_awk_are_started_where_the_folder_is_known(self):
        results = self.folder / "results"
        results.mkdir()
        only = self.folder / "only"
        only.mkdir()
        for tool in ("sysctl", "awk"):
            found = shutil.which(tool, path=os.environ.get("PATH", "") + ":/usr/sbin:/sbin")
            if found:
                (only / tool).symlink_to(found)
        ran = self.run_log(str(results), PATH=str(only), GITHUB_AGENT_FOLDER=None,
                           GITHUB_AGENT_KNOWN_FOLDERS=str(self.agent))
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        self.assertEqual(ran.stderr, "")
        saved = (results / "github-agent-log.txt").read_text()
        self.assertEqual(ran.stdout, saved)
        for line in [f"Agent folder: {self.agent}", "Written: ",
                     "Job cancellation request j1 received", "quiet line 50",
                     "Job was CANCELLED by the user."]:
            self.assertIn(line, saved)
        # A job cancelled before its results folder existed: mkdir too.
        found = shutil.which("mkdir")
        if found:
            (only / "mkdir").symlink_to(found)
        missing = self.folder / "missing" / "results"
        ran = self.run_log(str(missing), PATH=str(only), GITHUB_AGENT_FOLDER=None,
                           GITHUB_AGENT_KNOWN_FOLDERS=str(self.agent))
        self.assertEqual((ran.returncode, ran.stderr), (0, ""), ran.stdout + ran.stderr)
        self.assertIn("Job cancellation request j1 received",
                      (missing / "github-agent-log.txt").read_text())

    # Copying a token, a credential or a signed address's signature from
    # the agent's log into the public download or the job's log fails
    # this test.
    def test_tokens_and_signatures_are_removed(self):
        results = self.folder / "results"
        ran = self.run_log(str(results))
        self.assertEqual(ran.returncode, 0, ran.stdout + ran.stderr)
        saved = (results / "github-agent-log.txt").read_text()
        self.assertIn("HttpRequestException: Authorization: ", saved)
        self.assertIn("sig=[removed]&se=2", saved)
        self.assertIn("token=[removed]", saved)
        for text in (saved, ran.stdout):
            self.assertNotIn("SECRET", text)
            self.assertNotIn("eyJzdWIi", text)
            self.assertNotIn("eyJydW5u", text)

    # A job that runs scripts/test.sh without the step, the step running
    # whenever the job ends (or never), after the results are uploaded, on
    # another folder than the one uploaded, or able to fail the job, fails
    # this test.
    def test_every_job_that_runs_the_tests_keeps_the_agents_log_when_cancelled(self):
        testing = {job: lines for job, lines in workflow_jobs(WORKFLOW.read_text()).items()
                   if any("scripts/test.sh" in line for line in lines)}
        # The unit tests, the script checks and every part on both families.
        self.assertEqual(len(testing), 2 + 2 * ui_test_part_count(), sorted(testing))
        for job, lines in testing.items():
            with self.subTest(job=job):
                steps = job_steps(lines)
                names = [step["name"] for step in steps]
                self.assertIn("Keep what GitHub's agent logged about the cancelling", names)
                index = names.index("Keep what GitHub's agent logged about the cancelling")
                step, upload = steps[index], steps[index + 1]
                self.assertRegex(step["if"] or "", r"^(\$\{\{ *)?cancelled\(\)( *\}\})?$")
                self.assertEqual(upload["name"], "Keep the test results")
                self.assertEqual(step["run"], "scripts/github-agent-log.sh build/TestResults || true\n")
                self.assertEqual(upload["with"].get("path"), "build/TestResults")


if __name__ == "__main__":
    unittest.main()
