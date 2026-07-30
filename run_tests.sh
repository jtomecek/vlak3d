#!/usr/bin/env bash
# Canonical test entry point.
#
# GDScript resolves bare global class names (TestCase, LevelData, TrainSim, ...)
# at parse time from .godot/global_script_class_cache.cfg, which only an editor
# project scan writes. .godot/ is gitignored, so a fresh checkout has no cache
# and every cross-script reference fails to parse. The scan below builds it
# first. It is fast (~1s) and tolerant of scripts that currently have parse
# errors, so TDD RED steps still report real test failures.
set -uo pipefail
cd "$(dirname "$0")"

godot --headless --editor --quit >/dev/null 2>&1

godot --headless -s tests/run_tests.gd
exit $?
