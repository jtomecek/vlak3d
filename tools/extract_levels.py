#!/usr/bin/env python3
"""Extract the original Vlak levels from VLAK.SCN into data/levels.json.

Usage: python3 tools/extract_levels.py tools/original/SOURCE/VLAK.SCN data/levels.json

The scene file holds 51 scenes labelled "; 0:" to "; 50:". Scene 0 is the demo
title screen, not a playable level, so only labels 1-50 are emitted.
"""
import json
import re
import sys

GRID_H = 12
TICK_SECONDS = 0.165
DIRS = {"U": (0, -1), "D": (0, 1), "L": (-1, 0), "R": (1, 0)}
GRID_RE = re.compile(r"^[.#$@A-S]{20}$")
PASSWORD_RE = re.compile(r"^[A-Z0-9]{5}$")
LABEL_RE = re.compile(r"^;\s*(\d+):")


def parse_solution(macro: str) -> str:
    """Keep only the U/D/L/R steps; drop spaces and the trailing S ('stop')."""
    return "".join(c for c in macro if c in DIRS)


def build_level(scene: dict) -> dict:
    walls, items = [], []
    starts, gates = [], []
    for y, row in enumerate(scene["rows"]):
        for x, ch in enumerate(row):
            if ch == "#":
                walls.append([x, y])
            elif ch == "$":
                starts.append([x, y])
            elif ch == "@":
                gates.append([x, y])
            elif "A" <= ch <= "S":
                items.append([x, y, ch])
    label = scene["label"]
    # The format guarantees exactly one train and one gate. Assert it rather
    # than taking the last one seen: a second '$' would otherwise silently
    # yield a valid-looking level with the wrong start position.
    if len(starts) != 1:
        raise SystemExit(f"scene {label}: expected exactly 1 train, found {len(starts)}")
    if len(gates) != 1:
        raise SystemExit(f"scene {label}: expected exactly 1 gate, found {len(gates)}")
    start, gate = starts[0], gates[0]
    if not items:
        raise SystemExit(f"scene {label}: no items")
    solution = parse_solution(scene["macro"])
    if not solution:
        raise SystemExit(f"scene {label}: no solution macro")
    return {
        "walls": walls,
        "items": items,
        "start": start,
        "heading": list(DIRS[solution[0]]),
        "gate": gate,
        "solution": solution,
        "password": scene["password"],
    }


def parse_scn(text: str) -> list:
    """Return every scene in file order, each with its '; N:' label."""
    scenes = []
    rows, password, macro, label = [], "", "", None
    for raw in text.splitlines():
        line = raw.rstrip()
        stripped = line.strip()
        if GRID_RE.match(line):
            rows.append(line)
            if len(rows) == GRID_H:
                if label is None:
                    raise SystemExit(f"scene ending with password {password!r} has no '; N:' label")
                if not password:
                    raise SystemExit(f"scene {label}: no password line")
                scenes.append(
                    {"rows": rows, "password": password, "macro": macro, "label": label}
                )
                rows, password, macro, label = [], "", "", None
        elif stripped.startswith("!"):
            macro += stripped[1:].strip()
        elif PASSWORD_RE.match(stripped):
            if password:
                raise SystemExit(
                    f"scene {label}: second password line {stripped!r} (already had {password!r})"
                )
            password = stripped
        else:
            m = LABEL_RE.match(stripped)
            if m:
                label = int(m.group(1))
    if rows:
        raise SystemExit(f"trailing partial scene: {len(rows)} rows")
    return scenes


def main() -> None:
    src, dst = sys.argv[1], sys.argv[2]
    with open(src, encoding="cp852") as f:
        scenes = parse_scn(f.read())
    labels = [s["label"] for s in scenes]
    if labels != list(range(51)):
        raise SystemExit(f"expected scene labels 0..50, got {labels}")
    levels = [build_level(s) for s in scenes if s["label"] >= 1]  # drop demo scene 0
    print(f"extracted {len(levels)} levels (skipped demo scene 0)")
    if len(levels) != 50:
        raise SystemExit(f"expected 50 levels, got {len(levels)}")
    with open(dst, "w") as f:
        json.dump({"tick_seconds": TICK_SECONDS, "levels": levels}, f)


if __name__ == "__main__":
    main()
