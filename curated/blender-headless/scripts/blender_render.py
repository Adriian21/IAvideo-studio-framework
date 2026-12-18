#!/usr/bin/env python3
"""Render a Blender scene script headlessly and encode it to MP4.

The scene script receives these arguments after `--`:
  --frames-dir DIR  --fps N  --width N  --height N  --duration SECONDS

It must build the scene, configure render settings and call
`bpy.ops.render.render(animation=True)` writing PNG frames named
`frame_0001.png`, `frame_0002.png`, ... into `--frames-dir`.

Usage:
  python blender_render.py scene.py --out out.mp4 --width 1280 --height 720
  python blender_render.py scene.py --out out.mp4 --duration 4 --fps 30
  python blender_render.py scene.py --out out.mp4 --blender /opt/blender/blender

Requires Blender 4.2+ (`blender` in PATH or --blender) and ffmpeg (or the
imageio-ffmpeg package).
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path


def find_ffmpeg(explicit: str | None) -> str:
    if explicit:
        if shutil.which(explicit) or Path(explicit).is_file():
            return explicit
        raise SystemExit(f"ERROR: ffmpeg no encontrado: {explicit}")
    system = shutil.which("ffmpeg")
    if system:
        return system
    try:
        import imageio_ffmpeg  # type: ignore

        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception as exc:  # pragma: no cover - environment dependent
        raise SystemExit(
            "ERROR: ffmpeg no encontrado. Instalá ffmpeg o ejecutá "
            "`pip install imageio-ffmpeg`."
        ) from exc


def find_blender(explicit: str | None) -> str:
    candidate = explicit or "blender"
    if shutil.which(candidate) or Path(candidate).is_file():
        return candidate
    raise SystemExit(
        f"ERROR: Blender no encontrado ({candidate}). Instalá Blender 4.2+ o "
        "pasá --blender /ruta/al/blender."
    )


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Render a headless Blender scene script to MP4."
    )
    parser.add_argument("scene", help="Python scene script (bpy)")
    parser.add_argument("--out", "-o", required=True, help="Output MP4 path")
    parser.add_argument("--blender", help="Path to the Blender binary")
    parser.add_argument("--ffmpeg", help="Path to the ffmpeg binary")
    parser.add_argument("--fps", type=int, default=30)
    parser.add_argument("--width", type=int, default=1280)
    parser.add_argument("--height", type=int, default=720)
    parser.add_argument("--duration", type=float, default=4.0)
    parser.add_argument("--crf", type=int, default=18)
    parser.add_argument("--preset", default="medium")
    parser.add_argument("--audio", help="Optional audio file to mux (AAC 192k)")
    parser.add_argument(
        "--frames-dir",
        help="Keep/reuse PNG frames in this directory (default: temporary)",
    )
    parser.add_argument(
        "--keep-frames",
        action="store_true",
        help="Do not delete the temporary frames directory",
    )
    return parser.parse_args(argv)


def run(cmd: list[str], label: str) -> None:
    try:
        subprocess.run(cmd, check=True)
    except FileNotFoundError as exc:
        raise SystemExit(f"ERROR: no se pudo ejecutar {label}: {exc}") from exc
    except subprocess.CalledProcessError as exc:
        raise SystemExit(f"ERROR: {label} falló (código {exc.returncode})") from exc


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv if argv is not None else sys.argv[1:])
    if args.fps <= 0 or args.width <= 0 or args.height <= 0 or args.duration <= 0:
        raise SystemExit("ERROR: fps, width, height y duration deben ser > 0")

    scene = Path(args.scene).expanduser().resolve()
    if not scene.is_file():
        raise SystemExit(f"ERROR: no existe el scene script: {scene}")

    blender = find_blender(args.blender)
    ffmpeg = find_ffmpeg(args.ffmpeg)

    if args.frames_dir:
        frames_dir = Path(args.frames_dir).expanduser().resolve()
        if frames_dir.exists():
            shutil.rmtree(frames_dir)
        frames_dir.mkdir(parents=True, exist_ok=True)
        cleanup = False
    else:
        frames_dir = Path(tempfile.mkdtemp(prefix="muse-blender-"))
        cleanup = not args.keep_frames

    total_frames = max(1, int(round(args.duration * args.fps)))
    print(
        f"blender: {scene.name} -> {total_frames} frames "
        f"({args.width}x{args.height} @ {args.fps} fps, {args.duration:g}s)",
        flush=True,
    )
    blender_cmd = [
        blender,
        "-b",
        "--factory-startup",
        "--python",
        str(scene),
        "--",
        "--frames-dir",
        str(frames_dir),
        "--fps",
        str(args.fps),
        "--width",
        str(args.width),
        "--height",
        str(args.height),
        "--duration",
        str(args.duration),
    ]
    try:
        run(blender_cmd, "Blender")
        frames = sorted(frames_dir.glob("frame_*.png"))
        if not frames:
            raise SystemExit(
                f"ERROR: Blender no generó frames PNG en {frames_dir}. "
                "Revisá el scene script y su llamada a render(animation=True)."
            )
        print(f"frames: {len(frames)} PNG en {frames_dir}", flush=True)

        out_path = Path(args.out).expanduser().resolve()
        out_path.parent.mkdir(parents=True, exist_ok=True)
        video_target = out_path
        temp_video: Path | None = None
        if args.audio:
            audio = Path(args.audio).expanduser().resolve()
            if not audio.is_file():
                raise SystemExit(f"ERROR: no existe el audio: {audio}")
            temp_video = out_path.with_name(out_path.stem + ".video-only.mp4")
            video_target = temp_video

        encode_cmd = [
            ffmpeg,
            "-hide_banner",
            "-loglevel",
            "error",
            "-y",
            "-framerate",
            str(args.fps),
            "-i",
            str(frames_dir / "frame_%04d.png"),
            "-vf",
            "scale=trunc(iw/2)*2:trunc(ih/2)*2",
            "-c:v",
            "libx264",
            "-crf",
            str(args.crf),
            "-preset",
            args.preset,
            "-pix_fmt",
            "yuv420p",
            "-movflags",
            "+faststart",
            str(video_target),
        ]
        run(encode_cmd, "ffmpeg")
        if args.audio:
            mux_cmd = [
                ffmpeg,
                "-hide_banner",
                "-loglevel",
                "error",
                "-y",
                "-i",
                str(video_target),
                "-i",
                str(Path(args.audio).expanduser().resolve()),
                "-c:v",
                "copy",
                "-c:a",
                "aac",
                "-b:a",
                "192k",
                "-shortest",
                "-movflags",
                "+faststart",
                str(out_path),
            ]
            run(mux_cmd, "ffmpeg (audio)")
            temp_video.unlink(missing_ok=True)  # type: ignore[union-attr]
        print(
            f"video -> {out_path} ({args.width}x{args.height}, "
            f"{args.fps} fps, {args.duration:g}s, {out_path.stat().st_size} bytes)",
            flush=True,
        )
        return 0
    finally:
        if cleanup:
            shutil.rmtree(frames_dir, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
