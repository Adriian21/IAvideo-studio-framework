# Muse Video Studio Framework — Setup

Guía de instalación y uso con OpenCode, Claude Code u otro agente que descubra skills por carpeta.

## 1. Requisitos

- `git` (obligatorio para el instalador)
- `bash` 4+ y `awk`
- Recomendado para render/QA local gratis: `python3` 3.9+, `ffmpeg`, `ffprobe`
- Opcional: `node` 18+ (Remotion), `uv`, `opencode`, `claude`

Chequeo rápido:

```bash
bash scripts/doctor.sh
```

## 2. Instalar

```bash
git clone https://github.com/Adriian21/muse-video-studio-framework.git
cd muse-video-studio-framework
bash scripts/install.sh --dry-run
bash scripts/install.sh --agent opencode
```

El instalador:

1. Verifica que `git` exista antes de crear carpetas.
2. Clona cada repo upstream en el SHA exacto de `manifest/repos.tsv` dentro de `<dir>/skills/<repo>` (clon superficial si el servidor lo permite; si no, fetch completo del SHA).
3. Copia cada skill (según `manifest/skills.tsv`) a `<dir>/installed/<install_as>` sin `.git`.
4. Si hay agente destino, copia cada skill a su carpeta de skills y anota el ID en `.muse-framework-managed` para poder actualizar/desinstalar sin tocar skills ajenas.
5. Si algo falla, continúa con el resto, imprime un resumen y devuelve código de salida ≠ 0.

Carpetas de agente usadas:

| Agente | Carpeta de skills |
|--------|-------------------|
| OpenCode | `${XDG_CONFIG_HOME:-~/.config}/opencode/skills` |
| Claude Code | `~/.claude/skills` |
| `auto` | OpenCode si existe su carpeta de config; si no, Claude si existe `~/.claude`; si no, `none` |

Con `--agent none` las skills quedan solo en `<dir>/installed` (útil para inspeccionar o copiar a mano).

### Grupos

```bash
bash scripts/install.sh --agent opencode                  # core (default): 12 skills gratis
bash scripts/install.sh --agent opencode --group optional # suma las 13 opcionales
bash scripts/install.sh --agent opencode --group all      # incluye las 13 pagas (requieren API key)
bash scripts/install.sh --agent opencode --only motion-design-render
```

`--group` y `--only` se pueden repetir o pasar separados por coma. Al usar `--only` se ignoran los grupos.

### Opciones útiles

- `--dir DIR`: cambia la carpeta base (default `${XDG_DATA_HOME:-$HOME/.local/share}/muse-framework`).
- `--agent-dir DIR`: copia las skills a `DIR` (tests, instalaciones a medida).
- `--force`: sobrescribe una skill del agente que no fue instalada por este framework.
- `--uninstall`: quita de la carpeta del agente solo las skills listadas en `.muse-framework-managed`.
- `--manifest-dir DIR`: usa otro manifiesto (tests).
- `--help`: ayuda completa.

Sin `HOME` definido, pasá `--dir` explícito y `--agent none` o `--agent-dir`.

### Actualizar

Volvé a correr el mismo comando:

```bash
bash scripts/install.sh --agent opencode
```

- Si el repo ya está en el SHA pinneado: no hace red.
- Si el manifiesto cambió de SHA: hace fetch del nuevo SHA y checkout detached.
- Si el clon tiene cambios locales y el SHA no coincide: avisa y no lo destruye.
- Un lock en `<dir>/.install.lock` evita instalaciones concurrentes; si quedó de una corrida interrumpida, borralo manualmente cuando estés seguro de que no hay otro proceso.

### Desinstalar del agente

```bash
bash scripts/install.sh --agent opencode --uninstall
```

No borra los clones de `<dir>/skills` ni la carpeta base; solo las copias gestionadas del agente.

## 3. Usar las skills

Reiniciá tu agente después de instalar. El ID de la skill es el nombre de la carpeta (`install_as`), no el `name` del frontmatter.

- Nombres de skills: `motion-design-render`, `cinematic-video-master`, `story-and-shots`, `video-prompt-craft`, `video-qa`, etc.
- En OpenCode también se puede inspeccionar con `/skills` o pidiendo la skill por nombre.
- Ejemplo de pedido: “Usá `story-and-shots` y `video-prompt-craft` para armar el storyboard de un spot de 15 s y después renderizalo con `motion-design-render`”.

Para generar prompts de video AI en inglés, usá `video-prompt-craft` / `video-prompt-director` / `model-adapters` según el modelo destino.

## 4. Renombres y colisiones (importante)

Dos upstream traían skills con el mismo nombre. El manifiesto resuelve:

| Upstream | Nombre original | Instalado como | Motivo |
|----------|-----------------|----------------|--------|
| LottieFiles/motion-design-skill | `motion-design` | `ui-motion-principles` | Colisionaba con `claude-motion-design`; además son principios de animación de UI |
| ai-film-skills | `character-consistency` | *(no se instala)* | Ya existe `character-consistency` de `universal-video-skills` |
| howseen-ai/claude-motion-design | `motion-design` | `motion-design-render` (curado) | Se reescribió limpio y portable; ver catálogo |

## 5. Pipeline gratis

Seguí [docs/pipeline-0-usd.md](docs/pipeline-0-usd.md): storyboard con skills de texto (LLM gratis), render local con `motion-design-render`, QA con `ffprobe`/`video-qa`. No requiere API keys ni saldo.

## 6. Estructura del repo

```
.
├── README.md
├── SETUP.md
├── LICENSE / THIRD_PARTY_NOTICES.md / CHANGELOG.md
├── manifest/
│   ├── repos.tsv            # repo, URL, SHA, grupo, licencia, costo, deps, notas
│   ├── skills.tsv           # repo, subpath, install_as, grupo, notas
│   └── models.txt           # IDs de chat verificados
├── curated/
│   └── motion-design-render/  # skill propia: render.py + SKILL.md
├── scripts/
│   ├── install.sh
│   ├── doctor.sh
│   ├── verify-models.sh
│   └── check-manifest.sh
├── examples/first-video/    # film.html + render reproducible 0 USD
├── docs/
├── tests/
└── .github/workflows/ci.yml
```

Las copias completas de `cinematic-video-master`, `motion-design-skill` y `social-media-research-skills` que antes estaban commiteadas se eliminaron: ahora se instalan desde sus upstream pinneados, así no hay stubs desactualizados.
