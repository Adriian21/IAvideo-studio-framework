# Ejemplo: video headless con Rust + vello_cpu (sin UI, sin GPU)

Alternativa liviana 2D/2.5D a Blender: `vello_cpu` rasters en CPU puro y el
binario escribe RGBA crudo al stdin de `ffmpeg`, que encodea H.264. No abre
ventana, no necesita GPU ni navegador.

## Requisitos

- Rust stable (instalado con `rustup`, ~1 GB de toolchain).
- `ffmpeg` con libx264 en `PATH`.

## Correr

```bash
cd examples/rust-vello-cpu
cargo run --release
# -> out.mp4 (1920x1080 @ 30 fps, 30 frames, 1.0 s)
```

Primera compilación en frío en esta máquina: ~55 s (62 crates, binario ~1,7 MB).

## Resultado probado (2026-12-17, Linux x86_64)

| Resolución | Frames | Tiempo total (render + encode) | Salida |
|------------|--------|--------------------------------|--------|
| 640×360 @ 30 | 60 | 0,24 s | H.264, 2,0 s |
| 1920×1080 @ 30 | 30 | 0,69 s | H.264, 1,0 s |

## Límites honestos

- Es un renderer **2D**, no 3D: no reemplaza a Blender para profundidad, luces
  o cámaras 3D. Para 2D con texto/layout/efectos, el pipeline
  `motion-design-render` (HTML → Chromium → ffmpeg) ya cubre más.
- `vello_cpu` 0.5.0 no trae shaping de texto de alto nivel: para tipografía
  hay que sumar `rustybuzz`/`parley` o generar SVG y usar `resvg`.
- El color es premultiplicado; para fondos transparentes hay que
  des-premultiplicar antes de pasar RGBA a ffmpeg.
- La API de `vello` cambia seguido entre versiones; por eso el `Cargo.toml`
  pinea `=0.5.0` y el `Cargo.lock` queda versionado.
- Licencia: el ejemplo es MIT; `vello_cpu` es Apache-2.0 OR MIT.
  Ver `docs/rust-renderers.md`.
