# Pipeline 0 USD (probado)

Objetivo: producir un video real (H.264 MP4 con audio opcional) **sin gastar un centavo** y sin depender de APIs de pago ni de generación AI de video.

La receta combina:

1. **LLMs de chat gratuitos** (opcional) para idea, beats, guion y prompts.
2. **Skills de texto** del framework para estructurar el video.
3. **Render local determinista por código** (`motion-design-render`): una página HTML con `window.seek(t)` → captura frame a frame con Playwright/Chromium → encode con ffmpeg.
4. **QA local** con `ffprobe`, `--probe` y las scripts de `video-qa`.

## Requisitos

- `git`, `bash` (instalador)
- `python3` 3.9+
- `ffmpeg` y `ffprobe` (o `pip install imageio-ffmpeg` como fallback del renderer)
- Paquete Python `playwright` + Chromium de Playwright
- Opcional: `node` 18+

```bash
python3 -m venv .venv
. .venv/bin/activate
pip install playwright
playwright install chromium
```

En Linux sin escritorio, el Chromium headless que instala Playwright alcanza; si faltan libs del sistema: `playwright install --with-deps chromium` (requiere sudo).

Verificá el entorno:

```bash
bash scripts/doctor.sh
```

## Paso 1 — Instalar el grupo core

```bash
git clone https://github.com/Adriian21/muse-video-studio-framework.git
cd muse-video-studio-framework
bash scripts/install.sh --agent opencode     # o --agent claude / --agent none
```

El grupo `core` trae 12 skills, todas gratis: `motion-design-render`, `cinematic-video-master` y las 10 de `universal-video-skills`. No requiere API keys.

## Paso 2 — Idea, beats y storyboard (chat gratis)

Con OpenCode o Claude Code (suscripción) y las skills instaladas, pedí por ejemplo:

> “Usá `story-and-shots` y `video-prompt-craft` para armar un beat sheet de 15 s para un producto ficticio, con 5 planos y prompts en inglés para modelos texto→video. Después pasalo a `cinematic-video-master` para chequear consistencia y ritmo.”

Podés usar `opencode/deepseek-v4.1-flash-free#max` o `openrouter/z-ai/glm-5.3:free#max` (ver [models.md](models.md)). Si el video va a ser gráficos/títulos/motion design, pedile a `motion-design-render` un mapa de escenas y tiempos.

Reglas de honestidad: marcá pantallas/datos ficticios como ficticios y no prometas funciones que el producto no tiene.

## Paso 3 — Render local del ejemplo incluido

El repo trae un ejemplo reproducible: [examples/first-video/film.html](../examples/first-video/film.html) (2 s, 16:9, título animado con `seek(t)`).

```bash
# 1) Stills de control (contact sheet + frames PNG)
python curated/motion-design-render/scripts/render.py examples/first-video/film.html \
  --probe 0,0.5,1.0,1.9 --probe-out /tmp/probe

# 2) Draft rápido
python curated/motion-design-render/scripts/render.py examples/first-video/film.html \
  --out /tmp/first-video.mp4 --width 960 --height 540 --fps 30 --crf 23 --preset veryfast

# 3) Final 1080p (cuando el contenido te gusta)
python curated/motion-design-render/scripts/render.py examples/first-video/film.html \
  --out /tmp/first-video-1080.mp4 --width 1920 --height 1080 --fps 30 --crf 18
```

Resultado probado en esta máquina (2026-12-17): H.264, 960×540, 30 fps, 2.0 s, 60 frames, ~236 KB, más `probe/sheet.png` con 4 stills.

### Música/audio

El renderer no sintetiza audio; puede muxear un archivo tuyo:

```bash
python curated/motion-design-render/scripts/render.py film.html \
  --out out/final.mp4 --audio track.mp3
```

Usá música con licencia compatible (por ejemplo CC0) y revisá que el audio no sature.

### Reglas del contrato `seek(t)`

- `window.DURATION` (o `--duration`), `window.seek(t)` y `window.ready = true`.
- Todo lo visual se calcula desde `t`; sin animaciones CSS ni `setTimeout` que dependan del reloj real.
- Composición dentro de `#stage` (el renderer captura ese elemento si existe).
- Nada de assets de terceros sin licencia.

## Paso 3b — Video 3D local con Blender (opcional, 0 USD)

Si el video necesita profundidad real, instalá Blender 4.2+ y usá la skill
curada `blender-headless` (grupo `optional`). Blender es GPL y no se
distribuye en este repo; el wrapper lo invoca con `blender -b --factory-startup`.

```bash
# Ubuntu/Debian (paquete del sistema) o tarball de https://download.blender.org/release/
sudo apt-get install -y blender
bash scripts/install.sh --group optional

python curated/blender-headless/scripts/blender_render.py \
  examples/blender-first-video/scene.py \
  --out /tmp/blender-first.mp4 --width 640 --height 360 --duration 3 --fps 24
```

Probado el 2026-12-17 con Blender 5.0.1: 72 frames PNG → MP4 H.264 640×360
@ 24 fps, 3,0 s, ~216 KB en ~2 minutos de CPU (≈1,5 s/frame). Para draft:
`--width 320 --height 180 --duration 1 --fps 12`. Si EEVEE no arranca sin
GPU/OpenGL, el ejemplo acepta `MUSE_BLENDER_ENGINE=BLENDER_WORKBENCH`.

Reglas: resoluciones pares, `frame_end = round(duration * fps)`, PNG
`frame_####.png`, escena determinista y sin `bpy.ops` que dependan de la UI.
QA con `ffprobe` + contact sheet (`ffmpeg -vf fps=1,scale=320:-1,tile=4x2`).

Para video 2D sin navegador existe la alternativa Rust `vello_cpu` (ejemplo
probado en `examples/rust-vello-cpu/`, 1080p × 30 frames en 0,69 s en CPU);
requiere instalar el toolchain de Rust (~1 GB). Ver
[docs/blender-and-3d.md](blender-and-3d.md) y
[docs/rust-renderers.md](rust-renderers.md).

## Paso 4 — Si necesitás footage AI (opcional, no es $0)

El pipeline 0 USD no genera video fotorrealista. Si tenés acceso a un modelo de video (por ejemplo vía una app web con plan gratuito o créditos), usá `video-prompt-craft`, `model-adapters` y `story-and-shots` para escribir prompts y planos; luego ensamblá los clips con `assembly-and-delivery` (`scripts/concat.py`) y verificá con `video-qa`.

Verificá siempre que el modelo tenga cuota gratuita real antes de asumir costo $0. En esta máquina los modelos de media de OpenCode/OpenRouter fallan por saldo/límite.

## Paso 5 — QA y entrega

- `ffprobe` para duración, resolución, fps, códec y frames.
- `--probe` para stills en momentos clave (entradas, cortes, cierre).
- `video-qa/scripts/contact_sheet.py` para una hoja de contacto del MP4 final.
- `video-qa/scripts/identity_score.py` (opcional, requiere torch) para consistencia de personaje entre frames.
- `assembly-and-delivery/scripts/concat.py` para unir clips con el mismo códec/parámetros.
- Revisá audio, texto cortado, colores, loop y que no haya claims falsos.

## Costo real del pipeline

| Componente | Costo |
|------------|-------|
| Clonado de repos y skills | $0 |
| LLM de chat gratis (OpenCode/OpenRouter free) | $0 (con rate limits) |
| Playwright + Chromium + ffmpeg | $0 (open source) |
| Render local | $0 (solo CPU/tiempo) |
| Blender (video 3D local, opcional) | $0 (paquete del sistema o tarball; solo CPU/tiempo) |
| Rust + vello_cpu (2D opcional) | $0 (toolchain ~1 GB; solo CPU/tiempo) |
| Generación AI de video/imagen | puede requerir créditos; no incluido |
