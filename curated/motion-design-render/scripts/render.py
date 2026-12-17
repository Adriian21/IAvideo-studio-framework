#!/usr/bin/env python3
"""Deterministic HTML -> MP4 renderer (no timers, no wall-clock capture).

The page must implement this contract:
  window.DURATION = <seconds>      (optional if --duration is passed)
  window.ready === true            (set true after fonts/assets are loaded)
  window.seek(t)                   (renders the exact frame for time t in seconds)

Usage:
  python render.py film.html --out out.mp4
  python render.py film.html --out out.mp4 --duration 2 --fps 30 --width 1280 --height 720
  python render.py film.html --probe 0,0.5,1.0,1.9 --probe-out probe/
  python render.py film.html --out out.mp4 --audio soundtrack.mp3

Dependencies: playwright (Python), Chromium via `playwright install chromium`,
and ffmpeg (system binary or the imageio-ffmpeg package).
"""
from __future__ import annotations

import argparse
import asyncio
import functools
import http.server
import os
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import urllib.parse
from pathlib import Path


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, format, *args):  # noqa: A002 - stdlib signature
        pass


def serve_directory(directory: Path):
    """Serve `directory` on a random localhost port in a daemon thread."""
    handler = functools.partial(QuietHandler, directory=str(directory))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    port = server.server_address[1]
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    return server, port


def find_ffmpeg(explicit: str | None) -> str:
    if explicit:
        if not shutil.which(explicit) and not Path(explicit).is_file():
            raise SystemExit(f"ffmpeg not found: {explicit}")
        return explicit
    system = shutil.which("ffmpeg")
    if system:
        return system
    try:
        import imageio_ffmpeg  # type: ignore

        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception as exc:  # pragma: no cover - depends on environment
        raise SystemExit(
            "ffmpeg not found. Install ffmpeg (system package) or run: "
            "pip install imageio-ffmpeg"
        ) from exc


async def render_page(args: argparse.Namespace) -> int:
    try:
        from playwright.async_api import async_playwright
    except Exception as exc:  # pragma: no cover - depends on environment
        raise SystemExit(
            "playwright is not installed. Run: pip install playwright && "
            "playwright install chromium"
        ) from exc

    html = Path(args.html).expanduser().resolve()
    if not html.is_file():
        raise SystemExit(f"HTML file not found: {html}")

    server, port = serve_directory(html.parent)
    url = f"http://127.0.0.1:{port}/{urllib.parse.quote(html.name)}"
    frame_dir: Path | None = None
    page_errors: list[str] = []
    console_errors: list[str] = []

    try:
        async with async_playwright() as pw:
            browser = await pw.chromium.launch(
                headless=True,
                args=["--autoplay-policy=no-user-gesture-required"],
            )
            page = await browser.new_page(
                viewport={"width": args.width, "height": args.height},
                device_scale_factor=1,
            )
            page.on("pageerror", lambda err: page_errors.append(str(err)))
            page.on(
                "console",
                lambda msg: console_errors.append(msg.text)
                if msg.type == "error"
                else None,
            )

            await page.goto(url, wait_until="load", timeout=120_000)
            try:
                await page.wait_for_function(
                    "window.ready === true", timeout=args.ready_timeout * 1000
                )
            except Exception as exc:
                raise SystemExit(
                    f"page did not set window.ready = true within "
                    f"{args.ready_timeout}s: {exc}"
                ) from exc
            await page.evaluate("document.fonts ? document.fonts.ready : true")
            await page.add_style_tag(
                content=(
                    "*,*::before,*::after{transition:none!important;"
                    "animation:none!important;caret-color:transparent!important}"
                )
            )
            await page.evaluate(
                "document.getAnimations().forEach(a => a.pause())"
            )

            has_seek = await page.evaluate(
                "typeof window.seek === 'function'"
            )
            if not has_seek:
                raise SystemExit("page does not define window.seek(t)")

            async def capture(t: float, path: Path) -> None:
                await page.evaluate("t => window.seek(t)", t)
                await page.evaluate(
                    "new Promise(r => requestAnimationFrame(() => "
                    "requestAnimationFrame(r)))"
                )
                stage = await page.query_selector("#stage")
                target = stage if stage is not None else page
                if path.suffix.lower() in (".jpg", ".jpeg"):
                    await target.screenshot(
                        path=str(path), type="jpeg", quality=args.quality
                    )
                else:
                    await target.screenshot(path=str(path), type="png")

            async def probe(times: list[float]) -> None:
                out_dir = (
                    Path(args.probe_out).expanduser().resolve()
                    if args.probe_out
                    else html.parent / "probe"
                )
                if out_dir.exists():
                    shutil.rmtree(out_dir)
                out_dir.mkdir(parents=True, exist_ok=True)
                for index, t in enumerate(times):
                    await capture(t, out_dir / f"p_{index:02d}.png")
                print(
                    f"probe: {len(times)} frames -> {out_dir}", flush=True
                )
                ffmpeg = shutil.which(args.ffmpeg or "") or shutil.which("ffmpeg")
                if ffmpeg and len(times) > 1:
                    cols = min(4, len(times))
                    rows = -(-len(times) // cols)
                    sheet_cmd = [
                        ffmpeg,
                        "-hide_banner",
                        "-loglevel",
                        "error",
                        "-y",
                        "-framerate",
                        "1",
                        "-i",
                        str(out_dir / "p_%02d.png"),
                        "-vf",
                        f"scale=360:-2,tile={cols}x{rows}:padding=6:color=white",
                        "-frames:v",
                        "1",
                        str(out_dir / "sheet.png"),
                    ]
                    subprocess.run(sheet_cmd, check=True)
                    print(f"probe sheet -> {out_dir / 'sheet.png'}", flush=True)

            if args.probe:
                times = [float(x.strip()) for x in args.probe.split(",") if x.strip()]
                await probe(times)
                if not args.out:
                    await browser.close()
                    if page_errors:
                        print("PAGE ERRORS:", page_errors[:8])
                        return 1
                    return 0

            if not args.out:
                raise SystemExit("--out is required unless --probe is used without --out")

            duration = args.duration
            if duration is None:
                raw = await page.evaluate(
                    "typeof window.DURATION === 'number' ? window.DURATION : null"
                )
                if raw is None:
                    raise SystemExit(
                        "Define window.DURATION in the page or pass --duration"
                    )
                duration = float(raw)
            if duration <= 0:
                raise SystemExit("duration must be > 0")
            if args.fps <= 0:
                raise SystemExit("fps must be > 0")

            if args.keep_frames:
                frame_dir = Path(args.keep_frames).expanduser().resolve()
                if frame_dir.exists():
                    shutil.rmtree(frame_dir)
                frame_dir.mkdir(parents=True, exist_ok=True)
            else:
                frame_dir = Path(tempfile.mkdtemp(prefix="muse-render-"))

            total_frames = int(round(duration * args.fps))
            print(
                f"rendering {total_frames} frames "
                f"({args.width}x{args.height} @ {args.fps} fps, {duration:g}s)",
                flush=True,
            )
            for index in range(total_frames):
                t = min(duration - 1e-4, index / args.fps)
                await capture(t, frame_dir / f"f_{index:05d}.jpg")
            await browser.close()

            if page_errors:
                print("PAGE ERRORS:", page_errors[:8])
                return 1
            if console_errors:
                print("console errors:", console_errors[:8])

            ffmpeg = find_ffmpeg(args.ffmpeg)
            out_path = Path(args.out).expanduser().resolve()
            out_path.parent.mkdir(parents=True, exist_ok=True)
            video_target = out_path
            temp_video: Path | None = None
            if args.audio:
                audio_path = Path(args.audio).expanduser().resolve()
                if not audio_path.is_file():
                    raise SystemExit(f"audio file not found: {audio_path}")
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
                str(frame_dir / "f_%05d.jpg"),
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
            subprocess.run(encode_cmd, check=True)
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
                    str(audio_path),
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
                subprocess.run(mux_cmd, check=True)
                temp_video.unlink(missing_ok=True)  # type: ignore[union-attr]
            size = out_path.stat().st_size
            print(
                f"video -> {out_path} ({args.width}x{args.height}, "
                f"{args.fps} fps, {duration:g}s, {total_frames} frames, {size} bytes)",
                flush=True,
            )
            return 0
    finally:
        server.shutdown()
        if frame_dir is not None and not args.keep_frames:
            shutil.rmtree(frame_dir, ignore_errors=True)


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Render a deterministic seek(t) HTML page to MP4 with Playwright + ffmpeg."
    )
    parser.add_argument("html", help="HTML file implementing window.seek(t)")
    parser.add_argument("--out", "-o", help="Output MP4 path")
    parser.add_argument(
        "--duration", type=float, default=None, help="Seconds (default: window.DURATION)"
    )
    parser.add_argument("--fps", type=int, default=30)
    parser.add_argument("--width", type=int, default=1280)
    parser.add_argument("--height", type=int, default=720)
    parser.add_argument("--quality", type=int, default=92, help="JPEG frame quality")
    parser.add_argument("--crf", type=int, default=18)
    parser.add_argument("--preset", default="fast")
    parser.add_argument("--audio", help="Optional audio file to mux (AAC 192k)")
    parser.add_argument("--ffmpeg", help="Path to ffmpeg binary")
    parser.add_argument(
        "--probe", help="Comma-separated times (seconds) to capture stills"
    )
    parser.add_argument("--probe-out", help="Directory for probe frames (default: <html dir>/probe)")
    parser.add_argument(
        "--keep-frames", help="Keep JPEG frames in this directory instead of deleting them"
    )
    parser.add_argument(
        "--ready-timeout", type=int, default=120, help="Seconds to wait for window.ready"
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv if argv is not None else sys.argv[1:])
    if not args.out and not args.probe:
        raise SystemExit("Pass --out or --probe (see --help)")
    return asyncio.run(render_page(args))


if __name__ == "__main__":
    raise SystemExit(main())
