# Ejemplo Physika standalone (sin Blender)

Bake de física/destrucción con [`voyager-so/physika`](https://github.com/voyager-so/physika)
en modo Python puro y exportación a USD. Probado el 2026-12-18 con
`physika==0.2.1`, Python 3.12, Linux x64 (glibc 2.43): 48 frames en ~0,6 s,
23 de 24 piezas rotas, `wall.usdc` de ~103 KB.

## Requisitos

- Linux x64 con glibc ≥ 2.38, macOS Apple Silicon o Windows x64.
- Python ≥ 3.10.
- `uv` (recomendado) o `pip`.
- Blender **no** hace falta para este ejemplo.

## Correr

```bash
uv venv /tmp/physika-venv --python 3.12
uv pip install --python /tmp/physika-venv/bin/python "physika[usd]==0.2.1"
/tmp/physika-venv/bin/python examples/physika-standalone/wall.py \
  --out-dir /tmp/physika-wall
```

Salida esperada (los números de `broken` pueden variar levemente según build):

```json
{"frames": 48, "pieces_requested": 24, "broken": 23, "take": "/tmp/physika-wall/wall.vsim", "usd": "/tmp/physika-wall/wall.usdc"}
```

## Llevarlo a video

1. El `.usdc` se importa en Blender (`File → Import → Universal Scene Description`)
   o se inspecciona con `usdview`.
2. Para renderizar con el wrapper del framework, importá el USD dentro de un
   `scene.py`, armá cámara/luces y renderizá con
   [`curated/blender-headless`](../../curated/blender-headless/SKILL.md).
3. Si preferís el flujo integrado en Blender (fractura + debris + humo + bake),
   instalá el add-on con `uvx physika==0.2.1 install-blender` y seguí
   [`docs/physics-and-destruction.md`](../../docs/physics-and-destruction.md).

## Límites

- Solo cuerpos rígidos y destrucción; no fluidos, telas, cuerpos blandos,
  arena, nieve ni barro (el humo es polvo CPU con presets).
- Las fracturas producen caras planas; los chips no empujan a los sólidos.
- El dust tiene tope de 1.048.576 partículas por pluma.
- El motor usa CPU y está en versión 0.2.1 (diciembre 2026): validá tu escena
  antes de prometer un resultado.
- Licencias: motor/CLI/skill MIT o Apache-2.0; add-on de Blender GPL-3.0-or-later.
  Este ejemplo es MIT.
