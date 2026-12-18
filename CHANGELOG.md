# Changelog

## 2.3.0 — 2026-12-18

Física/destrucción con Physika, instalación de Baku y evaluación de repos 3D y de prompts.

### Added

- `voyager-so/physika` (MIT/Apache-2.0 + add-on GPL-3.0-or-later) pinneado en `optional` (SHA `3839fdf5`): skill upstream `physika` (fracture, debris, smoke, bake, preview y CLI `uvx physika`), modo standalone sin Blender y export a USD.
- `examples/physika-standalone/`: pared fracturada → `.vsim` + `.usdc` (probado: 48 frames en ~0,6 s, 23/24 piezas rotas, USD ~103 KB).
- `tests/test-physika.sh`: instala `physika[usd]==0.2.1` con `uv`, corre el ejemplo y valida take + USD (SKIP sin `uv`; 9 asserts, verde).
- `docs/physics-and-destruction.md`: relevamiento de Physika, instalación (standalone + add-on con `doctor` OK en Blender 5.0.1), límites y licencias.
- **Baku 0.7.5 instalado** (GPL-3.0-or-later, binario externo, no vendorizado): daemon headless con Blender 5.3 in-process, CLI `ba` + MCP y edición en Psychoscript. Instalado desde el release de GitHub con `install.sh` firmado (ed25519 OpenSSL 3 + SHA256 verificados); Workbench 640×360 probado en CPU/GL software (sin GPU); skill GPL enlazada (symlink) a la carpeta del agente.
- `tests/test-baku.sh`: versión, status, sesión, script Psychoscript, render Workbench (PNG no en blanco) y shutdown (SKIP sin `ba`; 9 asserts, verde; no se agrega a CI por el binario de ~342 MB).
- `docs/video-prompt-guides.md`: guía de prompts HappyWan (Alibaba Cloud Model Studio) — fórmulas básica/avanzada, referencias `@Image/@Video/@Audio`, storyboards/timestamps, negativos y portabilidad a `video-prompt-craft`/`video-prompt-director`.

### Changed

- `docs/blender-and-3d.md`: Baku pasa de watchlist a **instalado**; se suman filas evaluadas de `ariel-nathan/motionbricks-studio` (watchlist), `davila7/claude-code-templates` (catálogo complementario, no pinneado) y `kajisho5/ffmpeg-skill` (próximo candidato); Physika integrado.
- `docs/skills-catalog.md`, `README.md`, `THIRD_PARTY_NOTICES.md`: reflejan Physika, Baku instalado (binario GPL) y los docs nuevos.
- Manifiesto: 11 repos, 49 skills (`core` 12, `optional` 24, `paid` 13).

## 2.2.0 — 2026-12-17

Integración de Blender headless y alternativa Rust 2D.

### Added

- `curated/blender-headless/`: skill curada con `scripts/blender_render.py` (scene.py bpy → `blender -b --factory-startup` → PNG → ffmpeg MP4, audio opcional), contrato de escena, QA, troubleshooting y prompt pack.
- `examples/blender-first-video/`: escena 3D determinista (título MUSE + anillo + cámara + luces) y README; probada con Blender 5.0.1 (72 frames 640×360 @ 24 fps → MP4 H.264 en ~2 min).
- `tests/test-blender.sh`: validaciones del wrapper, render corto real, mux AAC y fallo de escena sin render (SKIP sin Blender/ffmpeg; `REQUIRE_BLENDER=1` lo exige).
- `EL4CTEO/blender-skills` (MIT) pinneado en `optional` (SHA `164b01d0`) con 9 skills headless: `blender-core`, `blender-scene-setup`, `blender-camera-framing`, `blender-lighting-lookdev`, `blender-rendering`, `blender-compositing`, `blender-video-editing`, `blender-asset-qa`, `blender-export-pipelines`.
- `docs/blender-and-3d.md`: relevamiento de `rust-blender-mcp` (Apache-2.0, documentado), `mcp-for-blender` (GPL, GUI), `baku` (GPL, watchlist), `sculta` (GPL, props), `arjun988` y `mromidev` (patrones).
- `docs/rust-renderers.md` y `examples/rust-vello-cpu/`: alternativa 2D CPU-only con `vello_cpu =0.5.0` (60 frames 640×360 en 0,24 s; 1080p 30 frames en 0,69 s); descartes de `nannou`, `motionily`, `raea` (FSL) y `video-rs`.
- `scripts/doctor.sh`: chequeo informativo de `blender` y `cargo`.
- CI: job `blender` que instala Blender/ffmpeg en Ubuntu y corre `tests/test-blender.sh`; chequeos de sintaxis de `blender_render.py` y `scene.py`.

### Changed

- Manifiesto: 10 repos, 48 skills (`core` 12, `optional` 23, `paid` 13).
- `THIRD_PARTY_NOTICES.md`: aviso de subprocess GPL de Blender (código GPL-2.0-or-later, binarios oficiales GPL-3.0-or-later), `scene.py` bajo GPL-3.0-or-later y atribución MIT de EL4CTEO.
- `README.md`, `docs/pipeline-0-usd.md`, `docs/skills-catalog.md` actualizados con el flujo 3D y la alternativa Rust.

## 2.1.0 — 2026-12-17

Integración de `thenecohub/construcao-viral` (MIT).

### Added

- `curated/construction-timelapse/`: skill curada, agnóstica de modelo e idioma, con prompts reutilizables (imágenes de etapas en orden inverso, QA de escenario/luz/continuidad/operarios, clips con frames inicio/fin, portada), tips de packaging viral (hook, subtítulos, CTA, zoom, loudness, pacing, guion, disclosure) y troubleshooting.
- `curated/construction-timelapse/scripts/slowmo.py`: desaceleración portable con `ffprobe` + ffmpeg `minterpolate`, escalado opcional y salida atómica.
- `docs/construcao-viral.md`: análisis del repo, qué se integró, qué se excluyó y por qué.
- `thenecohub/construcao-viral` pinneado (`d6454c4`) en `manifest/repos.tsv` como `optional`, con las skills upstream `construcao-viral` y `construcao-viral-finalizar`.
- `tests/test-slowmo.sh`: 12 asserts con video sintético (escala, sin escala, errores).
- CI: chequeo de sintaxis de `slowmo.py` y ejecución de `test-slowmo.sh`.

### Changed

- Manifiesto: 9 repos, 38 skills (`core` 12, `optional` 13, `paid` 13).
- `THIRD_PARTY_NOTICES.md`, `docs/skills-catalog.md`, `README.md`, `SETUP.md` actualizados con la nueva skill, repo y atribución MIT.

## 2.0.0 — 2026-12-17

Refactor P0+P1: repo honesto, instalador real y pipeline 0 USD probado.

### Added

- `manifest/repos.tsv` y `manifest/skills.tsv`: 8 repos pinneados por SHA completo con licencia, grupo, costo y dependencias; 35 skills mapeadas (`install_as`) en grupos `core` (12), `optional` (10) y `paid` (13).
- `scripts/install.sh`: instalador con preflight de `git`, clon/fetch del SHA pinneado, instalación atómica en carpeta temporal, copia a OpenCode/Claude con marcador `.muse-framework-managed`, `--dir`, `--agent`, `--agent-dir`, `--group`, `--only`, `--manifest-dir`, `--force`, `--uninstall`, `--dry-run`, lock, resumen de fallos y exit code correcto.
- `scripts/doctor.sh`, `scripts/verify-models.sh`, `scripts/check-manifest.sh`.
- `curated/motion-design-render/`: skill propia y portable con `scripts/render.py` (HTML `window.seek(t)` → Playwright/Chromium → ffmpeg, probes, audio, sin rutas locales ni credenciales).
- `examples/first-video/film.html`: video de ejemplo reproducible 100% local (probado: H.264 960×540 30 fps 2 s).
- `tests/test-install.sh` (63 asserts offline con repos bare locales), `tests/test-models.sh` (5 asserts con opencode falso), `tests/test-render.sh` (14 asserts end-to-end con Playwright+ffmpeg).
- Documentación: `docs/pipeline-0-usd.md`, `docs/models.md`, `docs/skills-catalog.md`, `docs/troubleshooting.md`, `SETUP.md` reescrito.
- `LICENSE` (MIT), `THIRD_PARTY_NOTICES.md`, `CHANGELOG.md`, `.gitignore`, CI en `.github/workflows/ci.yml`.
- `setup-muse-framework.sh` ahora es un envoltorio local que delega en `scripts/install.sh`.

### Changed

- `README.md` reescrito: sin `bash <(curl ...)`, con grupos, modelos verificados y pipeline gratis.
- Modelos: separadas las rutas Claude Code CLI (suscripción) y OpenCode/OpenRouter (IDs `openrouter/anthropic/*` se cobran en OpenRouter); aclarado el opt-in de privacidad de Nemotron y que la generación AI de video/imagen no es gratis de forma confiable.
- Colisiones resueltas: LottieFiles `motion-design` → `ui-motion-principles`; `character-consistency` de `ai-film-skills` omitida.
- `last30days` y `social-media-research-skills` quedan opt-in (`optional`/`paid`), con avisos de cookies/instalación automática/API paga.

### Removed

- Copias parciales/stubs commiteadas: `cinematic-video-master/`, `motion-design-skill/`, `social-media-research-skills/` (ahora se instalan desde upstream pinneado).
- `STATUS.md` (contenía referencias a un zip inexistente).
- `nuwa-skill` del manifiesto (42 MB, fuera de alcance).
- URL muerta `anthropics/last30days-skill` en `SETUP.md`.
