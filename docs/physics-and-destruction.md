# Física y destrucción con Physika

Investigación y prueba de [`voyager-so/physika`](https://github.com/voyager-so/physika)
(el 2026-12-18, versión 0.2.1). Physika es un motor de cuerpos rígidos,
fractura y destrucción para Blender y Python standalone, construido sobre Jolt.
No es un generador AI ni un renderer: calcula la simulación y la guarda en un
`.blend` (con add-on) o en un take `.vsim`/USD (standalone).

## Qué quedó integrado

| Pieza | Rol | Estado |
|-------|-----|--------|
| `physika` (skill upstream, repo `optional`) | Skill de agente: `fracture`, `debris`, `smoke`, `bake`, `preview`, CLI `uvx physika` | Pinneada en `manifest/repos.tsv` (SHA `3839fdf5`), instalable con `--group optional` o `--only physika` |
| `examples/physika-standalone/wall.py` | Ejemplo propio (MIT) de simulación standalone sin Blender → `.vsim` + `.usdc` | Probado: 48 frames en ~0,6 s, 23/24 piezas rotas, USD de ~103 KB |
| `tests/test-physika.sh` | Test de humo: instala la wheel pinneada en un venv con `uv`, corre el ejemplo y valida take, USD y resumen | 9 asserts, verde en esta máquina |
| `docs/physics-and-destruction.md` | Este documento | — |

## Por qué se integró

- **Gratis y abierto**: motor/CLI/skill bajo MIT o Apache-2.0 (a elección);
  add-on de Blender GPL-3.0-or-later (lo exige Blender). No requiere GPU, API
  keys ni cuenta.
- **Doble uso**: se puede simular en Python puro (sin Blender) y exportar USD,
  o instalar el add-on y hornear dentro de Blender.
- **Encaja con el pipeline 0 USD**: Physika resuelve la parte que faltaba para
  escenas 3D con impacto (paredes que se rompen, torres, dominó, avalanchas) y
  el resultado se renderiza con Blender headless + ffmpeg.
- **Tiene skill de agente propia** y CLI con errores JSON que indican el fix.

## Instalación y prueba

### Solo Python (sin Blender)

Requiere Linux x64 con glibc ≥ 2.38, macOS Apple Silicon o Windows x64;
Python ≥ 3.10; `numpy`. El extra `usd` agrega OpenUSD para exportar `.usdc`.

```bash
uv venv /tmp/physika-venv --python 3.12
uv pip install --python /tmp/physika-venv/bin/python "physika[usd]==0.2.1"
/tmp/physika-venv/bin/python examples/physika-standalone/wall.py \
  --out-dir /tmp/physika-wall
```

Salida real de la prueba:

```json
{"frames": 48, "pieces_requested": 24, "broken": 23, "take": "/tmp/physika-wall/wall.vsim", "usd": "/tmp/physika-wall/wall.usdc"}
```

### Add-on de Blender

Requiere Blender 4.5+ (probado con **5.0.1** en Linux). El instalador de
Physika escribe en el perfil de Blender; para no tocar tu perfil real podés
aislarlo con `BLENDER_USER_RESOURCES`:

```bash
mkdir -p /tmp/blender-physika-profile
BLENDER_USER_RESOURCES=/tmp/blender-physika-profile \
  uvx physika==0.2.1 install-blender --blender /usr/bin/blender
BLENDER_USER_RESOURCES=/tmp/blender-physika-profile \
  uvx physika==0.2.1 doctor --blender /usr/bin/blender --json
```

Resultado verificado en esta máquina: `installed: true`, `enabled: true`,
`engine_present: true`, `engine_runnable: true`, `ok: true`. También corrimos
un bake `--tiny` de un ejemplo upstream (`tower-split`, 4 frames, 153 cuerpos)
con Blender 5.0.1: exit 0 en 0,13 s. No probamos un render completo con el
add-on; el camino standalone + USD sí está probado de punta a punta.

### Skill de agente

El repo upstream trae `skills/physika/SKILL.md` (MIT/Apache-2.0). Nuestro
instalador la copia como `physika`:

```bash
bash scripts/install.sh --only physika
```

## Flujo con Blender + nuestro render

1. Armá una escena `.blend` con cuerpos rígidos, una pared u objeto a romper.
   Dejá la malla sin rigid body para que Physika use la densidad del material.
2. En un script `bpy`:

   ```python
   import bpy, physika as v
   wall = bpy.data.objects["Wall"]
   v.fracture(wall, material="concrete", count=200, seed=1)
   v.debris(wall)
   v.smoke(wall)
   bpy.ops.wm.save_mainfile()
   report = v.bake()
   bpy.ops.wm.save_mainfile()
   v.preview([1, 24], "stills")
   ```

3. El `.blend` horneado guarda el movimiento en el archivo y los chips/polvo en
   carpetas vecinas (`physika_debris_*`, `physika_dust_*`): movelos juntos.
4. Para el MP4 final, `curated/blender-headless/scripts/blender_render.py`
   espera un `scene.py` que construye y renderiza; no acepta un `.blend`
   directo. Dos opciones honestas:
   - usar `v.preview()` (stills) o el render nativo de Blender sobre el
     `.blend` abierto a mano/script;
   - crear un `scene.py` mínimo que abra el `.blend` horneado y llame a
     `bpy.ops.render.render(animation=True)` con la salida PNG que espera el
     wrapper.

## Límites y advertencias

- **Solo cuerpos rígidos y destrucción**. No hay fluidos, telas, cuerpos
  blandos, arena, nieve ni barro todavía (roadmap upstream).
- Las fracturas producen caras planas; los chips (debris) no empujan a los
  sólidos. El polvo es una primera aproximación (hasta 1.048.576 partículas por
  pluma) y puede requerir ajustar vóxel/duración.
- Todo corre en CPU. Las mallas que se mueven colisionan como piezas convexas;
  huecos menores al ~1 % del tamaño pueden cerrarse.
- El proyecto es **muy nuevo** (creado 2026-12-16, versión 0.2.1): los
  benchmarks son del autor y no los reprodujimos; nuestro test es de humo. Si
  necesitás producción crítica, fijá el SHA y validá tu escena.
- La wheel de PyPI es por plataforma (Linux x64 glibc ≥ 2.38, macOS arm64,
  Windows x64); no hay build para Linux musl ni macOS Intel en 0.2.1.
- El add-on de Blender es GPL-3.0-or-later y no se distribuye en este repo: se
  instala con `uvx physika install-blender` en tu perfil. El motor/CLI/skill
  son MIT o Apache-2.0. El ejemplo `examples/physika-standalone/wall.py` es MIT.
- No uses `uvx physika` sin fijar versión si querés reproducibilidad: en este
  repo el test fija `0.2.1`.
