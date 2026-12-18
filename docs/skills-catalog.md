# Catálogo de skills

Fuente de verdad: [`manifest/repos.tsv`](../manifest/repos.tsv) y [`manifest/skills.tsv`](../manifest/skills.tsv). Validación: `bash scripts/check-manifest.sh`.

## Repos pinneados

| Repo | SHA | Grupo | Licencia | Costo / deps | Notas |
|------|-----|-------|----------|--------------|-------|
| [svenkatreddy/universal-video-skills](https://github.com/svenkatreddy/universal-video-skills) | `b754ac2` | core | MIT © Smarty | gratis; python3 + ffmpeg (torch opcional) | Pack base de 10 skills; `scripts/smoke-test.sh` pasa |
| [tianlaiyinge/cinematic-video-master](https://github.com/tianlaiyinge/cinematic-video-master) | `00a870a` | core | MIT © Mason Mosen | gratis; solo texto | Módulos para Muse Video; límite ~10 s por clip |
| [howseen-ai/claude-motion-design](https://github.com/howseen-ai/claude-motion-design) | `3d90d34` | curado (core) | MIT © Howseen AI (Raphaël Aubry) | gratis | Inspiró `curated/motion-design-render`; el upstream directo no se instala |
| [mylxsw/cinematic-video-skill](https://github.com/mylxsw/cinematic-video-skill) | `0fbcccc` | optional | MIT © mylxsw + licencia Remotion | gratis; node 18+, ffmpeg, python3, uv, chromium | Instalado como `cinematic-video-remotion`; **Remotion es pago para empresas grandes**; `setup.sh` descarga fuentes sin checksum |
| [m4bwav/cinewright](https://github.com/m4bwav/cinewright) | `0113660` | optional | MIT © Mark Rogers | gratis; python3, ffmpeg; Ollama local opcional | Se instalan solo las 6 skills del plugin core; `craft`/`dev` excluidos. El README dice “no network calls” pero `cine.py` puede llamar a Ollama local si se configura |
| [LottieFiles/motion-design-skill](https://github.com/LottieFiles/motion-design-skill) | `d77a9fc` | optional | MIT © LottieFiles | gratis; solo texto | Renombrada a `ui-motion-principles`; animación de UI. Su README empuja un MCP con login/UTM |
| [nigo-studio/ai-film-skills](https://github.com/nigo-studio/ai-film-skills) | `d975e61` | optional | MIT © NIGO Studio | gratis; solo texto (Seedance pago aparte) | Se instala solo `video-prompt-director`; `character-consistency` se omite por colisión |
| [thenecohub/construcao-viral](https://github.com/thenecohub/construcao-viral) | `d6454c4` | optional | MIT © 2026 TheNecoHub | imágenes gratis; 4 clips consumen créditos de Google Flow; Claude Desktop + navegador interno; Python/Kokoro | Timelapse de construcción 9:16 en portugués con CTA promocional; probar con modo teste. Ver [docs/construcao-viral.md](construcao-viral.md) |
| [EL4CTEO/blender-skills](https://github.com/EL4CTEO/blender-skills) | `164b01d` | optional | MIT © 2026 EL4CTEO | gratis; Blender 4.2+ (probado 5.0.1) + Python 3.9+ | Se instalan 9 skills `blender-*` headless (herramientas `run_in_blender.py`). Escrito para Blender 5.2/5.3; probar `--which`/`env_report` en tu versión. Ver [docs/blender-and-3d.md](blender-and-3d.md) |
| [mvanhorn/last30days-skill](https://github.com/mvanhorn/last30days-skill) | `736e2ea` | optional | MIT © Matt Van Horn | gratis con claves para la mayoría de fuentes; Python ≥3.12; ~46 MB | Opt-in. Lee cookies de X con consentimiento, puede autoinstalar `npx`/`brew`, su hook escribe en `~/Documents` |
| [ScrapeCreators/social-media-research-skills](https://github.com/ScrapeCreators/social-media-research-skills) | `20905ed` | paid | MIT © ScrapeCreators | **pago**: `SCRAPECREATORS_API_KEY` con créditos + red | No se instala salvo `--group paid`/`all` o `--only` |

## Skills curadas (propias, en `curated/`)

| Skill | Grupo | Descripción |
|-------|-------|-------------|
| `motion-design-render` | core | Pipeline local 0 USD: HTML determinista con `window.seek(t)`, captura con Playwright/Chromium, encode con ffmpeg, probes y mux de audio. Incluye `scripts/render.py`. Derivada de `claude-motion-design` (MIT) y principios de `motion-design-skill` (MIT). |
| `construction-timelapse` | optional | Timelapse de construcción viral a partir de una foto 9:16: prompts de etapas en orden inverso, QA de continuidad/luz, prompts de clips con frames inicio/fin, portada, `scripts/slowmo.py` portable y tips de packaging (hook, subtítulos, CTA, loudness, disclosure). Adaptada de `thenecohub/construcao-viral` (MIT). |
| `blender-headless` | optional | Video 3D local 0 USD: `scene.py` con `bpy` → `blender -b --factory-startup` → frames PNG → ffmpeg MP4. Incluye `scripts/blender_render.py`, contrato de escena, QA y prompt pack. Probada con Blender 5.0.1. El ejemplo `examples/blender-first-video/scene.py` va bajo GPL-3.0-or-later (usa `bpy`); el wrapper es MIT. Ver [docs/blender-and-3d.md](blender-and-3d.md). |

### Por qué `claude-motion-design` no se instala directo

El `SKILL.md` upstream trae buen contenido (señales deterministas, springs, QA), pero también:

- Rutas locales de Howseen (`~/Desktop/Howseen AI/howseen-video/`), carpetas de proyecto ausentes (`launch20/`, `frame/`, `reel2/`, `INDEX.md`) y modo “remake” con riesgo de copiar videos de terceros.
- `scripts/mcp21_client.py` con credenciales en `~/.config/21st.key` y flujos de pip sin pin.
- Referencias a archivos que no vienen en el repo.

Por eso se reescribió un skill limpio y portable (`motion-design-render`) que conserva lo valioso y elimina rutas, credenciales y dependencias frágiles.

### Sobre `thenecohub/construcao-viral`

El upstream es MIT y trae un pipeline muy completo, pero está atado al app de
Claude Desktop (navegador interno, herramientas `device_*`, `SendUserFile`),
al portugués fijo, a Google Flow y a un CTA promocional propio. Se sumó:

- la skill curada `construction-timelapse` (agnóstica de modelo/idioma, con los
  prompts, QA, `slowmo.py` y tips de packaging);
- el repo upstream pinneado como `optional` para quien use Claude Desktop + Flow.

Análisis y detalles en [docs/construcao-viral.md](construcao-viral.md).

### Sobre Blender y alternativas 3D

Se evaluaron Blender headless, MCPs de Blender y motores 3D en Rust. Quedó:

- La skill curada `blender-headless` (wrapper + ejemplo + QA, probada con
  Blender 5.0.1: 72 frames 640×360 en ~2 min y MP4 H.264 válido).
- El upstream `EL4CTEO/blender-skills` (MIT, 9 skills headless) como
  `optional`; sus herramientas se descubren como hermanas `blender-*`, por eso
  se instalan juntas y sin renombrar.
- `voyager-so/physika` (MIT/Apache-2.0 + add-on GPL) como `optional`: física y
  destrucción (fractura, debris, humo) con skill upstream `physika`, modo
  standalone sin Blender y export a USD. Ver [docs/physics-and-destruction.md](physics-and-destruction.md).
- `anomalyco/baku` (GPL-3.0-or-later) **instalado como binario externo** (no
  vendorizado): daemon headless con Blender 5.3 in-process, CLI `ba` y skill GPL
  enlazada a la carpeta del agente. Release firmado (ed25519 + SHA256) v0.7.5;
  test `tests/test-baku.sh`. Ver [docs/blender-and-3d.md](blender-and-3d.md) #5.
- Documentados como opciones no instaladas: `EL4CTEO/rust-blender-mcp`
  (Apache-2.0, MCP headless en Rust, proyecto joven), `arjun988/blender-skills`
  (solo patrones; requiere MCP/GUI), `wrong-nebula/sculta` (GPL, solo props/stills
  sin video) y `ahujasid/mcp-for-blender` (GPL, solo Blender GUI, telemetría por
  defecto).

Detalle, SHAs y límites en [docs/blender-and-3d.md](blender-and-3d.md).

## Skills instaladas por grupo

### core (12)

- `motion-design-render` — curada
- `cinematic-video-master` — `tianlaiyinge/cinematic-video-master` (raíz)
- `assembly-and-delivery` — concat/export con ffmpeg
- `character-consistency` — registro de assets y consistencia
- `cinematic-direction` — cámara, luz y color
- `dialogue-and-audio` — VO, subtítulos, mezcla
- `editing-existing-footage` — edit plans y repurposing
- `model-adapters` — Muse/Veo/Sora/Kling/Runway/etc.
- `muse-google-veo-web` — flujo Veo vía Google Flow (requiere plan Google AI Pro)
- `story-and-shots` — beats, storyboard, gates
- `video-prompt-craft` — gramática de prompts y negativos
- `video-qa` — QA por frames; `contact_sheet.py`, `identity_score.py`

### optional (23)

- `cinewright`, `cinewright-analyze`, `cinewright-continuity`, `cinewright-genvideo`, `cinewright-qc`, `cinewright-shots`
- `ui-motion-principles` — LottieFiles `motion-design`, renombrada
- `video-prompt-director` — de `ai-film-skills`
- `cinematic-video-remotion` — pipeline Remotion
- `last30days` — investigación social/multi-fuente opt-in
- `construction-timelapse` — curada; prompts, QA, slow-motion y tips de video viral
- `construcao-viral`, `construcao-viral-finalizar` — upstream de TheNecoHub; requieren app Claude Desktop con navegador interno y cuenta de Google Flow; incluyen CTA promocional
- `blender-headless` — curada; video 3D local con Blender headless + ffmpeg (requiere Blender 4.2+)
- `blender-core`, `blender-scene-setup`, `blender-camera-framing`, `blender-lighting-lookdev`, `blender-rendering`, `blender-compositing`, `blender-video-editing`, `blender-asset-qa`, `blender-export-pipelines` — upstream de EL4CTEO; instalar juntas (el runner descubre hermanas `blender-*`); escrito para Blender 5.2/5.3

### paid (13)

Todas de `ScrapeCreators/social-media-research-skills` y requieren `SCRAPECREATORS_API_KEY` paga:

`ad-library-teardown`, `audience-research`, `comment-mining`, `competitor-social-research`, `content-repurposing`, `creator-profile-teardown`, `influencer-prospecting`, `outlier-post-finder`, `product-demand-research`, `scrapecreators-api`, `social-listening-brief`, `transcript-intelligence`, `trend-discovery`.

## Colisiones y exclusiones

- **`motion-design`**: existía en LottieFiles y en `claude-motion-design`. Se resuelve instalando LottieFiles como `ui-motion-principles` y usando la skill curada `motion-design-render` para el flujo de render.
- **`character-consistency`**: existía en `universal-video-skills` y `ai-film-skills`. Se conserva la de `universal-video-skills`; la de `ai-film-skills` no se instala.
- **`nuwa-skill`**: excluido. Son ~42 MB, casi todo material promocional, fuera del alcance de producción de video. Se quitó del manifiesto.
- **Código Remotion en `cinematic-video-remotion`**: el skill es MIT, pero el render usa Remotion, gratis para individuos/equipos chicos y con licencia comercial para empresas grandes. Revisala antes de uso comercial.
- **Dependencias de terceros**: ningún repo se ejecuta automáticamente al instalar; solo se copian archivos. Revisá cada skill antes de correr sus scripts, especialmente `last30days` (cookies, instalaciones automáticas) y `cinematic-video-remotion` (`setup.sh` baja fuentes sin checksum).
- **Blender**: el binario es GPL (código GPL-2.0-or-later; binarios oficiales GPL-3.0-or-later) y no se distribuye en este repo; se invoca por subprocess. El `scene.py` de ejemplo usa `bpy` y va bajo GPL-3.0-or-later; el wrapper es MIT. `mcp-for-blender` no se instala (requiere Blender GUI, telemetría por defecto y APIs pagas). `EL4CTEO/rust-blender-mcp` requiere activar red para assets y su proyecto es reciente (dic 2026): usar `--exec guarded`/`--read-only` y no exponer el bridge TCP.
- **`blender-agent-skills`**: las 9 skills instaladas dependen entre sí por nombre (`run_in_blender.py` busca `blender-*/scripts/*.py` hermanas). Si instalás solo `blender-core` con `--only`, `--list` no verá herramientas; instalá el conjunto o ejecutá los scripts por ruta directa.
