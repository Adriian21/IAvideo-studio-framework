# Ejemplo: primer video 3D con Blender headless

Escena determinista de 3 segundos: título **MUSE** extruido, anillo emisivo,
piso con reflejo, cámara en dolly y tres luces. Se renderiza sin GUI y se
encodea a MP4 con el wrapper de la skill `blender-headless`.

## Requisitos

- Blender 4.2+ (`blender --version`). En Ubuntu/Debian: `sudo apt-get install -y blender`.
- ffmpeg con libx264.

## Render

Desde la raíz del repo:

```bash
python curated/blender-headless/scripts/blender_render.py \
  examples/blender-first-video/scene.py \
  --out /tmp/blender-first.mp4 --width 640 --height 360 --duration 3 --fps 24
```

Resultado probado en esta máquina (2026-12-17, Blender 5.0.1): 72 frames,
MP4 H.264 640×360 @ 24 fps, 3.0 s, ~216 KB, en ~2 minutos de CPU.

Para un draft más rápido:

```bash
python curated/blender-headless/scripts/blender_render.py \
  examples/blender-first-video/scene.py \
  --out /tmp/blender-draft.mp4 --width 320 --height 180 --duration 1 --fps 12
```

Si EEVEE no arranca en tu entorno headless (sin GPU/OpenGL), probá Workbench:

```bash
MUSE_BLENDER_ENGINE=BLENDER_WORKBENCH \
python curated/blender-headless/scripts/blender_render.py \
  examples/blender-first-video/scene.py \
  --out /tmp/blender-workbench.mp4 --width 640 --height 360 --duration 3 --fps 24
```

## QA

```bash
ffprobe -v error -select_streams v:0 \
  -show_entries stream=codec_name,width,height,r_frame_rate,nb_frames,duration \
  -of default=nw=1 /tmp/blender-first.mp4
ffmpeg -hide_banner -loglevel error -y -ss 1.5 -i /tmp/blender-first.mp4 \
  -frames:v 1 /tmp/blender-frame.png
```

El `scene.py` acepta `MUSE_BLENDER_ENGINE` solo como atajo de este ejemplo;
en tus propias escenas elegí el motor explícitamente con fallback.
