#!/usr/bin/env python3
"""Slow a video down to a target duration using ffmpeg minterpolate.

Usage:
  python slowmo.py input.mp4 output.mp4 [--target 15] [--fps 30]
  python slowmo.py input.mp4 output.mp4 --width 1080 --height 1920
  python slowmo.py input.mp4 output.mp4 --no-scale
  python slowmo.py input.mp4 output.mp4 --crf 18 --preset medium

The slowdown factor is computed from the real input duration published by
ffprobe: factor = target_seconds / input_seconds. Requires ffmpeg and ffprobe
in PATH (or pass --ffmpeg / --ffprobe).

Technique from thenecohub/construcao-viral (MIT, (c) 2026 TheNecoHub).
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path


def find_tool(name: str, explicit: str | None) -> str:
    candidate = explicit or name
    if shutil.which(candidate):
        return candidate
    if explicit and Path(explicit).is_file():
        return explicit
    raise SystemExit(f"ERROR: '{candidate}' no está en PATH (o no existe)")


def probe_duration(ffprobe: str, path: Path) -> float:
    cmd = [
        ffprobe,
        "-v",
        "error",
        "-show_entries",
        "format=duration",
        "-of",
        "json",
        str(path),
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        raise SystemExit(
            f"ERROR: ffprobe no pudo leer {path}: {result.stderr.strip()}"
        )
    try:
        data = json.loads(result.stdout)
        duration = float(data["format"]["duration"])
    except (ValueError, KeyError, TypeError) as exc:
        raise SystemExit(f"ERROR: duración inválida en ffprobe: {exc}") from exc
    if duration <= 0:
        raise SystemExit(f"ERROR: duración inválida ({duration}) para {path}")
    return duration


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Slow a clip to a target duration with ffmpeg minterpolate."
    )
    parser.add_argument("input", help="Input video file")
    parser.add_argument("output", help="Output MP4 file")
    parser.add_argument(
        "--target",
        type=float,
        default=15.0,
        help="Target duration in seconds (default: 15)",
    )
    parser.add_argument("--fps", type=int, default=30, help="Output fps (default: 30)")
    parser.add_argument(
        "--width",
        type=int,
        default=1080,
        help="Output width when scaling (default: 1080)",
    )
    parser.add_argument(
        "--height",
        type=int,
        default=1920,
        help="Output height when scaling (default: 1920)",
    )
    parser.add_argument(
        "--no-scale",
        action="store_true",
        help="Do not rescale; keep the input resolution",
    )
    parser.add_argument("--crf", type=int, default=18)
    parser.add_argument("--preset", default="medium")
    parser.add_argument("--ffmpeg", help="Path to ffmpeg binary")
    parser.add_argument("--ffprobe", help="Path to ffprobe binary")
    parser.add_argument(
        "--allow-shorter",
        action="store_true",
        help="Allow target <= input duration (factor <= 1); disabled by default",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv if argv is not None else sys.argv[1:])
    if args.target <= 0:
        raise SystemExit("ERROR: --target debe ser > 0")
    if args.fps <= 0:
        raise SystemExit("ERROR: --fps debe ser > 0")
    if not args.no_scale and (args.width <= 0 or args.height <= 0):
        raise SystemExit("ERROR: --width y --height deben ser > 0")

    ffmpeg = find_tool("ffmpeg", args.ffmpeg)
    ffprobe = find_tool("ffprobe", args.ffprobe)

    input_path = Path(args.input).expanduser().resolve()
    if not input_path.is_file():
        raise SystemExit(f"ERROR: no existe el video de entrada: {input_path}")

    output_path = Path(args.output).expanduser().resolve()
    if output_path == input_path:
        raise SystemExit("ERROR: la salida no puede ser el mismo archivo que la entrada")

    input_duration = probe_duration(ffprobe, input_path)
    factor = args.target / input_duration
    if factor <= 1.0 and not args.allow_shorter:
        raise SystemExit(
            f"ERROR: la entrada ya dura {input_duration:.2f}s "
            f"(>= objetivo {args.target:.2f}s); no hay nada que desacelerar. "
            "Usá --allow-shorter si querés forzarlo."
        )

    vf = (
        f"setpts={factor:.6f}*PTS,"
        f"minterpolate=fps={args.fps}:mi_mode=mci:mc_mode=aobmc:"
        f"me_mode=bidir:vsbmc=1"
    )
    if not args.no_scale:
        vf += f",scale={args.width}:{args.height}:flags=lanczos"

    output_path.parent.mkdir(parents=True, exist_ok=True)
    partial = output_path.with_name(
        output_path.stem + ".partial" + (output_path.suffix or ".mp4")
    )
    cmd = [
        ffmpeg,
        "-hide_banner",
        "-loglevel",
        "error",
        "-y",
        "-i",
        str(input_path),
        "-vf",
        vf,
        "-c:v",
        "libx264",
        "-crf",
        str(args.crf),
        "-preset",
        args.preset,
        "-pix_fmt",
        "yuv420p",
        "-an",
        "-movflags",
        "+faststart",
        str(partial),
    ]
    print(
        f"slowmo: {input_duration:.2f}s -> {args.target:.2f}s "
        f"(factor {factor:.3f}x, {args.fps} fps"
        f"{', sin escala' if args.no_scale else f', {args.width}x{args.height}'})",
        flush=True,
    )
    try:
        subprocess.run(cmd, check=True)
        os.replace(partial, output_path)
    except subprocess.CalledProcessError as exc:
        partial.unlink(missing_ok=True)
        raise SystemExit(f"ERROR: ffmpeg falló (código {exc.returncode})") from exc
    except KeyboardInterrupt:
        partial.unlink(missing_ok=True)
        raise SystemExit(130) from None

    out_duration = probe_duration(ffprobe, output_path)
    size = output_path.stat().st_size
    print(
        f"listo -> {output_path} ({out_duration:.2f}s, {size} bytes)",
        flush=True,
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
