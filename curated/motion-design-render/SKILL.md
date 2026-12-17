---
name: motion-design-render
description: "Free, deterministic code-only motion design pipeline: build one HTML page driven by window.seek(t), capture frames with Playwright Chromium, encode MP4 with ffmpeg, and QA with probes. Use for launch films, product promos, explainers, social clips and animated titles that can be rendered locally at zero API cost."
---

# Motion Design Render (100% local, 0 USD)

A clean, portable rewrite of the code-only motion design workflow inspired by
`howseen-ai/claude-motion-design` (MIT). It replaces hosted AI animation tools
with a deterministic HTML engine rendered frame by frame.

## When to use it

Use this skill when the video can be built with HTML/CSS/Canvas/SVG/JS:
launch films, product promos, feature explainers, social clips, kinetic titles,
data animations, looping motion graphics. It does **not** generate photoreal
footage; pair it with the `video-prompt-craft` / `story-and-shots` skills when
you need AI footage, or use it as the graphics layer between those clips.

## Hard contract for the page

Create one self-contained `film.html` (plus optional local assets beside it):

1. `window.DURATION = <seconds>` — total duration. Or pass `--duration`.
2. `window.seek = (t) => { ... }` — renders the exact frame for time `t`
   in seconds. Everything visual must be computed from `t` only.
3. `window.ready = true` — set after fonts/images are loaded.

Rules:
- No CSS transitions, no CSS animations, no `setTimeout`/`setInterval` driving
  visuals, no `requestAnimationFrame` render loop. Freeze and compute from `t`.
- Keep all constants before `seek()`. Use closed-form springs and easings.
- Put the visible composition inside `#stage`; the renderer screenshots that
  element when present, otherwise the full page.
- Fictional screens or illustrative data must be labelled as such; never claim
  real product features or fake metrics on screen.
- Use only assets you have the right to use (your own SVGs/CSS/canvas, or
  clearly licensed stock). Do not scrape or reuse third-party video 1:1.

## Workflow

1. **Brief -> beat map**: define duration, aspect ratio (16:9, 9:16, 1:1),
   music/BPM if any, and a beat sheet with the key visual moment. Nothing should
   stay static for more than ~1 s except an intentional end hold.
2. **Build `film.html`**: write the deterministic engine and a few scenes.
   Prefer typography, shapes, gradients, SVG icons, CSS filters, canvas.
3. **Probe stills before rendering**: check composition and any broken state.
   ```bash
   python scripts/render.py film.html --probe 0,0.5,1.0,1.9 --probe-out probe/
   ```
   Look at `probe/sheet.png` (and individual PNGs) before the full render.
4. **Render a draft, then the final MP4**:
   ```bash
   python scripts/render.py film.html --out out/draft.mp4 \
     --width 960 --height 540 --fps 30 --crf 23 --preset veryfast
   python scripts/render.py film.html --out out/final.mp4 \
     --width 1920 --height 1080 --fps 30 --crf 18 --preset fast
   ```
   Optional audio mux:
   ```bash
   python scripts/render.py film.html --out out/final.mp4 --audio track.mp3
   ```
5. **QA the file**: verify duration, resolution, frame rate and frames with
   `ffprobe`; extract a contact sheet with the `video-qa` skill's
   `contact_sheet.py` (or `--probe`); check cuts, text overflow, color, loop
   seam, and that audio does not clip. Report what was verified and what was
   not.

## Dependencies (all free/open source)

- Python 3.9+ and `pip install playwright imageio-ffmpeg`
  (imageio-ffmpeg is optional if system `ffmpeg` is installed).
- Chromium for Playwright: `playwright install chromium`
  (on Linux CI, `playwright install --with-deps chromium`).
- System `ffmpeg` is recommended (libx264). The renderer falls back to the
  imageio-ffmpeg binary if present.

## Engine recipes

- **Spring step** (closed form, no simulation state):
  ```js
  function step(t, f, z) {
    if (t <= 0) return 0;
    const w = 2 * Math.PI * f, e = Math.exp(-z * w * t);
    if (z < 1) { const g = w * Math.sqrt(1 - z * z); return 1 - e * (Math.cos(g * t) + (z * w / g) * Math.sin(g * t)); }
    return 1 - e * (1 + w * t);
  }
  ```
- **Easings**: cubic out, cubic in-out, quint out; guard exact 0/1 at the ends.
- **Camera**: one transform on a container; interpolate zoom in log space.
- **Masked text rise**: translateY inside `overflow: hidden`, stagger words.
- **Preview controls** (optional): a play/pause loop in the browser may call
  the same `window.seek(t)`; the renderer never uses that clock.

## Limits

- Code-only: not photoreal generation. Rendering 1080p at 30 fps is roughly
  fast for simple scenes, but long films take minutes; render in chunks if
  needed.
- Audio is only muxed, not synthesized; bring your own track or generate one
  with free tools and verify levels yourself.
- Attribution: distilled from `claude-motion-design` (MIT, Copyright (c) 2026
  Howseen AI / Raphaël Aubry) and animation principles from LottieFiles'
  `motion-design-skill` (MIT). See `THIRD_PARTY_NOTICES.md` in the framework
  repo.
