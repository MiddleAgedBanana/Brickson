"""Check repository tooling without installing linters or contacting reviewers."""

import json
import os
from pathlib import Path
import runpy
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
yaml_entries = runpy.run_path(str(ROOT / "scripts/forbidden-code.py"))["yaml_entries"]


def values(file, key):
    """Read the same block-style YAML subset as the workflow checks."""
    path = tuple(key.split("."))
    return [
        entry.value or entry.block for entry in yaml_entries((ROOT / file).read_text()) if entry.path == path
    ]


class ReviewerTests(unittest.TestCase):
    def test_reviewers_share_the_root_briefing(self):
        self.assertEqual((ROOT / "CLAUDE.md").read_text().strip(), "@AGENTS.md")
        files = json.loads((ROOT / ".greptile/files.json").read_text())["files"]
        paths = {item["path"] for item in files}
        self.assertTrue({"AGENTS.md", "docs/DECISIONS-INDEX.md"} <= paths)
        for path in paths:
            self.assertTrue((ROOT / path).is_file(), path)
        self.assertIn("AGENTS.md", (ROOT / ".github/copilot-instructions.md").read_text())
        self.assertIn("AGENTS.md", values("cubic.yaml", "reviews.custom_instructions")[0])

    def test_greptile_reviews_on_open_and_leaves_the_description_to_the_author(self):
        config = json.loads((ROOT / ".greptile/config.json").read_text())
        self.assertEqual(config["autoReview"], ["open"])
        self.assertIs(config["autoApprove"]["enabled"], False)
        self.assertIs(config["shouldUpdateDescription"], False)

    def test_coderabbit_reviews_on_request_and_never_writes_or_approves(self):
        self.assertEqual(values(".coderabbit.yaml", "reviews.high_level_summary_in_walkthrough"), ["true"])
        for key in (
            "auto_review.enabled",
            "auto_approvals.enabled",
            "auto_approvals.allow_author_approval",
            *(
                f"finishing_touches.{feature}.enabled"
                for feature in ("unit_tests", "simplify", "autofix", "fix_ci", "resolve_merge_conflict")
            ),
        ):
            with self.subTest(key=key):
                self.assertEqual(values(".coderabbit.yaml", f"reviews.{key}"), ["false"])

    def test_cubic_reviews_each_push_without_changing_the_pull_request(self):
        for key, expected in {
            "reviews.enabled": "true",
            "reviews.incremental_commits": "true",
            "reviews.resolve_threads_when_addressed": "false",
            "reviews.auto_approve_behavior": "disabled",
            "reviews.auto_approve": "disabled",
            "pr_descriptions.generate": "false",
            "pr_descriptions.cubic_review_link": "false",
            "issues.fix_with_cubic_buttons": "false",
            "issues.pr_comment_fixes": "false",
            "issues.auto_fix": "off",
        }.items():
            with self.subTest(key=key):
                self.assertEqual(values("cubic.yaml", key), [expected])

    def test_all_three_skip_only_frozen_records_and_keep_the_actions_lock(self):
        records = {"docs/archive/**", "docs/evidence/**/*.json", "docs/evidence/**/*.txt"}
        greptile = json.loads((ROOT / ".greptile/config.json").read_text())
        self.assertEqual(set(greptile["ignorePatterns"].splitlines()), records)
        self.assertEqual(set(values("cubic.yaml", "reviews.ignore.files.-")), records)
        self.assertEqual(
            set(values(".coderabbit.yaml", "reviews.path_filters.-")),
            {"**", "**/*.lock"} | {"!" + pattern for pattern in records},
        )


class LintTests(unittest.TestCase):
    def test_unit_job_runs_the_checks(self):
        runs = values(".github/workflows/tests.yml", "jobs.unit.steps.-.run")
        self.assertIn("scripts/lint.sh", runs)

    def test_swift_tools_cover_all_maintained_targets_and_scripts(self):
        self.assertEqual(
            set(values(".swiftlint.yml", "included.-")),
            {"Brickson", "BricksonProbe", "BricksonTests", "BricksonUITests", "scripts"},
        )
        config = json.loads((ROOT / ".swift-format").read_text())
        self.assertEqual(config["indentation"], {"spaces": 4})
        rules = set(values(".swiftlint.yml", "only_rules.-"))
        self.assertTrue({"force_cast", "force_try", "duplicate_conditions", "unused_setter_value"} <= rules)

    def test_missing_tools_say_what_to_install_before_checks_start(self):
        with tempfile.TemporaryDirectory() as folder:
            os.symlink("/usr/bin/dirname", Path(folder, "dirname"))
            result = subprocess.run(
                ["/bin/bash", str(ROOT / "scripts/lint.sh")],
                cwd=folder,
                env={"PATH": folder},
                capture_output=True,
                text=True,
            )
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("Missing swiftlint", result.stderr)
            self.assertIn("brew install swiftlint ruff shellcheck", result.stderr)

    def test_every_linter_runs_and_its_failure_reaches_the_caller(self):
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder, "calls")
            tools = ("xcrun", "swiftlint", "ruff", "shellcheck")
            for name in tools:
                stub = Path(folder, name)
                stub.write_text(
                    '#!/bin/sh\necho "${0##*/} $*" >> "$LOG"\nif [ "${0##*/}" = "$FAIL" ]; then exit 23; fi\n'
                )
                stub.chmod(0o755)
            for failure in ("", *tools):
                with self.subTest(failure=failure):
                    log.write_text("")
                    result = subprocess.run(
                        ["/bin/bash", str(ROOT / "scripts/lint.sh")],
                        cwd=folder,
                        env={"PATH": folder + os.pathsep + os.defpath, "LOG": str(log), "FAIL": failure},
                        capture_output=True,
                        text=True,
                    )
                    self.assertEqual(result.returncode, 23 if failure else 0, result.stderr)
                    calls = log.read_text().splitlines()
                    if not failure:
                        self.assertEqual({line.split()[0] for line in calls}, set(tools))
                        self.assertIn(
                            "xcrun swift-format dump-configuration --effective --configuration .swift-format",
                            calls,
                        )
                        self.assertIn(
                            "--strict", next(line for line in calls if line.startswith("swiftlint "))
                        )
                        ruff = next(line for line in calls if line.startswith("ruff ")).split()
                        self.assertTrue({"check", "scripts", ".claude/hooks", "ruff.toml"} <= set(ruff))
                        self.assertIn(
                            ".githooks/pre-push",
                            next(line for line in calls if line.startswith("shellcheck ")),
                        )


if __name__ == "__main__":
    unittest.main()
