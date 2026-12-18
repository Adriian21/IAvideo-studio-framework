# Muse Video Studio Framework

Framework modular de skills para producción de video, con un camino **100% gratis y local** para crear tu primer video sin gastar un centavo: HTML determinista → Playwright/Chromium → ffmpeg.

**Repo:** https://github.com/Adriian21/muse-video-studio-framework

- Sin copias parciales ni stubs: este repo contiene un **manifiesto pinneado por SHA**, un **instalador real**, **skills curadas propias** (`motion-design-render`, `construction-timelapse`, `blender-headless`) y documentación.
- Cada repo upstream se clona en un commit fijo y verificado (no se sigue `main` a ciegas).
- Las skills se copian a la carpeta de tu agente (OpenCode o Claude Code) con marcador de propiedad para no pisar skills ajenas.

## Instalación

No uses `curl | bash`. Cloná o descargá el repo, revisalo y ejecutalo localmente:

```bash
git clone https://github.com/Adriian21/muse-video-studio-framework.git
cd muse-video-studio-framework
bash scripts/doctor.sh          # opcional: chequea dependencias
bash scripts/install.sh --dry-run
bash scripts/install.sh --agent opencode   # o: --agent claude | --agent none
```

Opciones principales de `scripts/install.sh`:

| Opción | Qué hace |
|--------|----------|
| `--dir DIR` | Carpeta base (default `${XDG_DATA_HOME:-$HOME/.local/share}/muse-framework`) |
| `--agent opencode\|claude\|auto\|none` | Dónde copiar las skills (default `auto`) |
| `--agent-dir DIR` | Copia las skills directo a `DIR` (ignora `--agent`) |
| `--group core\|optional\|paid\|all` | Grupo de skills; default `core`; acepta coma y repetición |
| `--only NOMBRES` | Instala solo repos/skills indicados (coma); ignora `--group` |
| `--manifest-dir DIR` | Manifiesto alternativo (tests/desarrollo) |
| `--force` | Sobrescribe skills del agente no gestionadas por el framework |
| `--dry-run` | Muestra el plan sin crear ni modificar nada |
| `--uninstall` | Quita del agente las skills gestionadas por este instalador |
| `--help` | Ayuda |

Para actualizar, volvé a correr el mismo comando: los repos se sincronizan al SHA del manifiesto y las skills se reinstalan.

`setup-muse-framework.sh` (raíz) sigue existiendo como envoltorio de compatibilidad que llama a `scripts/install.sh`; no funciona si lo descargás suelto.

## Grupos de skills

| Grupo | Cantidad | Qué incluye |
|-------|----------|-------------|
| `core` (default) | 12 | `motion-design-render` (curado), `cinematic-video-master`, pack `universal-video-skills` (10 skills) |
| `optional` | 23 | `cinewright` (6 skills core), `ui-motion-principles` (LottieFiles renombrada), `video-prompt-director`, `cinematic-video-remotion`, `last30days`, `construction-timelapse` (curada), `construcao-viral` + `construcao-viral-finalizar` (upstream), `blender-headless` (curada) y 9 skills `blender-*` de `EL4CTEO/blender-skills` |
| `paid` | 13 | `social-media-research-skills` (requiere API key paga de ScrapeCreators) |

Catálogo completo, SHAs, licencias y exclusiones en [docs/skills-catalog.md](docs/skills-catalog.md).

## Primer video gratis (0 USD)

Requisitos: Python 3.9+, Playwright + Chromium, y `ffmpeg` (o `imageio-ffmpeg`).

```bash
python3 -m venv .venv && . .venv/bin/activate
pip install playwright
playwright install chromium

python curated/motion-design-render/scripts/render.py examples/first-video/film.html \
  --probe 0,0.5,1.0,1.9 --probe-out /tmp/probe
python curated/motion-design-render/scripts/render.py examples/first-video/film.html \
  --out /tmp/first-video.mp4 --width 960 --height 540 --fps 30
```

Guía completa paso a paso (incluido cómo usar las skills de guion, prompts y QA sin pagar APIs): [docs/pipeline-0-usd.md](docs/pipeline-0-usd.md).

## Video 3D local con Blender (0 USD, opcional)

Si querés profundidad real (títulos 3D, turntables, logo reveals, loops), instalá Blender 4.2+ y usá la skill curada `blender-headless` (`--group optional`). Probado con Blender 5.0.1 en Linux:

```bash
sudo apt-get install -y blender   # o tarball oficial de download.blender.org/release/
bash scripts/install.sh --group optional
python curated/blender-headless/scripts/blender_render.py \
  examples/blender-first-video/scene.py \
  --out /tmp/blender-first.mp4 --width 640 --height 360 --duration 3 --fps 24
```

El wrapper ejecuta `blender -b --factory-startup` (sin GUI), renderiza frames PNG y los encodea con ffmpeg. El `scene.py` de ejemplo importa `bpy` y va bajo GPL-3.0-or-later; el wrapper es MIT y llama a Blender como proceso externo. Para física y destrucción (fractura, debris, humo) está `physika` (skill `optional`, standalone sin Blender + add-on GPL, export USD) en [docs/physics-and-destruction.md](docs/physics-and-destruction.md). Detalle, alternativas (`EL4CTEO/blender-skills`, `baku` instalado como binario externo GPL, `rust-blender-mcp`, `sculta`, `vello_cpu` para 2D en Rust) y límites honestos en [docs/blender-and-3d.md](docs/blender-and-3d.md) y [docs/rust-renderers.md](docs/rust-renderers.md).

## Modelos y esfuerzos

Fecha de verificación: 2026-12-17. Detalle en [docs/models.md](docs/models.md).

- **Claude Code CLI con tu suscripción**: `claude --model opus --effort high` / `sonnet` / `haiku` (no usa API key de pago si estás logueado con tu cuenta).
- **OpenCode/OpenRouter gratis (chat)**: `opencode/deepseek-v4.1-flash-free`, `openrouter/z-ai/glm-5.3:free`, `opencode/nemotron-3.5-super-vl-free` (este último requiere activar el opt-in de privacidad).
- **OpenCode/OpenRouter pagos**: los IDs `openrouter/anthropic/...` se facturan en OpenRouter; con límite $0 fallan.
- **Generación AI de video/imagen**: no es gratis de forma confiable; en esta máquina los modelos de media de OpenCode/OpenRouter fallan por saldo/límite. El pipeline 0 USD es render local por código + LLMs de chat gratis.

Verificá los IDs de chat con:

```bash
bash scripts/verify-models.sh
```

## Documentación

- [SETUP.md](SETUP.md) — instalación y uso con agentes
- [docs/pipeline-0-usd.md](docs/pipeline-0-usd.md) — flujo completo gratis con render local probado
- [docs/models.md](docs/models.md) — modelos, IDs y esfuerzos verificados
- [docs/skills-catalog.md](docs/skills-catalog.md) — catálogo de skills, SHAs, licencias y avisos
- [docs/construcao-viral.md](docs/construcao-viral.md) — análisis de `thenecohub/construcao-viral`: prompts, QA, slow-motion y tips virales que integramos
- [docs/blender-and-3d.md](docs/blender-and-3d.md) — Blender headless, `EL4CTEO/blender-skills`, `baku` (instalado), `sculta`, `motionbricks`, `claude-code-templates` y límites
- [docs/physics-and-destruction.md](docs/physics-and-destruction.md) — `physika`: física y destrucción standalone + add-on Blender
- [docs/video-prompt-guides.md](docs/video-prompt-guides.md) — guía de prompts HappyWan (Alibaba) y portabilidad
- [docs/rust-renderers.md](docs/rust-renderers.md) — alternativas Rust headless (`vello_cpu`, `resvg`, descartes y por qué)
- [docs/troubleshooting.md](docs/troubleshooting.md) — problemas comunes y soluciones
- [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) — atribuciones MIT de los repos upstream
- [CHANGELOG.md](CHANGELOG.md) — cambios del refactor

## Tests

```bash
bash scripts/check-manifest.sh
bash tests/test-install.sh     # offline, repos git locales
bash tests/test-models.sh      # offline, opencode falso
bash tests/test-slowmo.sh      # requiere ffmpeg/ffprobe
RENDER_PYTHON=python3 REQUIRE_RENDER=1 bash tests/test-render.sh   # requiere playwright + ffmpeg
REQUIRE_BLENDER=1 bash tests/test-blender.sh   # requiere blender 4.2+ y ffmpeg
REQUIRE_PHYSIKA=1 bash tests/test-physika.sh   # requiere uv + red (physika[usd])
REQUIRE_BAKU=1 bash tests/test-baku.sh         # requiere el binario ba (release Baku)
```

## Licencia

MIT. Ver [LICENSE](LICENSE) y [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Las skills upstream mantienen sus propias licencias MIT; `cinematic-video-remotion` usa Remotion, con licencia comercial para empresas grandes. Blender y Baku son GPL y no se distribuyen ni vendorizan en este repo (se instalan por separado y se invocan como procesos externos); `examples/blender-first-video/scene.py` (usa `bpy`) se distribuye bajo GPL-3.0-or-later, y la skill de Baku se enlaza (symlink) en la carpeta del agente.
