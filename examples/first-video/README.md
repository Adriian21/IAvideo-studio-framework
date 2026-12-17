# First video (0 USD)

Un video de 2 segundos, 16:9, animado por código con un contrato determinista
`window.seek(t)`.

## Requisitos

- Python 3.9+ con `playwright` y Chromium (`pip install playwright && playwright install chromium`)
- `ffmpeg` (o `imageio-ffmpeg`)

## Render

```bash
# Stills de control
python ../../curated/motion-design-render/scripts/render.py film.html \
  --probe 0,0.5,1.0,1.9 --probe-out /tmp/probe

# Draft
python ../../curated/motion-design-render/scripts/render.py film.html \
  --out out/first-video.mp4 --width 960 --height 540 --fps 30 --crf 23 --preset veryfast

# Final 1080p
python ../../curated/motion-design-render/scripts/render.py film.html \
  --out out/first-video-1080.mp4 --width 1920 --height 1080 --fps 30 --crf 18
```

`--probe` genera `p_00.png ...` y `sheet.png` con la hoja de contacto.

## Resultado esperado

- `codec_name=h264`, `pix_fmt=yuv420p`
- `960x540` (o `1920x1080`), `30 fps`
- `duration=2.000000`, `nb_frames=60`
- `moov` al inicio (`+faststart`)

No usa servicios externos, API keys ni assets de terceros.
