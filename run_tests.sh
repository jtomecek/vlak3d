#!/usr/bin/env bash
# Canonical test entry point.
#
# 1. GDScript resolves bare global class names (TestCase, LevelData, TrainSim,
#    ...) at parse time from .godot/global_script_class_cache.cfg, which only an
#    editor project scan writes. .godot/ is gitignored, so a fresh checkout has
#    no cache and every cross-script reference fails to parse. The scan below
#    builds it first. It is fast (~1s) and tolerant of scripts that currently
#    have parse errors, so TDD RED steps still report real test failures.
#
# 2. GDScript has no exception handling, so a runtime error inside a test body
#    aborts that statement and the runner would still print "ok". The engine
#    does print SCRIPT ERROR for it, so this wrapper treats any engine-reported
#    script error as a failed run regardless of the runner's exit code. Note
#    assertion failures use push_error and print "ERROR:", not "SCRIPT ERROR:",
#    so ordinary red tests are not caught by this net.
set -uo pipefail
cd "$(dirname "$0")"

scan_output=$(godot --headless --editor --quit 2>&1)
scan_status=$?
if [ $scan_status -ne 0 ]; then
	echo "run_tests.sh: class-cache scan failed (exit $scan_status):"
	printf '%s\n' "$scan_output"
	exit $scan_status
fi

output=$(godot --headless -s tests/run_tests.gd 2>&1)
status=$?
printf '%s\n' "$output"

if printf '%s' "$output" | grep -qE 'SCRIPT ERROR|Failed to load script'; then
	echo "run_tests.sh: engine reported a script error - failing the run"
	exit 1
fi

exit $status
