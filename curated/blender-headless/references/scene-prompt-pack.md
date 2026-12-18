# Prompt pack: dirección de escenas 3D para Blender headless

Guía de 10 patrones en inglés para pedirle a un agente que genere scripts
`scene.py` deterministas compatibles con `scripts/blender_render.py`. Los
nombres de API y enums se verificaron contra Blender 5.0.1 en esta máquina
(2026-12-17); el ejemplo base está en `examples/blender-first-video/scene.py`
del repo del framework.

---

## Contrato del wrapper y verificación en Blender 5.0.1

Todos los nombres de API y enums de este pack fueron validados en `/usr/bin/blender` (**Blender 5.0.1**) con `blender -b --factory-startup --python-expr "..."`.

### Contrato obligatorio de `scene.py`

El wrapper ejecuta:

```bash
blender -b --factory-startup --python scene.py -- \
  --frames-dir DIR --fps N --width N --height N --duration SECONDS
```

Por lo tanto, cada `scene.py` tiene que:
1. Parsear los argumentos después de `--` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration`).
2. Limpiar la escena con `bpy.ops.wm.read_factory_settings(use_empty=True)`.
3. Configurar `scene.render.image_settings.file_format = "PNG"` y `scene.render.filepath = os.path.join(args.frames_dir, "frame_####")`.
4. Setear `scene.frame_start = 1`, `scene.frame_end = max(1, int(round(args.duration * args.fps)))` y llamar a `bpy.ops.render.render(animation=True)`.

### Breaking changes de Blender 5.0 que rompen prompts viejos

- **Engines válidos (`scene.render.engine`)**: `'BLENDER_EEVEE'`, `'BLENDER_WORKBENCH'`, `'CYCLES'`. Ojo: `'BLENDER_EEVEE_NEXT'` **ya no existe** en Blender 5.0 y lanza `TypeError`. Si querés compatibilidad hacia atrás con 4.2, probá el enum dinámicamente (como hace `choose_engine` en `examples/blender-first-video/scene.py`), pero nunca hardcodees `'BLENDER_EEVEE_NEXT'`.
- **F-Curves / Slotted Actions**: `obj.animation_data.action.fcurves` **no existe** en Blender 5.0 (`hasattr(action, "fcurves") == False`). Para cambiar interpolación (ej. a `'LINEAR'` o `'BACK'`), hay que usar `from bpy_extras import anim_utils` y `anim_utils.action_get_channelbag_for_slot(action, obj.animation_data.action_slot).fcurves` (o `action.layers[0].strips[0].channelbag(slot).fcurves`).
- **Compositor y Bloom**: `scene.eevee.use_bloom`, `scene.node_tree` y `CompositorNodeComposite` **no existen** en Blender 5.0 (`scene.use_nodes` además tira `DeprecationWarning`). El glow/bloom en 5.0 se arma creando un `CompositorNodeTree`, asignándolo a `scene.compositing_node_group`, activando `scene.render.use_compositing = True`, agregando un socket de salida con `ng.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")` conectado a `NodeGroupOutput`, y usando `CompositorNodeGlare` con sus **inputs** (no propiedades): `glare.inputs["Type"].default_value = "Bloom"` o `"Fog Glow"` (en Title Case; `"BLOOM"` falla) y `glare.inputs["Quality"].default_value = "High"` / `"Medium"` / `"Low"`.
- **Cycles denoiser en builds headless de Linux**: en el binario `/usr/bin/blender` 5.0.1 de esta máquina, el enum `scene.cycles.denoiser` viene vacío `()` (sin OIDN/OptiX). Hardcodear `scene.cycles.denoiser = "OPENIMAGEDENOISE"` rompe el script; por defecto conviene usar `BLENDER_EEVEE` y, si se usa `CYCLES`, setear `scene.cycles.use_denoising = False` salvo que el enum tenga valores disponibles.
- **Límite honesto de tiempo en CPU**: en hardware local sin GPU dedicada, `BLENDER_EEVEE` a `640x360 @ 24 fps` por 3 s tarda ~2 minutos (referencia medida en `examples/blender-first-video/README.md`). Conviene iterar primero en draft (`--width 640 --height 360 --fps 24` o `--width 320 --height 180 --fps 12`) y recién subir a `1280x720` o `1920x1080` cuando la composición esté cerrada.

---

## 1. Product shot con cámara orbital

**Para qué sirve:** Plano limpio de producto (botella, gadget, caja o prototipo procedural) girando la cámara 180°–360° alrededor de un `Empty` central con piso tipo ciclorama y reflejos suaves. Ideal para demos de producto, intros o showcases sin grabar con cámara real.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (parse `--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####` via `bpy.ops.render.render(animation=True)`).
Build a clean studio product shot of a sleek cylindrical matte-black speaker with a brushed-brass top ring sitting at world origin on a dark seamless studio floor (`z = 0`).
Create an `Empty` named `Target` at the product center (`z = 0.9`) and a `Camera` with a `TRACK_TO` constraint (`track_axis="TRACK_NEGATIVE_Z"`, `up_axis="UP_Y"`).
Animate the camera orbiting 180 degrees smoothly around `Target` at radius `4.5`, height `1.8`, using `cam.data.lens = 65` and shallow depth of field (`cam.data.dof.use_dof = True`, `cam.data.dof.focus_object = target`, `cam.data.dof.aperture_fstop = 2.8`).
Use `BLENDER_EEVEE` with `scene.eevee.taa_render_samples = 32`, `scene.eevee.use_raytracing = True`, `scene.view_settings.view_transform = "AgX"`, and `scene.view_settings.look = "AgX - Punchy"`.
Light the product with a soft warm key `AREA` light, a cool rim `AREA` light, and a subtle overhead fill. Do not use deprecated Blender 4.x APIs (`BLENDER_EEVEE_NEXT`, `action.fcurves`, `scene.node_tree`).
```

**Settings técnicos clave:**
- Engine y samples: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 32` (subir a `64` solo en final), `scene.eevee.use_raytracing = True`.
- Tiempo y salida: `1280x720`, `30 fps`, `duration = 4.0` (120 frames; draft en `640x360 @ 24 fps`).
- Cámara y color: `cam.data.lens = 65`, `cam.data.dof.use_dof = True`, `cam.data.dof.aperture_fstop = 2.8`, `scene.view_settings.view_transform = "AgX"`.

**Pitfall típico:**
Keyframming de la posición de cámara en pocos puntos cardinales (ej. 4 puntos a 90°) en coordenadas XYZ hace que la curva Bézier "corte esquina" hacia adentro y la cámara se acerque/aleje del producto en vez de mantener radio constante. Solución: parentear la cámara a un `Empty` pivote en `(0, 0, 0)` y animar solo `pivot.rotation_euler[2]`, o muestrear la órbita trigonométricamente en cada frame / muchos keyframes.

---

## 2. Lower-third 3D

**Para qué sirve:** Zócalo animado (nombre + cargo + barra de acento) pensado para superponer sobre video real en edición (`ffmpeg` overlay o editor). Usa cámara casi ortográfica o focal larga para evitar deformación perspectiva agresiva y fondo transparente en PNG RGBA.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####`).
Create a broadcast-style 3D lower-third anchored in the bottom-left safe area of the frame (within the bottom 25% and left 55% of the viewport).
Components: a thin vertical accent bar (emissive cyan), a dark translucent/glossy backing plate (`Metallic = 0.2`, `Roughness = 0.25`), a bold 3D title (`bpy.data.curves.new(..., type="FONT")`, body `"LAURA MÉNDEZ"`, `extrude = 0.04`, `bevel_depth = 0.005`), and a smaller subtitle (`"LEAD AUDIO ENGINEER"`).
Use an orthographic camera (`cam.data.type = "ORTHO"`, `cam.data.ortho_scale = 10.0`) facing the lower-third slightly off-axis (8 degrees) to reveal subtle 3D depth.
Animation timing over `--duration`: 0.0–0.6s slide-in from left with subtle overshoot (`BACK` interpolation via `bpy_extras.anim_utils.action_get_channelbag_for_slot`), hold cleanly until `duration - 0.6s`, then slide-out left.
Configure transparent background: `scene.render.film_transparent = True`, `scene.render.image_settings.file_format = "PNG"`, `scene.render.image_settings.color_mode = "RGBA"`.
Use `BLENDER_EEVEE`, `scene.eevee.taa_render_samples = 16`, `scene.view_settings.view_transform = "Standard"` so brand/UI colors stay punchy and accurate.
```

**Settings técnicos clave:**
- Transparencia: `scene.render.film_transparent = True`, `scene.render.image_settings.file_format = "PNG"`, `scene.render.image_settings.color_mode = "RGBA"`.
- Engine y color: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 16`, `scene.view_settings.view_transform = "Standard"`.
- Resolución y duración: `1920x1080` (o `1280x720`), `30 fps`, `duration = 4.0`, ejecutando `blender_render.py` con `--keep-frames` o `--frames-dir /tmp/lower-third-frames`.

**Pitfall típico:**
`blender_render.py` encodea el MP4 final con `libx264` y `-pix_fmt yuv420p`, que **descarta el canal alfa** y aplana el fondo a negro. Si necesitás transparencia real para montar sobre otro video, pasá `--frames-dir` (o `--keep-frames`) para conservar los `frame_XXXX.png` en RGBA y compositealos con `ffmpeg -filter_complex overlay`, o encodealos aparte a WebM VP9 (`yuva420p`) / ProRes 4444. Además, la fuente default `Bfont` de Blender puede omitir tildes raras si no cargás una TTF del sistema vía `bpy.data.fonts.load(...)`.

---

## 3. Logo reveal con emisión

**Para qué sirve:** Aparición dramática de un logo o isotipo (texto + geometría simple) sobre fondo oscuro donde la luz nace de un borde o núcleo emisivo que crece con bloom en el Compositor de Blender 5.0.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####`).
Create a dramatic 3D logo reveal on a dark reflective floor (`Roughness = 0.22`) with a near-black world background (`Background` color `(0.006, 0.008, 0.015, 1.0)`, strength `0.2`).
Build a geometric emblem (a beveled hexagonal ring framing the 3D text `"MUSE"`) with a dark metallic body (`Metallic = 0.9`, `Roughness = 0.2`) and an inner emissive trim material using `Principled BSDF` (`Emission Color` electric cyan `(0.1, 0.75, 1.0, 1.0)`).
Animate `Emission Strength` on the trim material from `0.0` at frame 1 to `14.0` at 60% of the duration, then settle at `6.0` until the end, while a subtle sweeping `AREA` rim light glides across the metallic bevels and the camera performs a slow push-in (`cam.data.lens = 50`).
Add Blender 5.0 compositor bloom: create a `CompositorNodeTree` assigned to `scene.compositing_node_group`, set `scene.render.use_compositing = True`, add an output color socket via `ng.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")`, and connect `CompositorNodeRLayers` -> `CompositorNodeGlare` (`inputs["Type"].default_value = "Bloom"`, `inputs["Quality"].default_value = "High"`, `inputs["Threshold"].default_value = 1.2`, `inputs["Strength"].default_value = 0.65`, `inputs["Size"].default_value = 0.7`) -> `NodeGroupOutput`.
Use `BLENDER_EEVEE`, `scene.eevee.taa_render_samples = 24`, `scene.view_settings.view_transform = "AgX"`, `scene.view_settings.look = "AgX - High Contrast"`.
```

**Settings técnicos clave:**
- Engine y compositor: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 24`, `scene.render.use_compositing = True`, `scene.compositing_node_group` con `CompositorNodeGlare` (`Type = "Bloom"`).
- Color: `scene.view_settings.view_transform = "AgX"`, `scene.view_settings.look = "AgX - High Contrast"`.
- Resolución y timing: `1280x720`, `24 fps` o `30 fps`, `duration = 3.5` (draft `640x360 @ 24 fps`).

**Pitfall típico:**
Casi todos los modelos intentan activar bloom con `scene.eevee.use_bloom = True` (borrado en 4.2) o arman el compositor con `scene.node_tree` + `CompositorNodeComposite` + `glare.glare_type = "BLOOM"` (todo roto en Blender 5.0). Sin el `CompositorNodeTree` en `scene.compositing_node_group`, `NodeGroupOutput` con socket de interfaz y los strings en Title Case (`"Bloom"`), el script revienta antes de renderizar el primer frame.

---

## 4. Comparación de objetos (split screen 3D)

**Para qué sirve:** Comparativa lado a lado en una misma escena 3D (antes/después, versión A vs B, material mate vs metálico) separada por un divisor físico delgado y cámara centrada simétrica, evitando renderizar dos veces y unir en post.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####`).
Create a 3D split-screen comparison inside a single scene: place a thin vertical dark divider plane at `x = 0` aligned with the camera axis, flanked by two contrasting backdrop alcoves (left side warm slate, right side cool charcoal).
Place Variant A at `x = -1.6` (e.g., matte ceramic torus-knot or beveled cube, `Metallic = 0.0`, `Roughness = 0.65`) and Variant B at `x = +1.6` (e.g., brushed chrome finish, `Metallic = 0.95`, `Roughness = 0.15`), both rotating synchronously around local Z by 180 degrees over the full duration.
Add matching 3D label headers above each half (`"BEFORE"` at `x = -1.6, z = 2.2` and `"AFTER"` at `x = +1.6, z = 2.2`) using `FONT` curves.
Frame both halves symmetrically with a centered static camera (`location = (0, -7.5, 1.3)`, `cam.data.lens = 55`) so the divider sits cleanly at the horizontal center of the frame.
Use dedicated area lights on each side with tight `light.data.spread = math.radians(65)` so lighting from side A does not spill unevenly onto side B.
Render with `BLENDER_EEVEE`, `scene.eevee.taa_render_samples = 24`, `scene.eevee.use_raytracing = True`, `scene.view_settings.view_transform = "AgX"`.
```

**Settings técnicos clave:**
- Engine y samples: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 24`, `scene.eevee.use_raytracing = True`.
- Encuadre y luz: `cam.data.lens = 55` (o `cam.data.type = "ORTHO"` si querés cero perspectiva lateral), `AREA` lights con `light.data.spread` acotado (`~1.1 rad`).
- Salida: `1280x720`, `24 fps`, `duration = 4.0`.

**Pitfall típico:**
Si ponés luces sin acotar `spread` o un piso único muy reflectivo sin barrera, la luz y los reflejos del lado B contaminan el lado A y arruinan la sensación de comparación controlada. También es común usar una focal demasiado angular (`lens = 24`): distorsiona ambos objetos hacia los bordes; usar `lens >= 50` (o `ORTHO`) mantiene las proporciones comparables.

---

## 5. Loop perfecto (frame 1 = frame N+1)

**Para qué sirve:** Fondo o pieza hipnótica que repite en bucle sin ningún salto ni micro-pausa al volver del último frame al primero. Ideal para reels, fondos de pantallas, visuales musicales o banners.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####`).
Create a seamless 360-degree looping kinetic sculpture: 12 nested beveled rings arranged along a circular path, each rotating smoothly around its local axis with a phase offset of `2 * math.pi * i / 12`, while the entire assembly rotates 360 degrees around Z.
Critical seamless-loop math: let `total = max(2, int(round(args.duration * args.fps)))`. Set `scene.frame_start = 1` and `scene.frame_end = total`. Keyframe the start state at `frame = 1` and the exact completed cycle (`+2 * math.pi`) at `frame = total + 1` so frame `total` stops one step before frame `1` with zero duplicate frames.
Set EVERY F-curve keyframe interpolation to `LINEAR` using Blender 5.0 slotted actions: `from bpy_extras import anim_utils`, `cb = anim_utils.action_get_channelbag_for_slot(obj.animation_data.action, obj.animation_data.action_slot)`, iterate `cb.fcurves` and set `kp.interpolation = "LINEAR"`.
For any wave/bobbing motion, use exact periodic math `math.sin(2 * math.pi * (frame - 1) / total)` per frame rather than random noise.
Use `BLENDER_EEVEE`, `scene.eevee.taa_render_samples = 24`, `scene.render.use_motion_blur = True`, `scene.render.motion_blur_shutter = 0.5`, `scene.view_settings.view_transform = "AgX"`.
```

**Settings técnicos clave:**
- Matemática del loop: `scene.frame_start = 1`, `scene.frame_end = total`, keyframe final en `frame = total + 1` con interpolación `'LINEAR'` vía `anim_utils.action_get_channelbag_for_slot(...)`.
- Engine y blur: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 24`, `scene.render.use_motion_blur = True`, `scene.render.motion_blur_shutter = 0.5`.
- Salida: `720x720` (1:1) o `1280x720`, `30 fps`, `duration = 4.0` (120 frames exactos).

**Pitfall típico:**
Dos errores clásicos que arruinan el loop: (1) poner el keyframe de 360° en `frame = total` en vez de `frame = total + 1`, lo que duplica la pose de inicio/fin y genera un "tironcito" visible en cada vuelta; (2) dejar la interpolación default `'BEZIER'`, que frena la velocidad en el frame 1 y al final, produciendo un pulso de desaceleración en cada ciclo. Y recordá: en Blender 5.0 `action.fcurves` crashea; sí o sí hay que pasar por `channelbag`.

---

## 6. Tipografía cinética simple

**Para qué sirve:** Frase corta (3–5 palabras clave) con entrada escalonada palabra por palabra, leve rotación o punch de escala y cámara que acompaña el ritmo. Excelente para openers, ganchos de 3–5 segundos o títulos de capítulo sin tocar After Effects.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####`).
Create a crisp 3D kinetic typography sequence for the 3-word phrase `"BUILD"`, `"LOCAL"`, `"VIDEO"` stacked or sequenced in 3D space over a clean dark slate studio background.
Create each word as a separate `FONT` curve object (`align_x = "CENTER"`, `align_y = "CENTER"`, `extrude = 0.12`, `bevel_depth = 0.015`, `bevel_resolution = 3`). Load a clean sans-serif system font if available (e.g. `/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf` via `bpy.data.fonts.load`), falling back cleanly to Blender's built-in font if missing.
Stagger each word's entrance across the timeline (word 1 at 0.1s, word 2 at 1.0s, word 3 at 1.9s): animate `scale` from `(0.001, 0.001, 0.001)` to `(1.0, 1.0, 1.0)` and `rotation_euler[0]` from `math.radians(25)` to `math.radians(90)` over 12 frames using `BACK` easing via `bpy_extras.anim_utils.action_get_channelbag_for_slot`. Highlight the final word (`"VIDEO"`) with a warm amber emissive accent material.
Animate a camera (`cam.data.lens = 50`) tracking a moving `Target` empty that smoothly pans from word 1 to the full phrase composition.
Use `BLENDER_EEVEE`, `scene.eevee.taa_render_samples = 24`, `scene.render.use_motion_blur = True`, `scene.view_settings.view_transform = "AgX"`, `scene.view_settings.look = "AgX - Punchy"`.
```

**Settings técnicos clave:**
- Tipografía: `bpy.data.curves.new(..., type="FONT")` con `extrude`, `bevel_depth`, `bevel_resolution`, `align_x = "CENTER"`, `align_y = "CENTER"`.
- Engine y samples: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 24`, `scene.render.use_motion_blur = True`.
- Salida: `1280x720` (o `720x1280` vertical), `30 fps`, `duration = 4.0`.

**Pitfall típico:**
Animar `scale` desde `(0, 0, 0)` exacto a veces produce normales degeneradas o artefactos de shading/motion-blur en el frame de entrada; arrancá en `(0.001, 0.001, 0.001)` o animá `hide_render` / posición fuera de cuadro. Además, los objetos `FONT` en Blender nacen acostados en el plano XY (`rotation_euler[0] = 0`): si olvidás rotarlos `math.radians(90)` en X, la cámara horizontal ve solo el canto finito de las letras.

---

## 7. Fondo abstracto con partículas/geometría

**Para qué sirve:** Backdrops animados con campos de instanciación procedural (esferas, cubos o prismas ondulando con ruido 3D) usando Geometry Nodes en vez de simulaciones físicas pesadas. Rápido, 100% determinista y fácil de teñir con paleta de marca.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####`).
Build an abstract animated geometric background using a Blender 5.0 Geometry Nodes modifier (`obj.modifiers.new("Field", "NODES")`, `bpy.data.node_groups.new("FieldGN", "GeometryNodeTree")`) — avoid baked physics particle simulations so every frame is strictly deterministic.
Inside the Geometry Nodes tree: generate a `GeometryNodeMeshGrid` (24x24 vertices, size 16x16), displace vertex Z using a 4D `ShaderNodeTexNoise` driven by `GeometryNodeInputPosition` and a driven/keyframed `W` input (animating smoothly from `0.0` to `1.5` over `--duration`), then place beveled icospheres (`GeometryNodeMeshIcoSphere`, subdivisions `2`, radius `0.14`) via `GeometryNodeInstanceOnPoints` with slight scale variation.
Assign a satin dark-indigo metallic material (`Metallic = 0.65`, `Roughness = 0.28`) to the instances and light the field with two opposing low-angle colored `AREA` lights (magenta and cyan) to catch specular highlights across the wave crests.
Frame from a low sweeping camera (`cam.data.lens = 35`, `cam.data.dof.use_dof = True`, `cam.data.dof.focus_distance = 7.5`, `cam.data.dof.aperture_fstop = 2.0`) gliding slowly forward.
Use `BLENDER_EEVEE`, `scene.eevee.taa_render_samples = 24`, `scene.view_settings.view_transform = "AgX"`.
```

**Settings técnicos clave:**
- Geometría procedural: `obj.modifiers.new(..., "NODES")` con `GeometryNodeMeshGrid`, `GeometryNodeSetPosition`, `ShaderNodeTexNoise` (4D, animando `W`), `GeometryNodeInstanceOnPoints`. (Alternativa clásica si pedís partículas: `PARTICLE_SYSTEM` con `particle_system.settings.physics_type = "NO"` o `"NEWTON"` y `render_type = "OBJECT"`).
- Engine y DoF: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 24`, `cam.data.dof.use_dof = True`, `cam.data.dof.aperture_fstop = 2.0`.
- Salida: `1280x720`, `24 fps`, `duration = 5.0`.

**Pitfall típico:**
En sistemas de partículas tradicionales (`PARTICLE_SYSTEM`) sin bake explícito, saltar frames o renderizar en headless puede desincronizar el caché de físicas o hacer que en el frame 1 la escena arranque vacía (`frame_start = 1` sin pre-roll negativo como `frame_start = -50`). Con Geometry Nodes + `ShaderNodeTexNoise` en modo 4D el estado de cada frame es una función pura del tiempo y nunca se rompe en headless; el único cuidado es no exceder ~1.500–3.000 instancias simples si renderizás en CPU.

---

## 8. Transición de cámara tipo dolly-zoom fake

**Para qué sirve:** Efecto "Vértigo" (Hitchcock) donde el sujeto central mantiene aproximadamente el mismo tamaño en pantalla mientras el fondo se comprime o expande violentamente. Sirve como golpe dramático, transición entre secciones o énfasis visual.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####`).
Create a dramatic dolly-zoom ("Vertigo") camera shot centered on a hero monolith or bust-like pedestal at `(0, 0, 1.5)` framed inside a long architectural corridor of 10 evenly spaced glowing arch frames receding along `+Y` (from `y = 2` to `y = 22`) so perspective compression is unmistakable.
Keep the subject height constant in frame using the exact dolly-zoom relation: choose a constant `k = distance / lens` (for example at start `distance_start = 4.0`, `lens_start = 28.0` -> `k = 4.0 / 28.0`; at end `lens_end = 110.0` -> `distance_end = k * 110.0 = 15.71`).
Keyframe BOTH `cam.location.y` (moving backward from `-distance_start` to `-distance_end` along `-Y`) AND `cam.data.lens` (zooming in from `28.0` to `110.0`) on EVERY frame using a smooth ease-in-out curve `t_eased = 0.5 - 0.5 * math.cos(math.pi * t)` so the ratio `distance / lens` stays locked throughout the entire move.
Point the camera straight at the hero via a `TRACK_TO` constraint on a `Target` empty at `(0, 0, 1.5)`, and set `cam.data.clip_end = 200.0`.
Use `BLENDER_EEVEE`, `scene.eevee.taa_render_samples = 24`, `scene.render.use_motion_blur = True`, `scene.render.motion_blur_shutter = 0.35`, `scene.view_settings.view_transform = "AgX"`, `scene.view_settings.look = "AgX - High Contrast"`.
```

**Settings técnicos clave:**
- Relación dolly-zoom: keyframe por frame de `cam.location` y `cam.data.lens` manteniendo `distance / cam.data.lens == constante` (`lens` de `28 mm` a `110 mm`), con `cam.data.sensor_width = 36.0` y `cam.data.clip_end = 200.0`.
- Engine y samples: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 24`, `scene.render.use_motion_blur = True`.
- Salida: `1280x720`, `30 fps`, `duration = 3.0`.

**Pitfall típico:**
Si solo ponés dos keyframes (inicio y fin) en `cam.location` y `cam.data.lens` con easing Bézier estándar, aunque los valores coincidan en los extremos, las curvas intermedias pueden desfasarse ligeramente o el sujeto "respira" (se agranda y achica a mitad del plano), especialmente si las geometrías de fondo no tienen referencias de profundidad. Muestrear ambos valores con el mismo `t_eased` frame a frame y poblar el fondo con arcos/columnas repetitivas garantiza que el efecto se lea al instante.

---

## 9. Iluminación de estudio de 3 puntos

**Para qué sirve:** Set reusable de fotografía/video profesional (Key + Fill + Rim + ciclorama curvo) para que cualquier modelo 3D, texto o producto se vea con volumen, separación del fondo y sombras controladas, sin depender de HDRIs externos.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####`).
Build a reusable 3-point studio lighting stage with a curved cyclorama backdrop (a beveled L-shaped sweep mesh shaded smooth with matte mid-dark gray `Base Color = (0.08, 0.085, 0.095, 1.0)`, `Roughness = 0.85`) and a test hero subject at `(0, 0, 1.0)` (a subdivided glossy-ceramic monkey `bpy.ops.mesh.primitive_monkey_add` with `SUBSURF` modifier level 2, or a faceted geometric sculpture) gently rotating 60 degrees over `--duration`.
Create three `AREA` lights all aimed at a central `Target` empty via `TRACK_TO`:
1. Key light: warm-white `(1.0, 0.94, 0.86)`, `shape = "RECTANGLE"`, `size = 3.2`, `size_y = 2.0`, `energy = 450`, `spread = math.radians(85)`, placed 45° camera-right and elevated.
2. Fill light: cool-neutral `(0.80, 0.88, 1.0)`, `shape = "RECTANGLE"`, `size = 5.0`, `size_y = 3.0`, `energy = 110` (~1:4 key-to-fill ratio), `use_shadow = False`, placed 60° camera-left at eye level.
3. Rim/Back light: crisp cool-cyan or warm-gold accent, `shape = "RECTANGLE"`, `size = 2.5`, `size_y = 0.8`, `energy = 600`, `spread = math.radians(55)`, placed behind and above the subject to carve a bright silhouette edge.
Set world background strength very low (`0.05`) so the 3 studio lights fully define the contrast.
Render with `BLENDER_EEVEE`, `scene.eevee.taa_render_samples = 32`, `scene.eevee.use_shadows = True`, `scene.eevee.shadow_resolution_scale = 1.0`, `scene.view_settings.view_transform = "AgX"`, `scene.view_settings.look = "AgX - Medium High Contrast"`.
```

**Settings técnicos clave:**
- Luces `AREA` (verificadas en 5.0): `light.data.shape = "RECTANGLE"`, `size`, `size_y`, `energy`, `color`, `spread`, `use_shadow`.
- Engine y sombras: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 32`, `scene.eevee.use_shadows = True`, `scene.eevee.shadow_resolution_scale = 1.0`. (Si optás por `CYCLES` en CPU para un render final de máxima calidad: `scene.cycles.samples = 64`, `scene.cycles.use_adaptive_sampling = True`, `scene.cycles.max_bounces = 6`, `scene.cycles.use_denoising = False` en builds sin OIDN).
- Color y salida: `scene.view_settings.view_transform = "AgX"`, `1280x720`, `24 fps`, `duration = 3.0`.

**Pitfall típico:**
Dejar el `World` Background en el gris default con `strength = 1.0` lava todas las sombras y aplasta el contraste de las 3 luces; bajalo a `0.02–0.08` para que mande el set de luces. En `BLENDER_EEVEE`, además, luces `AREA` con `energy` enorme y `size` diminuto generan sombras duras/dentadas; usar `size` generoso (`2.0–5.0`) suaviza la penumbra y los reflejos especulares.

---

## 10. Escena con audio mux

**Para qué sirve:** Escena 3D sincronizada por beats/marcas temporales a un track de audio externo (locución, música o SFX) que luego se muxea automáticamente con el flag `--audio` de `blender_render.py`.

**Prompt (EN):**
```text
Write a deterministic headless Blender 5.0 Python script (`scene.py`) compatible with `blender_render.py` (`--frames-dir`, `--fps`, `--width`, `--height`, `--duration` after `--`, render PNGs to `frame_####`).
Do NOT encode audio inside Blender or switch `file_format` to `FFMPEG` — audio muxing is handled externally by `blender_render.py --audio track.wav`.
Create a beat-synced 3D visual equalizer / rhythmic stage running at `BPM = 120` (one beat every `0.5s`): arrange 7 vertical rounded bars along X (`x = -3..+3`) with an emissive gradient from teal to amber, standing on a dark mirror-like floor.
Drive each bar's Z scale and `Emission Strength` deterministically on every frame from beat phase `phase = (t * (BPM / 60.0)) % 1.0`, using a punchy decay envelope `pulse = math.exp(-5.0 * phase)` combined with a per-bar harmonic weight so every beat hits cleanly on exact multiples of `0.5s` (`t = (frame - 1) / args.fps`).
Add subtle camera micro-push synchronized to every 2nd beat (bar downbeat) and keep framing clean (`cam.data.lens = 45`).
Use `BLENDER_EEVEE`, `scene.eevee.taa_render_samples = 24`, `scene.view_settings.view_transform = "AgX"`, `scene.view_settings.look = "AgX - Punchy"`.
```

**Settings técnicos clave:**
- Wrapper CLI (verbatim):
  ```bash
  python scripts/blender_render.py scene.py \
    --out /tmp/synced.mp4 --width 1280 --height 720 --duration 4 --fps 30 \
    --audio /ruta/al/audio.wav
  ```
- Sincronización en `scene.py`: `t = (frame - 1) / args.fps` (nunca `frame / fps`, para que el beat 0 arranque exacto en `t = 0.000s`), `scene.render.fps = args.fps`, `scene.render.fps_base = 1.0`.
- Engine y salida: `scene.render.engine = "BLENDER_EEVEE"`, `scene.eevee.taa_render_samples = 24`, `scene.render.image_settings.file_format = "PNG"`.

**Pitfall típico:**
`blender_render.py` hace el mux con `ffmpeg ... -c:v copy -c:a aac -b:a 192k -shortest`. Eso implica dos trampas directas: (1) si el audio dura **menos** que `--duration`, `-shortest` recorta el video antes de terminar la animación; (2) si el audio dura **más**, lo corta en seco al final sin fade-out (conviene pre-recortar y aplicar `afade` al audio con `ffmpeg` antes de muxear). Además, si el agente intenta poner `scene.render.image_settings.file_format = "FFMPEG"` para exportar audio desde Blender, `blender_render.py` falla porque busca `frame_*.png`.

---

## Flujo recomendado: draft rápido -> render final

Para no quemar minutos de CPU iterando a ciegas, probá siempre primero un draft chico y revisá un frame antes de mandar el render final:

```bash
# 1. Draft rápido (~10-20 s en CPU)
python scripts/blender_render.py scene.py \
  --out /tmp/draft.mp4 --width 320 --height 180 --duration 2 --fps 12

# 2. Final HD (EEVEE)
python scripts/blender_render.py scene.py \
  --out /tmp/final.mp4 --width 1280 --height 720 --duration 4 --fps 30
```
