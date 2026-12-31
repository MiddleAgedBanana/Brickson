#!/usr/bin/env bash
# Builds Brickson and runs its tests. The same script runs on your Mac and
# on GitHub's Mac machines (.github/workflows/tests.yml).
#
#   scripts/test.sh          the unit tests: fast, required before every commit
#   scripts/test.sh ui       the UI tests: launch the real app and drive it
#   scripts/test.sh device   a build for a real iPhone or iPad (no tests).
#                            Without DEVELOPMENT_TEAM in project.yml it builds
#                            unsigned: a check that the code compiles for a
#                            device, with nothing you can install.
#   scripts/test.sh checks   the Python checks of the repository's scripts
#                            and documents: no build and no simulator.
#
# Anything after the mode goes to xcodebuild, for example one test (a Swift
# Testing name needs its parentheses):
#
#   scripts/test.sh unit '-only-testing:BricksonTests/PaletteTests/theContrastFormulaMatchesWCAG()'
#
# Which simulator. By default the newest iPad Pro 13-inch simulator (any iPad
# if there is none) whose iOS lies between the app's deployment target and
# the SDK of the Xcode in use. It is chosen by device type, never by name, so
# a renamed simulator still counts. To choose another:
#
#   SIMULATOR_FAMILY=iphone scripts/test.sh ui     the newest standard iPhone
#   DESTINATION='platform=iOS Simulator,id=<udid>' scripts/test.sh
#
# One part of the UI tests. CI runs the UI tests in parts, each on a machine
# of its own at the same time; scripts/ui-test-parts.py says which test
# classes each part runs, and every class runs in one part:
#
#   UI_TEST_PART=2 SIMULATOR_FAMILY=ipad scripts/test.sh ui
#
# How long the UI tests wait. Each wait ends as soon as what it waits for
# happens; its limit only decides when a stuck app fails. On CI (CI=true)
# the limits are three times their normal length, since GitHub's Macs are
# sometimes overloaded; strict limits never stretch. To choose another
# multiple:
#
#   BRICKSON_UI_WAIT_SCALE=2 scripts/test.sh ui
#
# The script says which simulator it chose, starts it and waits until it has
# finished starting (a DESTINATION's simulator too). A device this script
# boots is shut down after its run, before the next family starts; a device
# that was already running is left running.
# Before UI tests it turns off the keyboard's minimized bar, so typing tests
# see the full software keyboard people actually use, and launches the app
# once so the first test doesn't pay for a cold simulator. On a simulator
# this script started, the simulator's start-up work runs in macOS's
# background band from the moment it has started until the build (and
# that launch) are done, so GitHub's agent and the build come first; every
# one of its processes is then returned to normal priority, and that is
# checked; a run whose check fails stops there. Before any tests it then
# waits (up to twenty minutes on a slow machine, a few seconds on a fast
# one) until the Mac is no longer busy with the simulator's start.
#
# Every test run keeps its results, with a screenshot of each UI test
# failure, in build/TestResults/<mode>-<family>.xcresult (open it in Xcode;
# one part of the UI tests writes ui-<family>-part<n>.xcresult),
# and prints how many tests ran. A run in which no test ran fails. Beside
# it, simulator-load-<family>.txt records which of the simulator's
# processes used the Mac's processors from before it started until it was
# tested, and GitHub's agent's share; on a simulator this script started,
# the lock-screen wallpaper extensions are paused and the record says when
# its processes were lowered and returned.
set -euo pipefail
cd "$(dirname "$0")/.."

mode="${1:-unit}"
if [ "$#" -gt 0 ]; then
    shift
fi

# The Python checks: the documents' cross-references resolve, the
# Claude Code guard in .claude/hooks still blocks what AGENTS.md forbids,
# the privacy check still finds what it must (docs/DECISIONS.md,
# "Personal details stay out of the repository"), the bridge to Codex
# and agy still runs them safely, the code holds nothing AGENTS.md
# forbids that a script can find (docs/DECISIONS.md, "A check for code
# the app must never contain"), and the Copilot request asks once, only
# for code (docs/DECISIONS.md, "Code review"). None needs a build or a
# simulator, so CI runs them in a job of their own, "Script checks", at
# the same time as the unit tests rather than before them
# (docs/DECISIONS.md, "Tests", 2026-12-13). They run with the Mac's own Python, as they always have.
# Every check runs even when an earlier one fails, so one run shows every
# failure; the run then fails and names each one that did.
if [ "$mode" = checks ]; then
    if [ "$#" -gt 0 ] || [ -n "${UI_TEST_PART:-}" ]; then
        echo "scripts/test.sh checks takes no arguments: it runs every check." >&2
        exit 2
    fi
    failed=()
    /usr/bin/python3 scripts/test-docs.py || failed+=(scripts/test-docs.py)
    /usr/bin/python3 scripts/test-hooks.py || failed+=(scripts/test-hooks.py)
    /usr/bin/python3 scripts/test-privacy.py || failed+=(scripts/test-privacy.py)
    /usr/bin/python3 scripts/test-agent-bridge.py || failed+=(scripts/test-agent-bridge.py)
    /usr/bin/python3 scripts/test-forbidden-code.py || failed+=(scripts/test-forbidden-code.py)
    /usr/bin/python3 scripts/test-copilot-review.py || failed+=(scripts/test-copilot-review.py)
    if [ "${#failed[@]}" -gt 0 ]; then
        echo "These script checks failed: ${failed[*]}" >&2
        exit 1
    fi
    echo "All script checks passed."
    exit 0
fi

if ! command -v xcodegen >/dev/null 2>&1; then
    echo "XcodeGen is not installed. Install it with: brew install xcodegen" >&2
    exit 1
fi
# Which tools made this run, for anyone reading the log later.
echo "Xcode: $(xcodebuild -version | tr '\n' ' ')"
echo "XcodeGen: $(xcodegen --version)"

# How long the UI tests' waits may last, as a multiple of their normal
# limits (BricksonUITests/UIWait.swift; docs/DECISIONS.md, "Tests"): 3 on
# CI, where GitHub's Macs are sometimes so overloaded that a working app
# answers after a normal limit, and 1 elsewhere. BRICKSON_UI_WAIT_SCALE
# chooses another. xcodebuild hands each TEST_RUNNER_ variable to the
# tests without the prefix. Limits marked strict never stretch.
if [ -n "${BRICKSON_UI_WAIT_SCALE:-}" ]; then
    ui_wait_scale="$BRICKSON_UI_WAIT_SCALE"
elif [ "${CI:-}" = true ]; then
    ui_wait_scale=3
else
    ui_wait_scale=1
fi
export TEST_RUNNER_BRICKSON_UI_WAIT_SCALE="$ui_wait_scale"
if [ "$mode" = ui ]; then
    echo "UI test waits: a scale of $ui_wait_scale asked for; the tests hold it between 1 and 5 and never stretch a strict limit (BricksonUITests/UIWait.swift)"
fi

# The Xcode project is generated from project.yml every time, so it always
# matches the files on disk.
xcodegen generate --quiet

project=(-project Brickson.xcodeproj)
# Builds go here rather than Xcode's shared DerivedData folder, so each
# checkout (and each agent's worktree) builds on its own and later steps
# can find what the build wrote. scripts/test-runner.py points both
# folders elsewhere.
derived_data="${DERIVED_DATA_DIR:-build/DerivedData}"
results_dir="${TEST_RESULTS_DIR:-build/TestResults}"
catalog="${STRING_CATALOG:-Brickson/Resources/Localizable.xcstrings}"

# Prints one build setting of the app, as Xcode reads it from the
# generated project; nothing when it is not set. Asked by the scheme and
# with this run's own folder: asked by the target, Xcode leaves a folder for
# this checkout in its shared DerivedData.
build_setting() {
    xcodebuild "${project[@]}" -scheme Brickson -derivedDataPath "$derived_data" \
        -showBuildSettings -json | /usr/bin/python3 -c '
import json, sys
text = sys.stdin.read()
entries = json.loads(text[text.find("["):])
print(next((entry.get("buildSettings", {}).get(sys.argv[1], "") for entry in entries), ""))
' "$1"
}

# Prints the oldest iOS the app runs on: its deployment target
# (IPHONEOS_DEPLOYMENT_TARGET in project.yml). No version is written into
# this script (docs/DECISIONS.md, "Build with Apple's current Xcode").
deployment_target() {
    local value
    value="$(build_setting IPHONEOS_DEPLOYMENT_TARGET)" || return 1
    if [ -z "$value" ]; then
        echo "Could not read IPHONEOS_DEPLOYMENT_TARGET from the project." >&2
        return 1
    fi
    echo "$value"
}

# Prints the id of the newest simulator of a family ("ipad" or "iphone")
# that can run the tests: its iOS is no older than the deployment target
# and no newer than the simulator SDK of the Xcode in use, which cannot run
# a newer simulator. scripts/choose-simulator.py says which it chose.
newest_simulator() {
    # Called inside $(...), where set -e does not stop at a failure, so
    # each step stops the function itself.
    local family="$1" oldest newest
    oldest="$(deployment_target)" || return 1
    newest="$(xcrun --sdk iphonesimulator --show-sdk-version)" || return 1
    xcrun simctl list devices available --json |
        /usr/bin/python3 -I scripts/choose-simulator.py \
            --family "$family" --min "$oldest" --max "$newest"
}

# Prints the id of the simulator DESTINATION names, so the script can wait
# for the same device xcodebuild uses. Its iOS must lie in the same range
# as a simulator chosen by family; a name without OS= gets the newest
# runtime in that range, the one xcodebuild can run. Prints nothing when
# DESTINATION is not a single simulator (a real device, say): xcodebuild
# then chooses.
destination_simulator() {
    local listing oldest newest status=0
    oldest="$(deployment_target)" || return 1
    newest="$(xcrun --sdk iphonesimulator --show-sdk-version)" || return 1
    listing="$(xcrun simctl list devices available --json)" || return 1
    printf '%s' "$listing" |
        /usr/bin/python3 -I scripts/choose-simulator.py --destination "$DESTINATION" \
            --min "$oldest" --max "$newest" ||
        status=$?
    # 3: not a simulator this script can resolve; anything else is an error.
    [ "$status" -eq 0 ] || [ "$status" -eq 3 ] || return "$status"
}

# Only a successful boot gives this invocation ownership of a simulator.
# Never stop a device that was already running, or use `shutdown all`:
# another agent or the owner may be using it.
owned_simulator=""
simulator_cleanup_failed=0

simulator_state() {
    xcrun simctl list devices available --json | /usr/bin/python3 -I -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for family in devices.values():
    for device in family:
        if device["udid"] == sys.argv[1]:
            print(device["state"])
            sys.exit(0)
sys.exit("Could not read simulator state for " + sys.argv[1])
' "$1"
}

cleanup_simulator() {
    local udid="$owned_simulator" state
    [ -n "$udid" ] || return 0
    # A failed shutdown is reported once; don't retry it in the exit trap.
    owned_simulator=""
    echo "Shutting down simulator $udid (booted by this test run)"
    xcrun simctl shutdown "$udid" && return 0
    # simctl refuses to shut down a simulator that has already stopped
    # (CoreSimulator error 405, "Unable to shutdown device in current
    # state: Shutdown"). It is cleaned up, so a run whose tests all passed
    # is not failed for it; one still running is (docs/log/2026-11-16-ui-test-parts.md).
    if state="$(simulator_state "$udid")" && [ "$state" = Shutdown ]; then
        echo "Simulator $udid had already shut down."
        return 0
    fi
    simulator_cleanup_failed=1
    echo "Could not shut down simulator $udid; stopping before another family starts." >&2
    return 1
}

# Five or more minutes after a simulator starts, iOS prewarms its
# lock-screen wallpaper gallery, and the wallpaper extensions render its
# pictures for about three minutes. On GitHub's Mac machines that stalled
# the app under test until UI tests timed out on the iPad
# (docs/log/2026-11-03-ui-test-stall.md). No test shows the lock screen. scripts/simulator-load.py watches the simulator
# while it is tested, pauses those extensions on a simulator this run
# started (never on one someone else is using), and writes which processes
# used the processors to $results_dir/simulator-load-<family>.txt.
#
# GitHub cancelled Mac test jobs by itself 8.5 to 13 minutes after their
# simulator began to start: its agent on the machine, starved by the
# simulator's own start-up work, lost its session with GitHub and cancelled
# the job as it shut down. In every such job whose timeline could be read,
# our build had run for under 20 seconds
# (docs/log/2026-11-22-simulator-start-in-the-background.md). So on a
# simulator this run started, the watcher also puts the simulator's
# processes in macOS's background band from the moment the simulator has
# finished starting (or a minute after its boot, whichever comes first)
# until the build is done, so GitHub's agent, the build and the watcher
# come first; restore_priority then returns every one of them to normal
# priority, and checks it, before the wait to settle, since the Mac's load
# leaves out work in the background band. The watcher is started
# before the simulator, so its record covers the first minutes, and does
# nothing to it until claim_simulator says this run started it. The claim
# and the word that the simulator has started are files this script
# creates with the shell alone: on GitHub's busy machines a program
# started in those minutes took up to eleven minutes to begin, while the
# watcher, already running, was never late.
watcher_pid=""
watcher_record=""

# A watcher for the simulator; with "owned", one that will pause and lower
# once claimed.
start_watcher() {
    local udid="$1" plans=()
    [ "${2:-}" != owned ] || plans=(--pause-posters --background
        --claim-file "$watcher_record.claimed" --started-file "$watcher_record.started")
    if watcher_pid="$(/usr/bin/python3 -I scripts/simulator-load.py start --udid "$udid" \
        --out "$watcher_record" --parent "$$" "${plans[@]+"${plans[@]}"}")"; then
        if [ "${#plans[@]}" -gt 0 ]; then
            echo "Watching the simulator's processes from before it starts: $watcher_record"
        else
            echo "Watching the simulator's processes (nothing paused or lowered: this run did not start it): $watcher_record"
        fi
    else
        watcher_pid=""
        echo "warning: the simulator watcher did not start, so nothing is paused or lowered; the tests run anyway." >&2
    fi
}

# Tells the watcher this run started the simulator: from then on it pauses
# the wallpaper extensions, and holds the simulator's processes in the
# background once simulator_started says so, or a minute from now. Both
# only create a file, with the shell's own redirection: no program starts.
claim_simulator() {
    [ -n "$watcher_pid" ] || return 0
    if : > "$watcher_record.claimed"; then
        echo "This run started the simulator: its watcher pauses the lock-screen wallpaper extensions, and runs the simulator's processes in the background once it has started, until the tests."
    else
        echo "warning: the simulator watcher was not told this run started the simulator; nothing is paused or lowered, and the tests run anyway." >&2
    fi
}

simulator_started() {
    [ -n "$watcher_pid" ] || return 0
    : > "$watcher_record.started" ||
        echo "warning: the simulator watcher was not told the simulator has started; it lowers its processes a minute after the start instead." >&2
}

# Returns the simulator's processes to normal priority and checks that
# they are there, including any started after the first were lowered. If
# that cannot be confirmed the run stops here, before any test: on a
# simulator held in the background the tests would run throttled, and a
# strict limit that ran out would read as the app's fault
# (docs/DECISIONS.md, "Tests", 2026-11-22).
restore_priority() {
    local udid="$1" watcher=()
    [ -z "$watcher_pid" ] || watcher=(--pid "$watcher_pid")
    if ! /usr/bin/python3 -I scripts/simulator-load.py restore --udid "$udid" \
        --out "$watcher_record" "${watcher[@]+"${watcher[@]}"}"; then
        echo "error: the simulator's processes could not be confirmed back at normal priority, so no test runs on it (see above and $watcher_record)." >&2
        return 1
    fi
}

stop_watcher() {
    local pid="$watcher_pid"
    [ -n "$pid" ] || return 0
    watcher_pid=""
    /usr/bin/python3 -I scripts/simulator-load.py stop --pid "$pid" --out "$watcher_record" ||
        echo "warning: the simulator watcher did not stop cleanly." >&2
    command rm -f "$watcher_record.claimed" "$watcher_record.started"
}

finish() {
    local status=$?
    trap - EXIT
    stop_watcher
    cleanup_simulator || { [ "$status" -ne 0 ] || status=1; }
    exit "$status"
}

trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# Simulators minimize the software keyboard to a bar, as if a hardware
# keyboard were attached. The people using Brickson type on the full
# software keyboard, which covers far more of the screen, so UI tests must
# meet that one (docs/LESSONS.md, "Test with the real software keyboard").
# Typing tests still check the keyboard's height, so a setting that did not
# take effect fails them rather than passing with the bar.
# The first keyboard on a fresh iPhone simulator also shows a sheet about
# sliding to type over its keys, which hides every key from the tests
# (docs/log/2026-10-23-keyboard-allowance.md); the second setting marks
# it as already shown. Apple does not document it; Chromium's iOS test
# bots, Appium and EarlGrey set the same preference for the same sheet.
show_full_keyboard() {
    xcrun simctl spawn "$1" defaults write com.apple.keyboard.preferences \
        AutomaticMinimizationEnabled -bool false || return 1
    xcrun simctl spawn "$1" defaults write com.apple.keyboard.preferences \
        DidShowContinuousPathIntroduction -bool true || return 1
    echo "Software keyboard: full size (minimized bar turned off, slide-to-type introduction marked as shown)"
}

# The first launch of the app on a simulator that has just started can be
# very slow. On CI the first UI test has failed that way while every later
# one passed (docs/HANDOFF.md; AGENTS.md, Gotchas), so the app is installed
# and launched once, on test-only storage, before the tests start. The
# failure's cause was the app waiting for the system's voice service before
# its first frame, fixed in the app on 2026-11-01; the warm-up stays, as it
# also wakes that service (docs/log/2026-11-01-voice-list-off-launch.md). This
# only prepares the simulator: no test is retried or skipped, and if the
# warm-up itself fails, the script says so and the tests run anyway, so
# their results show what is wrong.
warm_up() {
    local udid="$1" app bundle_id start
    app="$derived_data/Build/Products/Debug-iphonesimulator/Brickson.app"
    if [ ! -d "$app" ]; then
        echo "warning: no app at $app, so the simulator was not warmed up." >&2
        return 0
    fi
    if ! bundle_id="$(/usr/bin/python3 -I -c '
import plistlib, sys
with open(sys.argv[1], "rb") as file:
    print(plistlib.load(file)["CFBundleIdentifier"])
' "$app/Info.plist")"; then
        echo "warning: could not read the app's bundle identifier, so the simulator was not warmed up." >&2
        return 0
    fi
    start=$SECONDS
    if xcrun simctl install "$udid" "$app" &&
        xcrun simctl launch "$udid" "$bundle_id" --fresh-test-storage >/dev/null; then
        # Long enough to draw its first screen; the first UI test then
        # launches it afresh.
        sleep 15
        xcrun simctl terminate "$udid" "$bundle_id" >/dev/null 2>&1 || true
        echo "Warm-up: launched Brickson once before the tests ($((SECONDS - start)) s, test-only storage)."
    else
        echo "warning: the warm-up launch failed; the UI tests run anyway." >&2
    fi
}

# A simulator that starts for the first time, as every simulator on GitHub's
# machines does, starts hundreds of background tasks, and on GitHub's
# three-processor Mac they keep every processor busy for a quarter of an
# hour and more. UI tests that started inside that time are the ones whose
# waits ran out: in a week of CI no test step stalled once the Mac had
# settled (docs/log/2026-11-19-ui-tests-wait-for-a-settled-mac.md). So the
# UI tests start only once the Mac's load has stayed under 50 for each of
# its processors, or after twenty minutes, whichever comes first
# (scripts/simulator-load.py says how it is measured). On a Mac with more
# processors the wait is a few seconds. This only waits: no test is
# retried, skipped or given more time, a Mac that does not settle is tested
# anyway, and so is one whose wait could not run, with a warning. The unit
# tests wait too since 2026-11-22: the simulator's start-up work is held in
# the background until the build is done, and once returned to normal
# priority the rest of it would meet the unit tests (docs/DECISIONS.md,
# "Tests", 2026-11-22).
settle() {
    /usr/bin/python3 -I scripts/simulator-load.py settle --out "$watcher_record" ||
        echo "warning: could not wait for the Mac to settle; the tests run anyway." >&2
}

# Prints how many tests ran, and fails when none did: a filter that matches
# no test (a Swift Testing name without its parentheses, say) otherwise
# reports success. A summary that cannot be read fails the run too, since
# then nothing shows that any test ran.
report_test_count() {
    local summary
    if ! summary="$(xcrun xcresulttool get test-results summary --path "$1" 2>/dev/null)"; then
        echo "error: could not read the test summary in $1, so nothing shows that any test ran." >&2
        return 1
    fi
    printf '%s' "$summary" | /usr/bin/python3 -I -c '
import json, sys
summary = json.load(sys.stdin)
total = summary.get("totalTestCount")
if total is None:
    print("error: the test summary has no test count, so nothing shows that any test ran.", file=sys.stderr)
    sys.exit(1)
counts = ", ".join(f"{summary.get(key, 0)} {label}" for key, label in [
    ("passedTests", "passed"), ("failedTests", "failed"),
    ("skippedTests", "skipped"), ("expectedFailures", "expected failures")])
devices = "; ".join(
    "{} ({} {})".format(entry.get("device", {}).get("deviceName", "?"),
                        entry.get("device", {}).get("platform", ""),
                        entry.get("device", {}).get("osVersion", "?"))
    for entry in summary.get("devicesAndConfigurations", []))
print(f"{total} tests ran" + (f" on {devices}" if devices else "") + f": {counts}.")
if total == 0:
    sys.exit("No tests ran. A filter that matches nothing reports success; a Swift Testing "
             "name needs its parentheses (AGENTS.md, Gotchas).")
'
}

# Prints how much of the app's code the unit tests ran (project.yml turns
# coverage on for the Brickson scheme). Coverage is a guide to what is not
# tested at all, not a target; a run without it only warns.
report_coverage() {
    local report
    if ! report="$(xcrun xccov view --report --only-targets --json "$1" 2>/dev/null)"; then
        echo "warning: could not read code coverage from $1." >&2
        return 0
    fi
    printf '%s' "$report" | /usr/bin/python3 -I -c '
import json, sys
report = json.load(sys.stdin)
targets = report if isinstance(report, list) else report.get("targets", [])
for target in targets:
    if target.get("name", "").split(".")[0] == "Brickson":
        print("Code coverage: the unit tests ran {:.1%} of the app'"'"'s lines ({} of {}).".format(
            target.get("lineCoverage", 0), target.get("coveredLines", "?"),
            target.get("executableLines", "?")))
        break
else:
    print("warning: the coverage report names no Brickson target.", file=sys.stderr)
' || echo "warning: could not read code coverage from $1." >&2
}

# The String Catalog holds every string people see, ready for translation.
# Xcode's editor fills it in as it builds; xcodebuild does not. So after a
# unit-test build the script brings a copy up to date from the strings the
# compiler found (SWIFT_EMIT_LOC_STRINGS in project.yml). On a Mac it
# writes the result into the catalog, to commit with the change. On CI
# (CI=true) a catalog that does not match the code fails the run, with the
# difference printed so it can be applied without a Mac.
check_string_catalog() {
    local strings_data folder synced
    strings_data=("$derived_data"/Build/Intermediates.noindex/Brickson.build/*-iphonesimulator/Brickson.build/Objects-normal/*/*.stringsdata)
    if [ ! -e "${strings_data[0]}" ]; then
        echo "The build left no strings for the String Catalog (.stringsdata files), so it could not be checked." >&2
        return 1
    fi
    folder="$(mktemp -d "${TMPDIR:-/tmp}/brickson-strings.XXXXXX")" || return 1
    synced="$folder/Localizable.xcstrings"
    command cp "$catalog" "$synced" || return 1
    if ! xcrun xcstringstool sync "$synced" --stringsdata "${strings_data[@]}"; then
        echo "xcstringstool could not bring the String Catalog up to date." >&2
        return 1
    fi
    if cmp -s "$catalog" "$synced"; then
        echo "String Catalog: up to date with the code."
    elif [ "${CI:-}" = true ]; then
        echo "The String Catalog ($catalog) does not match the code. The up-to-date catalog differs like this:" >&2
        diff -u "$catalog" "$synced" >&2 || true
        echo "Run scripts/test.sh on a Mac and commit $catalog, or apply the difference above." >&2
        command rm -rf "$folder"
        return 1
    else
        command cp "$synced" "$catalog" || return 1
        echo "String Catalog: updated $catalog from the code. Commit it with your change."
    fi
    command rm -rf "$folder"
}

# xcbeautify shortens xcodebuild's very long output when it is installed
# (brew install xcbeautify). Without it the output is complete but long.
run_xcodebuild() {
    if command -v xcbeautify >/dev/null 2>&1; then
        local raw_log status
        raw_log="$(mktemp "${TMPDIR:-/tmp}/brickson-xcodebuild.XXXXXX")"
        if xcodebuild "$@" 2>&1 | tee "$raw_log" | xcbeautify; then
            command rm -f "$raw_log"
        else
            status=$?
            # The formatter omits Xcode's destination details. Preserve them
            # on failure, along with the original nonzero pipeline status.
            echo "xcodebuild failed; complete output follows:" >&2
            cat "$raw_log" >&2
            command rm -f "$raw_log"
            return "$status"
        fi
    else
        xcodebuild "$@"
    fi
}

# Runs the tests of $scheme on one simulator: the newest of a family
# ("ipad" or "iphone"), or the one DESTINATION names ("destination").
# Called after || below, where set -e no longer stops a failing step, so
# every step returns its own failure.
run_tests_on_simulator() {
    local family="$1" udid destination state status=0 catalog_status=0
    local results="$results_dir/$mode-$family$part_suffix.xcresult"
    watcher_record="$results_dir/simulator-load-$family$part_suffix.txt"
    # Remove the last run's bundle and record first, so a run that stops
    # before testing never leaves old ones that look like its own.
    # (xcodebuild also will not write over a bundle.)
    command rm -rf "$results" "$watcher_record" "$watcher_record.claimed" \
        "$watcher_record.started" || return 1
    if [ "$family" = destination ]; then
        udid="$(destination_simulator)" || return 1
        # The same simulator, by id, for the wait and the build.
        if [ -n "$udid" ]; then
            destination="id=$udid"
        else
            destination="$DESTINATION"
        fi
    else
        udid="$(newest_simulator "$family")" || return 1
        destination="id=$udid"
    fi
    if [ -n "$udid" ]; then
        state="$(simulator_state "$udid")" || return 1
        mkdir -p "$results_dir" || return 1
        case "$state" in
            Shutdown)
                # Watched from before it starts. The watcher pauses and
                # lowers nothing until claimed, below, so a boot that
                # fails leaves a simulator someone else started alone.
                start_watcher "$udid" owned
                xcrun simctl boot "$udid" || return 1
                owned_simulator="$udid"
                claim_simulator
                ;;
            Booted | Booting) start_watcher "$udid" ;;
            *)
                echo "Simulator $udid is $state; wait for it to finish before testing." >&2
                return 1
                ;;
        esac
        # Start the simulator and wait until it has finished starting.
        # Left to xcodebuild, the first app launch can come while the
        # simulator is still settling; on GitHub's busy machines it once
        # timed out ("Timed out while launching application via Xcode").
        echo "Starting the simulator $udid and waiting for it"
        xcrun simctl bootstatus "$udid" -b || return 1
        # Its start-up work is held in the background only once it has
        # started, or a minute after the boot: held from the boot, a first
        # start on the owner's Mac had not finished after almost seven
        # minutes, where it takes 19 seconds at normal priority (on Apple
        # silicon the system runs background work on the efficiency cores
        # when it can).
        if [ "$udid" = "$owned_simulator" ]; then
            simulator_started
        fi
        if [ "$mode" = ui ]; then
            show_full_keyboard "$udid" || return 1
        fi
    fi
    # Build first and test after, so the log shows which of the two failed,
    # and UI tests can warm the simulator up in between.
    echo "Building $scheme for testing on: $destination"
    run_xcodebuild "${project[@]}" -scheme "$scheme" \
        -destination "$destination" \
        -derivedDataPath "$derived_data" \
        "${extra_arguments[@]+"${extra_arguments[@]}"}" \
        build-for-testing || return $?
    if [ -n "$udid" ]; then
        if [ "$mode" = ui ]; then
            warm_up "$udid"
        fi
        # The return first: the Mac's load leaves out work in the
        # background band, so a wait with the simulator still lowered ended
        # at once on CI, and the start-up work then met the tests.
        if [ "$udid" = "$owned_simulator" ]; then
            restore_priority "$udid" || return 1
        fi
        # Last before the tests, so what the warm-up started has settled too.
        settle
    fi
    # The tests run even when the catalog is out of date, so one run shows
    # both.
    if [ "$mode" = unit ] && [ -n "$udid" ]; then
        check_string_catalog || catalog_status=$?
    fi
    echo "Testing $scheme on: $destination"
    mkdir -p "$results_dir" || return 1
    run_xcodebuild "${project[@]}" -scheme "$scheme" \
        -destination "$destination" \
        -derivedDataPath "$derived_data" \
        -resultBundlePath "$results" \
        -collect-test-diagnostics never \
        "${part_arguments[@]+"${part_arguments[@]}"}" \
        "${extra_arguments[@]+"${extra_arguments[@]}"}" \
        test-without-building || status=$?
    echo "Test results, with screenshots of any UI test failure: $results"
    if [ "$status" -ne 0 ]; then
        # Still say how far the run got; the test failure decides the result.
        report_test_count "$results" || true
        return "$status"
    fi
    report_test_count "$results" || return 1
    if [ "$mode" = unit ]; then
        report_coverage "$results"
    fi
    return "$catalog_status"
}

# All early returns after boot go through cleanup, including failed
# preparation, builds, tests and result summaries. Keep the original test
# failure when cleanup also fails. The exit trap covers interrupted runs.
run_tests() {
    local status=0
    run_tests_on_simulator "$1" || status=$?
    stop_watcher
    cleanup_simulator || { [ "$status" -ne 0 ] || status=1; }
    return "$status"
}

case "$mode" in
    unit | ui)
        scheme=Brickson
        [ "$mode" = ui ] && scheme=Brickson-UI
        extra_arguments=("$@")
        # One part of the UI tests: its classes, as -only-testing or
        # -skip-testing arguments for the test run (not the build, which
        # builds them all), and a result bundle and record of its own.
        part_arguments=()
        part_suffix=""
        if [ -n "${UI_TEST_PART:-}" ]; then
            if [ "$mode" != ui ]; then
                echo "UI_TEST_PART chooses a part of the UI tests; use it with scripts/test.sh ui." >&2
                exit 2
            fi
            part_listing="$(/usr/bin/python3 -I scripts/ui-test-parts.py arguments "$UI_TEST_PART")" ||
                exit 2
            while IFS= read -r argument; do
                part_arguments+=("$argument")
            done <<< "$part_listing"
            /usr/bin/python3 -I scripts/ui-test-parts.py describe "$UI_TEST_PART" || exit 2
            part_suffix="-part$UI_TEST_PART"
        fi
        if [ -n "${DESTINATION:-}" ]; then
            families=destination
        elif [ -n "${SIMULATOR_FAMILY:-}" ]; then
            case "$SIMULATOR_FAMILY" in
                ipad | iphone) families="$SIMULATOR_FAMILY" ;;
                *)
                    echo "SIMULATOR_FAMILY must be ipad or iphone, not \"$SIMULATOR_FAMILY\"." >&2
                    exit 2
                    ;;
            esac
        elif [ "$mode" = ui ]; then
            # The iPad and the iPhone are both first-class (AGENTS.md), and
            # layouts differ most between them, so UI tests run on both.
            families="ipad iphone"
        else
            families=ipad
        fi
        # Each family runs even when an earlier one failed, so one run shows
        # everything that is wrong. The script fails with the first failure.
        status=0
        for family in $families; do
            run_tests "$family" || {
                result=$?
                echo "The $mode run failed on the $family simulator (status $result)." >&2
                [ "$status" -ne 0 ] || status=$result
            }
            [ "$simulator_cleanup_failed" -eq 0 ] || break
        done
        [ "$status" -eq 0 ] || exit "$status"
        if [ -n "$part_suffix" ]; then
            echo "All UI tests in part $UI_TEST_PART passed."
        elif [ "$mode" = ui ]; then
            echo "All UI tests passed."
        else
            echo "All unit tests passed."
        fi
        ;;
    device)
        signing=""
        if [ -z "$(build_setting DEVELOPMENT_TEAM)" ]; then
            echo "No DEVELOPMENT_TEAM in project.yml: building without signing. This checks the code compiles for a device; nothing installable is made."
            signing="CODE_SIGNING_ALLOWED=NO"
        fi
        run_xcodebuild "${project[@]}" -scheme Brickson \
            -destination 'generic/platform=iOS' \
            -derivedDataPath "$derived_data" \
            ${signing:+"$signing"} \
            "$@" \
            build
        echo "The device build succeeded."
        ;;
    *)
        echo "Unknown mode \"$mode\". Use: scripts/test.sh [unit|ui|device] [xcodebuild arguments], or scripts/test.sh checks" >&2
        exit 2
        ;;
esac
