# Changelog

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
