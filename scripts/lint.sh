#!/bin/bash
# Read-only source checks. The app and the unit runner need no packages.
set -euo pipefail
cd "$(dirname "$0")/.."

for tool in swiftlint ruff shellcheck; do
    if ! command -v "$tool" >/dev/null; then
        echo "Missing $tool. Install the checks with: brew install swiftlint ruff shellcheck" >&2
        exit 1
    fi
done

# Ask the selected Xcode to read the formatter settings without reformatting.
xcrun swift-format dump-configuration --effective --configuration .swift-format >/dev/null
swiftlint lint --strict --quiet --no-cache --config .swiftlint.yml
ruff check --no-cache --config ruff.toml scripts .claude/hooks
shellcheck scripts/*.sh .githooks/pre-push
echo "All source checks passed."
