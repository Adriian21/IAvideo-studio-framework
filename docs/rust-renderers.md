# Alternativas Rust headless (investigación 2026-12-17)

Búsqueda de un renderizador de video liviano **sin UI** en Rust, como
alternativa a Blender. Todo se clonó e inspeccionó en `/tmp/opencode/`; el
ejemplo de `vello_cpu` se compiló y ejecutó en esta máquina (Linux x86_64,
Vulkan disponible, Rust 1.100.1).

## Veredicto corto

- **2D/2.5D liviano y CPU-only: `vello_cpu` (Apache-2.0 OR MIT), sí.** Render
  headless real a `ffmpeg` por stdin; ejemplo probado en
  [`examples/rust-vello-cpu/`](../examples/rust-vello-cpu/README.md).
- **3D real sigue siendo Blender headless** (`docs/blender-and-3d.md`). Ningún
  motor Rust de la lista reemplaza 3D con luces/cámaras/materials sin invertir
  semanas.
- **`resvg`** (Apache-2.0 OR MIT) es la vía SVG→PNG CPU más simple si se quiere
  evitar Chromium (~5 MB CLI, sin navegador); sirve para generar un SVG por
  frame y rasterizar.
- **Descartados hoy**: `nannou` (no es headless; sin archivo `LICENSE`),
  `motionily` (prototipo sin releases ni export MP4 fuera de la app),
  `raea` (licencia **FSL-1.1-ALv2** con cláusula non-compete, no es open
  source OSI; requeriría revisión legal y stack Bevy/TS pesado),
  `video-rs`/`ffmpeg-next` (exigen `libav*-dev` y enlazan FFmpeg; el pipe al
  binario `ffmpeg` ya es simple y probado).

## Tabla comparativa

| Repo | SHA (2026-12-17) | Licencia | Stars | Headless | Veredicto |
|------|------------------|----------|-------|----------|-----------|
| `linebender/vello` | `237b71a3e096c648a704bae0c2608747e66e6f30` | Apache-2.0 OR MIT | 4.587 | Sí: `vello_cpu` CPU puro; `vello_gpu` wgpu offscreen | **Documentado + ejemplo probado** |
| `linebender/resvg` | `d08bae066591076d8a77abf5b834ad19b91ea9c2` | Apache-2.0 OR MIT | 4.276 | Sí: SVG→pixmap CPU | **Documentar** como vía SVG sin Chromium |
| `linebender/tiny-skia` | `3f723f61b2553fef01a515086a013369c5e2661b` | BSD-3-Clause | 1.706 | Sí: raster CPU mínimo; **sin texto** | **Documentar** como fallback |
| `nannou-org/nannou` | `02860f42c400aa32403824dc2fc7d327b8c9ad7c` | MIT OR Apache-2.0 (sin `LICENSE` en el repo) | 6.794 | **No**: requiere ventana/event loop | **Skip** |
| `sergiosoftdev/motionily` | `bbb413febca8a628e8cb2c010d06a95be052b7c3` | MIT | 0 | Parcial: motor con `new_headless`, sin CLI de export | **Skip / vigilar** |
| `shinyobjectz/raea` | `1a1f209f85b03374085d6ee2188780b6b407c7b7` | **FSL-1.1-ALv2** (non-compete; Apache-2.0 recién a los 2 años) | 6.408 | Sí (`raea render`) pero stack GPU/Bevy/TS | **Skip** (licencia) |
| `oddity-ai/video-rs` | `0e7d55b9f9821b165472f2e4ccfb5affcdddedb2` | MIT OR Apache-2.0 (FFmpeg LGPL/GPL) | 431 | Sí, bindings FFmpeg (requiere `libav*-dev`) | **Skip**: usar `ffmpeg` CLI |

## `vello_cpu` 0.5.0: cómo funciona y qué probamos

- `vello_cpu` es rasterizado CPU multihilo/SIMD, sin GPU ni ventana;
  `vello_gpu` (misma familia) ofrece wgpu offscreen si hay GPU.
- API 0.5.0: `RenderContext`, `Pixmap`, `Resources`, `RenderSettings`,
  `RasterizerSettings`; se dibuja con `set_paint`/`fill_path`/`fill_rect`/
  `stroke_path` y `pixmap.data_as_u8_slice()` da RGBA premultiplicado que se
  escribe al stdin de `ffmpeg`.
- **Ojo con la versión**: `main` ya usa otra API (`FillDraw::new`), los
  ejemplos del repo no compilan contra 0.5.0 y la API cambia entre releases.
  Por eso el ejemplo fija `vello_cpu = "=0.5.0"` y versiona `Cargo.lock`.
- **Texto**: 0.5.0 no tiene shaping de alto nivel (`glyph_run` requiere
  calcular glyph IDs con `rustybuzz`/`parley`). Para tipografía cinética es
  más simple `resvg` (SVG con texto) o el pipeline HTML/Chromium.
- **Color**: el RGBA es premultiplicado; para transparencia real hay que
  des-premultiplicar antes de ffmpeg.

Resultados medidos (incluye encode H.264 con `-preset` default):

| Resolución | Frames @30 | Tiempo total | Binario |
|------------|------------|--------------|---------|
| 640×360 | 60 (2,0 s) | 0,24 s | 1,7 MB |
| 1920×1080 | 30 (1,0 s) | 0,69 s | 1,7 MB |

Compilación en frío: 55 s (62 crates, sólo 2 `unsafe` en `vello_cpu`/`vello_common`).

## Cuándo elegir cada camino

| Necesidad | Camino |
|-----------|--------|
| 3D con profundidad, luces, cámara, materiales | `blender-headless` (Blender 4.2+) |
| Motion graphics 2D con texto/layout/CSS/SVG/canvas | `motion-design-render` (HTML → Chromium → ffmpeg) |
| 2D CPU-only sin navegador, binario chico, animación procedural | `vello_cpu` (ejemplo incluido; requiere toolchain Rust) |
| 2D vectorial con texto desde SVG sin Chromium | `resvg` (SVG por frame → PNG/RGBA → ffmpeg) |
| Props 3D estáticos sueltos | `sculta` o geometría procedural en Blender (ver `docs/blender-and-3d.md`) |

## Costo y límites

- Todo es $0 y local; Rust suma ~1 GB de toolchain e instalación/compilación
  inicial. No se agregó como skill core para no imponer esa dependencia.
- No hay magia: `vello_cpu` no reemplaza 3D ni genera modelos/footage AI.
- `raea` se descartó por licencia (FSL con cláusula de no competencia); no usar
  su código. `nannou` no trae archivo de licencia en el repo.
- El ejemplo `examples/rust-vello-cpu/` es original (MIT) y solo depende de
  `vello_cpu 0.5.0` (Apache-2.0 OR MIT).
