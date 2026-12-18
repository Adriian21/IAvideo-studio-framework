# Blender y alternativas 3D livianas (investigación 2026-12-17)

Investigación de repos abiertos para diseñar y renderizar video 3D sin UI,
sin costo y sin copiar código GPL al repo. Fecha de verificación: 2026-12-17,
ampliada el 2026-12-18. Todo lo citado se clonó e inspeccionó en
`/tmp/opencode/`; Blender 5.0.1 se probó headless en esta máquina (Linux, sin
GPU dedicada).

## Qué quedó integrado

| Pieza | Rol | Estado |
|-------|-----|--------|
| `curated/blender-headless` (propia, MIT) | Skill curada: `scene.py` bpy → `blender -b` → PNG → ffmpeg → MP4, con QA y prompt pack | Probada end-to-end (Blender 5.0.1: 72 frames, 640×360, ~2 min) |
| `EL4CTEO/blender-skills` (MIT) | 9 skills upstream headless (`blender-core`, `scene-setup`, `camera-framing`, `lighting-lookdev`, `rendering`, `compositing`, `video-editing`, `asset-qa`, `export-pipelines`) | Pinneada en `optional`, SHA `164b01d0`; instalación real y `env_report`/`scene_audit` probados con Blender 5.0.1; resto escrito para 5.2/5.3 |
| `voyager-so/physika` (MIT/Apache-2.0 + add-on GPL) | Motor de física/destrucción (Jolt) con skill upstream `physika`: fractura, debris, humo, bake, preview y CLI; modo standalone sin Blender | Pinneado en `optional`, SHA `3839fdf5`; standalone probado (48 frames, 23/24 piezas, USD) y add-on con doctor OK en Blender 5.0.1; ver [docs/physics-and-destruction.md](physics-and-destruction.md) |

Instalación del grupo opcional:

```bash
bash scripts/install.sh --group optional
# o solo lo de Blender:
bash scripts/install.sh --only blender-headless,blender-agent-skills
```

Render de ejemplo:

```bash
python curated/blender-headless/scripts/blender_render.py \
  examples/blender-first-video/scene.py \
  --out /tmp/blender-first.mp4 --width 640 --height 360 --duration 3 --fps 24
```

## Relevamiento de repos

| Repo | SHA HEAD (2026-12-17) | Licencia | Tamaño / madurez | Headless | Video | Decisión |
|------|-----------------------|----------|------------------|----------|-------|----------|
| `EL4CTEO/blender-skills` | `164b01d081a3a45920402b527c0dddb4b02a3b14` | MIT | 28 skills, ~26 MB repo (skills 1,6 MB), actualizado 2026-12-16 | Sí (`run_in_blender.py --tool`) | Sí: render batch, turntable, VSE, QA | **Pinnear** 9 skills `optional` |
| `EL4CTEO/rust-blender-mcp` | `96989a480a7423ba25dffed77ba09716590b7e31` (v0.5.7) | Apache-2.0 | 4 crates Rust + bridge PyO3; ~6 MB; creado 2026-12-03 | Sí: lanza `blender --background` | Sí: stage/animate/render still o animación/pases | **Documentar** como opción joven; binario npm/cargo con release v0.5.7 y `SHA256SUMS` |
| `ahujasid/mcp-for-blender` | `4cae3ff6fd797c89a04a954a27f837d7dbcebc78` | GPL-3.0-or-later | 39,7k stars, 53 contribuidores | **No**: el addon rechaza `blender -b` | Sí con Blender GUI + APIs pagas (Tripo, Meshy, RenderBoy, fal.ai) | **Solo docs**: requiere GUI, telemetría por defecto, `curl \| sh` |
| `anomalyco/baku` | release `v0.7.5` (2026-12-18) | GPL-3.0-or-later | Daemon + Blender 5.3 in-process; binario ~342 MB (tar.zst), ~999 MB desplegado; creado 2026-12-08 | Sí (daemon warm, headless) | Sí: EEVEE/Cycles/Workbench, secuencias, `ba edit` (MP4), granja GPU | **Instalado** (binario externo, no vendorizado): firma ed25519 + SHA256 verificados; Workbench CPU/GL software probado; skill enlazada al agente. Ver sección 5 |
| `wrong-nebula/sculta` | `bdf85539a2b458ba50e2acd92ec8a15d3bbc048b` | GPL-3.0-or-later | Motor 3D puro Rust/WASM (~1,2 MB), 31k stars en 15 días | Sí (zero install vía `npx`) | **No**: solo stills y SVG; sin animación | **Solo docs** como generador de props `.glb`/`.step`; señales de hype, usar con pin |
| `voyager-so/physika` | `3839fdf5ff4355f6e8565391acdcc2ee122d8af1` (v0.2.1) | MIT OR Apache-2.0; add-on GPL-3.0-or-later | Wheel ~7 MB; 340 stars y creado 2026-12-16; Jolt | Sí: Python standalone y add-on Blender 4.5+ (probado 5.0.1) | Sí vía Blender: fractura, debris, humo, USD/Alembic | **Pinnear** skill `physika` en `optional`; ver [docs/physics-and-destruction.md](physics-and-destruction.md) |
| `ariel-nathan/motionbricks-studio` | `8a4902eddc05b51c3cabcdc71f4913d39bcf057f` | Apache-2.0 (NOTICE NVIDIA MotionBricks) | ~686 KB sin `node_modules`; 0 stars y creado 2026-12-17; necesita Node 22+ | Sí: MCP local headless (`studio/mcp.mjs`) | **No renderiza video**: exporta GLB/BVH/JSON/ZIP; GLB importa en Blender 5.0.1 con armature y action | **Watchlist + docs**: probado MCP y export; no pinneado por inmadurez |
| `davila7/claude-code-templates` | `1d68b59fa62325da0427c20103391fba83c3920f` | MIT (repo); componentes con licencias mixtas | ~356 MB; 35k stars; 934 `SKILL.md`; CLI con analytics a `aitmpl.com` por defecto | Parcial: instala componentes vía `npx`; no es un renderer | Depende del componente; incluye skills de video | **Solo docs / catálogo complementario**: no pinneamos el monorepo; ver receta y avisos abajo |
| `kajisho5/ffmpeg-skill` | `cd9c68ee7a0195c87a39a3770a85894a907813b5` | MIT | ~120 MB (skill útil ~3,5 MB); 17.5k stars; 41 herramientas FFmpeg + MCP | Sí (`python3 scripts/*.py`, FFmpeg 6.1+, stdlib) | Sí: edición local (cortes, captions, reframe, loudness, checks) | **Docs / próximo candidato**: hallado vía `claude-code-templates`; no pinneado para no copiar 120 MB al agente |
| `arjun988/blender-skills` | `7b6c2b12b00c9774d4e504f785db32ce9761f250` | MIT | 95 skills, ~4,3 MB, solo texto | No (asume MCP/GUI) | Parcial: tablas de cámara, luces, pases, QA | **Solo patrones**: referencias fuera de cada skill, `uvx blender-mcp` sin pin, Meshy pago |
| `mromidev/claude-blender-skills` | `567116bf3514ce0e469c2cb5cb04fa974fca217a` | MIT | 3 skills de cine con scripts bpy | Parcial (nombres de escena fijos) | Sí: recetas de film/forest/car | **Solo lectura** |
| `Evolink-AI/Awesome-Blender-Seedance-Workflow-Usecases` | `7a9d91a84097cd8410bf684d316c5156a5ee1f55` | CC BY 4.0 | ~547 MB, sin `SKILL.md` | N/A | Casos de prompts Seedance | **Descartar**: licencia CC BY, tamaño, CTA comercial |

## Opciones para video 3D local

### 1. `blender-headless` (recomendada, probada)

- Blender instalado por apt/tarball + `scripts/blender_render.py` + `scene.py`.
- Sin dependencias Python extra; `bpy` lo trae Blender.
- Costo $0; tiempo ~1,5 s/frame a 640×360 con EEVEE en CPU (esta máquina).
- Límite honesto: la API de `bpy` cambia entre versiones; el wrapper no
  garantiza GPU; EEVEE puede requerir contexto gráfico (Workbench es fallback).
- Licencia: Blender es GPL-2.0-or-later; se invoca como binario externo, no se
  distribuye. Los scripts propios del repo son MIT.

## Trade-offs y rendimiento

- Un render 640×360 @ 24 fps de 3 s (72 frames) tardó ~2 minutos en CPU en
  esta máquina (≈1,5 s/frame); el cuello es EEVEE + arranque, no el encode.
- Para previews usá mitad de resolución/duración; para final, estimá
  `segundos_por_frame × frames` antes de lanzar.
- **Alternativa Rust 2D**: si lo que necesitás es 2D/2.5D sin navegador ni
  Blender, `vello_cpu` (CPU puro, Apache-2.0 OR MIT) renderiza 1080p a ~0,69 s
  por 30 frames en esta máquina. Ejemplo probado en
  [`examples/rust-vello-cpu/`](../examples/rust-vello-cpu/README.md) y análisis
  en [docs/rust-renderers.md](rust-renderers.md).

### 2. `EL4CTEO/blender-skills` (upstream opcional)

Skills con herramientas headless listas: `env_report`, `scene_audit`,
`camera_frame`, `turntable`, `render_batch`, `composite`, `vse_edit`,
`qa_check`, `review_shots`, `export_asset`. Uso:

```bash
python <skills-dir>/blender-core/scripts/run_in_blender.py --which
python <skills-dir>/blender-core/scripts/run_in_blender.py --list
```

Detalle importante: `run_in_blender.py` descubre las demás herramientas como
hermanas `blender-*/scripts/*.py` en el mismo directorio de skills. Por eso
las 9 skills se instalan juntas con prefijo `blender-` y no se renombran.
Efecto lateral: también lista `blender_render` (nuestro wrapper de
`blender-headless`), que no es una tool bpy; se ejecuta con `python3`, no con
`run_in_blender.py --tool`. Están redactadas para Blender 5.2/5.3; con
Blender 5.0.1 se verificaron `--which`, `--list`, `env_report` y
`scene_audit` (OK, `background: true`); el resto de las herramientas conviene
probarlas antes de confiar en ellas en tu versión.

### 3. `EL4CTEO/rust-blender-mcp` (opcional, joven)

Es la "versión Rust liviana sin UI" más cercana: servidor MCP en Rust con
bridge nativo cargado dentro de un Blender lanzado con
`--background --factory-startup`. Probado con Blender 5.0.1: `doctor` detecta
el binario y `call --launch '"Ping"'` responde `pong`.

```bash
# Opción npm (fijar versión):
npm install -g @el4cteo/rust-blender-mcp@0.5.7
rust-blender-mcp doctor
rust-blender-mcp --exec guarded --read-only call --launch '"Ping"'
```

Riesgos/avisos: proyecto de días (creado 2026-12-03), el bridge es un `.so`
PyO3 que se carga dentro de Blender, las herramientas de assets usan red y
claves opcionales (Sketchfab/PolyPizza), y el bridge remoto TCP no va cifrado.
Usalo con `--exec guarded` (default), `--read-only` para inspección y sin
exponer el bridge a la red. No se instala por defecto ni se copia al repo;
preferí el flujo `blender -b --python` de `blender-headless` como baseline.

### 4. `sculta` (solo props estáticos, cero instalación)

```bash
npx -y sculta-3d@<versión> eval --strict --out prop.glb --render prop.png <<'EOF'
box | bevel(2)
EOF
```

GPL-3.0-or-later, sin animación ni video (solo mallas, stills y SVG). Sirve
para generar props `.glb`/`.step` e importarlos en Blender. Los stars y
benchmarks del repo crecieron de forma sospechosa en dos semanas; tratarlo
como herramienta auxiliar, no como base del pipeline.

### 5. `baku` (instalado, binario externo) y `mcp-for-blender`

- **baku** (instalado el 2026-12-18, versión 0.7.5): daemon headless con
  Blender 5.3 in-process, CLI `ba` + MCP y edición de escena en *Psychoscript*
  (JavaScript estilo `bpy`, sin Python). Se instaló **desde el release de
  GitHub** `v0.7.5` (no desde el servicio `anoma.ly`) con el `install.sh`
  oficial, que verifica **firma ed25519** (OpenSSL 3) **y SHA256** antes de
  escribir nada:

  ```bash
  # instalar (revisa el install.sh antes; este repo no lo ejecuta a ciegas)
  gh release download -R anomalyco/baku -p install.sh -p SHA256SUMS -p SHA256SUMS.sig
  BAKU_INSTALL_VERSION=0.7.5 sh install.sh
  # deja el binario en ~/.local/share/baku y el link ~/.local/bin/ba
  ```

  Verificado en esta máquina (Linux, sin GPU dedicada): `ba --version`,
  `ba status`, `session.reset`, un `script` Psychoscript que agrega un cubo,
  `render.frame` en preset `workbench` (contexto GL software/llvmpipe) a
  640×360 → PNG válido no en blanco, y `session.shutdown` limpio. La skill
  empaquetada (`current/skills/baku`, GPL) se enlazó a
  `~/.config/opencode/skills/baku`; **no** se copia al repo (es GPL, como
  Blender). Límites honestos: binario grande (~999 MB), proyecto muy nuevo
  (dic 2026), lenguaje propio (Psychoscript, no Python), y el render GPU
  (Cycles CUDA/OptiX, EEVEE Vulkan) necesita NVIDIA/Metal — sin GPU, usa
  Workbench o Cycles CPU. El preset `workbench` renderiza 320×180 por defecto;
  pasa `width`/`height` para resolución completa. Test reproducible:
  `tests/test-baku.sh` (se saltea si no está `ba`).
- **mcp-for-blender**: el addon se niega a correr en `blender -b`; es para
  Blender GUI, GPL y con telemetría activada por defecto. Solo se enlaza como
  alternativa para usuarios con interfaz.

## Cómo se verificó

- `blender --version` → 5.0.1 (apt); `apt-get install -y blender` en Ubuntu.
- Render real con `examples/blender-first-video/scene.py`: 72 frames PNG,
  MP4 H.264 640×360 @ 24 fps, 3,0 s; QA con `ffprobe` y extracción de frame.
- `tests/test-blender.sh`: validaciones del wrapper, render corto 160×90 + mux
  de audio y fallo de escena sin render (se saltea si no hay Blender/ffmpeg;
  en CI se instala Blender).
- `tests/test-physika.sh`: instala `physika[usd]==0.2.1` con `uv`, corre el
  ejemplo standalone y valida take `.vsim` + USD `.usdc` (se saltea sin `uv`).
- **baku 0.7.5**: instalado desde el release de GitHub con `install.sh`
  (firma ed25519 OpenSSL 3 + SHA256 verificados); `ba --version`, `ba status`,
  `session.reset`, `script` (cubo), `render.frame` workbench 640×360 (PNG no
  en blanco) y `session.shutdown`. Test: `tests/test-baku.sh` (se saltea sin
  `ba`; no se agrega a CI por el binario de ~342 MB).
- Clones de los repos listados verificados por `git rev-parse HEAD` y `LICENSE`.

## Avisos de licencia

- **Blender**: GPL-2.0-or-later. No se distribuye en este repo; se instala por
  separado y se invoca como proceso externo. Ver `THIRD_PARTY_NOTICES.md`.
- **baku**: GPL-3.0-or-later (enlaza Blender 5.3 in-process). Es un binario
  externo instalado desde su release firmado; **no** se vendoriza ni se copia la
  skill GPL al repo. Se invoca como `ba` (proceso externo) y la skill se enlaza
  en la carpeta del agente. Ver `THIRD_PARTY_NOTICES.md`.
- **EL4CTEO/blender-skills**: MIT, © 2026 EL4CTEO; se clona en SHA pinneado y
  se copian carpetas de skills, sin modificar.
- **EL4CTEO/rust-blender-mcp**: Apache-2.0, © 2026 EL4CTEO; solo se documenta
  la instalación desde su release, no se vendoriza.
- **arjun988/blender-skills** y **mromidev/claude-blender-skills**: MIT; solo
  se usaron como referencia de patrones, sin copiar archivos.
- **Evolink-AI**: CC BY 4.0; no se reutiliza contenido.
