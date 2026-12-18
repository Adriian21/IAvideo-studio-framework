#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Bake a small concrete wall with Physika and export a USD stage.

Standalone mode: Blender is not required. Tested with physika 0.2.1,
Python 3.12 on Linux x64 (glibc 2.43), 48 frames in ~0.6 s.

Usage:
    python wall.py --out-dir /tmp/physika-wall
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path

import physika as pk


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--out-dir",
        default="physika-wall",
        help="Directory for wall.vsim/ and wall.usdc (default: physika-wall)",
    )
    parser.add_argument("--frames", type=int, default=48, help="Frames to bake (default: 48)")
    parser.add_argument("--count", type=int, default=24, help="Wall pieces (default: 24)")
    args = parser.parse_args()

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    scene = pk.Scene(fps=24)
    scene.box("Floor", (16, 16, 0.5), static=True, position=(0, 0, -0.25))
    scene.sphere("Weight", 0.625, mass=1200, position=(0.25, 0.125, 5))
    wall = scene.box("Wall", (4, 0.375, 2), position=(0, 0, 1), mass=3000)
    scene.fracture(wall, material="concrete", count=args.count, seed=7)
    scene.debris(wall, amount=0.3)

    take = scene.bake(str(out_dir / "wall.vsim"), frames=args.frames)
    report = take.inspect()["report"]
    usd_path = out_dir / "wall.usdc"
    take.export(str(usd_path))

    summary = {
        "frames": args.frames,
        "pieces_requested": args.count,
        "broken": report.get("broken"),
        "take": str(out_dir / "wall.vsim"),
        "usd": str(usd_path),
    }
    print(json.dumps(summary, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
