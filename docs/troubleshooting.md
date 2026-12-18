# Troubleshooting

## Instalación

### `ERROR: HOME no está definido; pasá --dir explícito`
El instalador no inventa rutas sin `HOME`. Pasá `--dir /ruta/base` y `--agent none` (o `--agent-dir /ruta/skills`).

### `ERROR: git es requerido y no está en PATH`
Instalá `git` y volvé a correr. El instalador hace preflight antes de crear cualquier carpeta, así que no deja basura a medias.

### `Hay otra instalación en curso (o quedó un lock viejo...)`
Existe `<dir>/.install.lock`. Si no hay otro proceso corriendo, borrá ese directorio y reintentá. El lock se libera solo al terminar, incluso si la instalación falla.

### `No se pudo clonar <repo> en el SHA <sha>`
- Revisá conectividad al repo (o que el `file://` del manifiesto de test exista).
- El SHA pinneado puede haber desaparecido si el upstream reescribió historia; actualizá `manifest/repos.tsv` a un SHA existente.
- Si el servidor no permite fetch por SHA, el instalador intenta un fetch completo como fallback; si aun así falla, devuelve error y sigue con el resto.

### `tiene cambios locales y HEAD no coincide con el SHA pinneado; se omite`
Protección para no destruir trabajo local en `<dir>/skills/<repo>`. Revisá el clon, commiteá/guardá lo que quieras o borralo para que se vuelva a clonar.

### `ya existe en ... y no fue instalada por este framework; se omite`
Hay una skill con el mismo ID en tu carpeta de agente que no figura en `.muse-framework-managed`. Si querés reemplazarla, usá `--force`; si no, renombrá o mové la tuya.

### `La skill ... contiene symlinks; se rechaza por seguridad`
El instalador no copia trees con symlinks. Ocurre solo si un upstream los agrega; revisá el repo antes de forzar nada.

### `No hay skills seleccionadas para grupos ...`
Revisá los nombres de `--group` (`core`, `optional`, `paid`, `all`) o de `--only` (repos o `install_as` exactos, por ejemplo `motion-design-render` o `universal-video-skills`).

### Skill instalada pero el agente no la ve
- Reiniciá el agente después de instalar.
- Confirmá la carpeta: OpenCode `${XDG_CONFIG_HOME:-~/.config}/opencode/skills`, Claude `~/.claude/skills`.
- El ID de la skill es el nombre de la carpeta (`install_as`), no el `name` del frontmatter.
- Verificá que exista `<carpeta>/<id>/SKILL.md`.
- Si instalaste con `--agent none`, copiá desde `<dir>/installed`.

### No quiero que el instalador toque mis skills
Usá `--agent none` y copiá a mano, o `--uninstall` para quitar solo las gestionadas por este framework.

## Render local (`render.py`)

### `playwright is not installed`
```bash
python3 -m venv .venv && . .venv/bin/activate
pip install playwright
playwright install chromium
```

### `Executable doesn't exist` / Chromium no encontrado
Corré `playwright install chromium` con el mismo Python que ejecuta `render.py`. En Linux puede faltar `playwright install --with-deps chromium`.

### `ffmpeg not found`
Instalá `ffmpeg` del sistema (`sudo apt install ffmpeg`) o `pip install imageio-ffmpeg`. El renderer usa `imageio-ffmpeg` como fallback si no hay binario del sistema. `ffprobe` viene con el paquete del sistema, no con `imageio-ffmpeg`.

### `page did not set window.ready = true within 120s`
La página no llegó a cargar fuentes/imágenes o tiró un error de JS antes de marcar `window.ready`. Probá abrirla en Chromium, mirá la consola y subí `--ready-timeout` si es una carga lenta.

### `page does not define window.seek(t)`
El HTML debe definir `window.seek = (t) => { ... }` y `window.DURATION`. Ver el contrato en [`curated/motion-design-render/SKILL.md`](../curated/motion-design-render/SKILL.md).

### El video sale negro o con frames raros
- No uses animaciones CSS ni `setTimeout`; todo debe derivarse de `t`.
- Capturá `#stage` con tamaño estable (el renderer usa `#stage` si existe).
- Hacé `--probe` primero y mirá `sheet.png`.

### Frames o MP4 con dimensiones raras
El encode fuerza dimensiones pares (`scale=trunc(iw/2)*2:trunc(ih/2)*2`) porque yuv420p lo requiere.

## Slow-motion (`slowmo.py` de `construction-timelapse`)

### `la entrada ya dura X s (>= objetivo)`
El video ya dura lo pedido o más; el script no acelera ni recorta. Verificá la
duración con `ffprobe` o pasá `--target` mayor.

### `minterpolate` tarda mucho
Es normal: la interpolación por movimiento es pesada (minutos por clip en
CPU). Dejá que termine; no lo reemplaces por `blend` salvo que aceptes
ghosting. Podés correr varios clips en paralelo.

### El resultado dura un poco menos que `--target` (~0.1-0.4 s)
Comportamiento esperado de `minterpolate` con `setpts`: un clip de 8 s a 15 s
sale ~14.8 s, suficiente para un corte de 4 clips + cierre de >60 s.

### Efecto “cera” al desacelerar
Generá los clips de 10 s en vez de 8 s para bajar el factor a ~1.5x.

## Modelos

### `verify-models.sh` marca `[MISSING]`
El catálogo de tu OpenCode/OpenRouter cambió. Corré `opencode models`, actualizá `manifest/models.txt` si corresponde y volvé a verificar. El script devuelve 1 si falta alguno.

### `opencode/nemotron-3.5-super-vl-free` falla
Requiere activar el opt-in de privacidad (entrenamiento con datos) en OpenCode. Sin eso, usá DeepSeek o GLM para texto.

### `Your balance is empty` / `Key limit exceeded ... $0.00 of $0.00`
Los modelos de video/imagen de OpenCode/OpenRouter no son gratis de forma confiable: necesitan saldo o una key con límite. Los IDs `openrouter/anthropic/...` se cobran en OpenRouter; para usar tu suscripción de Claude usá Claude Code CLI (`claude --model opus --effort high`).

### Claude Code CLI dice que el login venció
`claude auth login` o `claude setup-token`.

## Tests

### `tests/test-render.sh` dice `SKIP`
No hay `playwright` en el Python usado. Apuntá al venv correcto:

```bash
RENDER_PYTHON=.venv/bin/python REQUIRE_RENDER=1 bash tests/test-render.sh
```

### `tests/test-install.sh` falla por git
Los tests son offline y crean repos bare con `git`; necesitan `git` y permisos de escritura en `/tmp`.
