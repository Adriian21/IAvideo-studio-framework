---
name: blender-headless
description: "Free, deterministic 3D video pipeline: write a bpy scene.py, render it headless with Blender 4.2+ (EEVEE or Workbench, no GUI), and encode PNG frames to MP4 with ffmpeg through a thin wrapper. Use for 3D titles, product turntables, logo reveals, abstract loops and motion graphics with real depth, lights and cameras that render locally at zero API cost."
---

# Blender headless (100% local, 0 USD)

Pipeline código-primero para video 3D: un `scene.py` con `bpy` arma la escena,
Blender renderiza sin interfaz y ffmpeg encodea los frames a MP4. Sin APIs,
sin cuentas, sin créditos.

Probado en esta máquina (2026-12-17) con **Blender 5.0.1 en Linux**: 72 frames
640×360 @ 24 fps en ~2 minutos y un MP4 H.264 válido. La misma receta corre en
macOS/Windows cambiando solo la ruta del binario.

## Cuándo usarla

Usala cuando el video necesita **profundidad real**: títulos 3D extruidos,
logo reveals, turntables de producto, loops abstractos, fly-throughs de
escenas simples, gráficos con luces y cámara. **No** genera footage fotorreal
ni modelos a partir de texto/imagen (no es un generador AI). Si el diseño es
plano (UI, texto, datos), `motion-design-render` es más rápida y liviana; usá
esta skill como capa 3D entre clips o como pieza principal.

## Requisitos

- **Blender 4.2+** en el `PATH` (`blender --version`) o pasar `--blender /ruta/al/blender`.
  - Ubuntu/Debian: `sudo apt-get install -y blender` (paquete del sistema).
  - Otra plataforma: tarball oficial de https://download.blender.org/release/
    (Linux x64 ~374 MB); descomprimí y usá `--blender /ruta/blender`.
- **ffmpeg** con libx264 (o `pip install imageio-ffmpeg` como fallback).
- Python 3.9+ para el wrapper. El `bpy` del `scene.py` lo provee el Python
  embebido de Blender: **no** hace falta `pip install bpy`.

## Flujo

1. **Brief**: duración, fps (24/30), relación de aspecto, paleta y un momento
   clave. Nada estático más de ~1 s salvo un cierre intencional.
2. **Escribí `scene.py`** con `bpy` (contrato abajo). En el repo hay un ejemplo
   completo: `examples/blender-first-video/scene.py`.
3. **Borrador chico** para validar composición, luz y cámara:
   ```bash
   python scripts/blender_render.py scene.py \
     --out out/draft.mp4 --width 640 --height 360 --duration 4 --fps 30
   ```
4. **Revisá frames** (ver QA) y recién después el render final:
   ```bash
   python scripts/blender_render.py scene.py \
     --out out/final.mp4 --width 1920 --height 1080 --duration 8 --fps 30 \
     --crf 18 --preset medium --frames-dir out/frames
   ```
5. Opcional: `--audio track.mp3` (mux AAC 192k), `--blender /opt/blender/blender`,
   `--keep-frames` para conservar el directorio temporal.

Las rutas de arriba son relativas a la carpeta de la skill. Si corrés desde el
repo del framework, usá `curated/blender-headless/scripts/blender_render.py`.

El wrapper ejecuta `blender -b --factory-startup --python scene.py -- ...` y
le pasa **después de `--`**: `--frames-dir DIR --fps N --width N --height N --duration SEG`.

## Contrato del scene.py

- Parsear los argumentos desde `sys.argv[sys.argv.index("--") + 1:]`.
- Construir todo desde cero: `bpy.ops.wm.read_factory_settings(use_empty=True)`.
- Configurar `resolution_x/y`, `resolution_percentage = 100`, `fps`,
  `frame_start = 1`, `frame_end = round(duration * fps)`.
- PNG de salida: `scene.render.filepath = os.path.join(frames_dir, "frame_####")`
  (`frame_0001.png`, `frame_0002.png`, ...). El wrapper busca `frame_*.png` y
  falla si no hay ninguno.
- Terminar con `bpy.ops.render.render(animation=True)`.

## Reglas de escena

- **Determinismo**: nada de `random` sin semilla, ni tiempo del sistema, ni
  física/partículas con caché sin fijar. Todo animado con keyframes o
  funciones de `frame`. Mismo script + mismos args = mismos frames.
- **Resolución par**: ancho y alto pares (yuv420p lo exige; el wrapper
  igualmente hace `scale=trunc(iw/2)*2:trunc(ih/2)*2`, pero no confíes en el
  recorte).
- **Duración**: `frames = round(duration * fps)`; keyframes entre `1` y `frames`.
  Para loops, que el último frame **no** repita el primero.
- **Motor**: elegí con fallback (`BLENDER_EEVEE_NEXT` → `BLENDER_EEVEE` →
  `BLENDER_WORKBENCH`) y pocas muestras (`taa_render_samples` 16–32) para CPU.
  Evitá Cycles salvo que sepas que tenés tiempo/GPU.
- **Cámara y luces**: una cámara con `TRACK_TO` a un empty; key + rim; mundo
  oscuro con strength bajo. Nada de `bpy.ops` que dependan del contexto de UI.
- **Materiales por nodos** (`use_nodes = True`, Principled BSDF); chequeá que
  las claves existan (`Emission Color` vs `Emission` cambian entre versiones).
- **Assets**: solo geometría procedural o assets con licencia propia/libre.
  Fuentes: la default de Blender; si usás otra, verificá su licencia.

## QA (obligatorio antes de entregar)

```bash
ffprobe -v error -select_streams v:0 \
  -show_entries stream=width,height,r_frame_rate,nb_frames,duration \
  -of default=nw=1 out/final.mp4
ls out/frames | head -3 && ls out/frames | wc -l   # frame_0001.png ... = duration*fps
ffmpeg -hide_banner -loglevel error -y -i out/final.mp4 \
  -vf "fps=1,scale=320:-1,tile=4x2" -frames:v 1 out/contact.png
```

Verificá: cantidad de frames = `duration * fps`, resolución y fps pedidos,
duración correcta, primer y último frame (no negros, no cortados), texto sin
cortar por la cámara, sin flicker ni parpadeo de luces, sin artefactos de
bordes. Mirá `out/contact.png` o usá la skill `video-qa`. Reportá qué se
verificó y qué no.

## Troubleshooting

| Síntoma | Fix |
|---------|-----|
| EEVEE falla en headless/CI sin GPU | Usá Workbench o un display virtual (`xvfb-run`); EEVEE necesita contexto gráfico. En el ejemplo del repo: `MUSE_BLENDER_ENGINE=BLENDER_WORKBENCH`. |
| Render demasiado lento | Bajá resolución, fps, samples y duración; Workbench para previews; renderizá 1–2 frames y estimá `segundos_por_frame × frames`. |
| Frames negros o vacíos | Cámara sin apuntar a la escena, luces en 0 o mundo negro: revisá el frame 1 con `--duration` corto antes del render completo. |
| Texto cortado | Acortá el texto, bajá `size` o alejá la cámara; verificá con stills. |
| Audio desincronizado | La duración del MP4 la manda el video: recortá/ajustá el audio a `duration` o usá `--audio` con una pista ya medida. |
| `Blender no encontrado` | Instalá Blender o pasá `--blender /ruta/al/blender`. |

## Licencias y distribución

- Blender es software libre de Blender Foundation. Esta skill no descarga,
  incluye ni redistribuye Blender: requiere que instales Blender 4.2 o
  posterior por separado y lo indiques en `PATH` o con `--blender`. Blender
  Foundation publica el código fuente bajo GPL-2.0-or-later y los binarios
  oficiales bajo GPL-3.0-or-later por sus dependencias.
- `scripts/blender_render.py` ejecuta el binario como proceso externo con
  `subprocess`; no importa `bpy` ni incorpora código de Blender. Conserva la
  licencia general del repo.
- El `scene.py` que importa `bpy` (incluido
  `examples/blender-first-video/scene.py`) se distribuye bajo
  **GPL-3.0-or-later**; si lo redistribuís, conservá el aviso SPDX del archivo.
  Esa licencia aplica solo a ese archivo.
- Los videos renderizados son salida del usuario; su titularidad depende de
  los assets, fuentes y datos que use cada escena. Ver `THIRD_PARTY_NOTICES.md`.

## Límites honestos

- **GPU no garantizada**: el flujo está pensado para CPU. En headless/CI EEVEE
  puede fallar sin OpenGL/GPU; Workbench es el fallback barato. No prometas
  calidad EEVEE si no la pudiste renderizar.
- **Tiempos**: dependen de escena, resolución y muestras. 640×360 de 4 s es
  rápido; 1080p de 10+ s puede tardar minutos u horas. Renderizá borrador
  primero y estimá con 1–2 frames.
- **No genera modelos AI**: no hay text-to-3D ni fotorrealismo. Solo geometría
  y materiales que describas en código.
- **Audio**: solo se mezcla; no se sintetiza.
- **Versiones**: la API de `bpy` y los nombres de motor/inputs cambian entre
  releases; probá con la versión instalada y reportá cuál fue.
- **Blender 5.0 (breaking changes verificados)**: `BLENDER_EEVEE_NEXT` ya no
  existe (usá `BLENDER_EEVEE` o enum dinámico); `action.fcurves` desapareció
  (usá `bpy_extras.anim_utils.action_get_channelbag_for_slot`); bloom va por
  `CompositorNodeTree` en `scene.compositing_node_group`, no por
  `scene.eevee.use_bloom` ni `scene.node_tree`; en este build de Linux
  `scene.cycles.denoiser` viene vacío (no hardcodees OIDN).
- **Referencia**: [`references/scene-prompt-pack.md`](references/scene-prompt-pack.md)
  trae 10 patrones listos en inglés (product shot orbital, lower-third 3D,
  logo reveal con emisión, split screen, loop perfecto, tipografía cinética,
  fondo abstracto, dolly-zoom, luz de 3 puntos, escena con audio) con settings
  y pitfalls.

## Prompt pack (para pedirle escenas a un agente)

```text
Write a Blender 4.2+ bpy script scene.py for a headless render. Parse
`--frames-dir --fps --width --height --duration` from args after `--`. Start
from read_factory_settings(use_empty=True), pick EEVEE with fallback to
Workbench, set resolution/fps/frame range from args, render PNGs to
frames_dir/frame_#### with render(animation=True). Fully deterministic, no
random without a seed, no GUI context. Scene: [DESCRIBE SCENE].
```

```text
Scene: a 3D extruded title "[TEXT]" in brushed gold on a dark reflective floor,
slow camera dolly with TRACK_TO, one cool rim light and a warm key area light,
a thin emissive ring rotating behind. Duration [N]s at 30 fps, 16:9.
```

```text
Review this scene.py for determinism, even resolution, correct frame range
(frame_end = round(duration*fps)), frame_#### filenames, EEVEE/Workbench
fallback and render time on CPU. List problems; do not rewrite unless asked.
```

## Opcional: más skills de Blender

Si querés herramientas headless ya hechas (auditoría de escena, encuadre por
cámara, turntable, render batch, QA de mallas, VSE), instalá el upstream
`EL4CTEO/blender-skills` (MIT) con `--group optional` y mirá
`docs/blender-and-3d.md`. Para un puente MCP en Rust (headless, Apache-2.0)
está `EL4CTEO/rust-blender-mcp`, documentado como opción joven en el mismo doc.

Atribución: patrones de dirección de escena destilados de `EL4CTEO/blender-skills`
(MIT, © 2026 EL4CTEO), `arjun988/blender-skills` (MIT) y
`mromidev/claude-blender-skills` (MIT). El wrapper y el ejemplo de este repo son
originales. Ver `THIRD_PARTY_NOTICES.md`.
