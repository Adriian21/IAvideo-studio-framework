# Third-Party Notices

Muse Video Studio Framework instala skills desde repositorios de terceros
(clonados en los SHA pinneados de `manifest/repos.tsv`, no copiados a este
repo salvo la skill curada `curated/motion-design-render`). Cada repo mantiene
su propia licencia y copyright.

## Upstream repos

| Proyecto | Repo | Licencia | Copyright | SHA pinneado |
|----------|------|----------|-----------|--------------|
| universal-video-skills | https://github.com/svenkatreddy/universal-video-skills | MIT | © 2026 Smarty | `b754ac289af13165f14d9e30a772dcb78050bf3e` |
| cinematic-video-master | https://github.com/tianlaiyinge/cinematic-video-master | MIT | © 2026 Mason Mosen | `00a870af00dc5d2138cb676df7ddba048db15b07` |
| cinematic-video-skill | https://github.com/mylxsw/cinematic-video-skill | MIT | © 2026 mylxsw | `0fbcccc997f594352dfca1c82cafd389667a264a` |
| cinewright | https://github.com/m4bwav/cinewright | MIT | © 2026 Mark Rogers | `0113660fe35383c68642e8efc8298fd5ab7f4b26` |
| claude-motion-design | https://github.com/howseen-ai/claude-motion-design | MIT | © 2026 Howseen AI (Raphaël Aubry) | `3d90d349ef3fdde9b7e89de4df4a2159c9e8697f` |
| motion-design-skill | https://github.com/LottieFiles/motion-design-skill | MIT | © 2025 LottieFiles | `d77a9fc8cb371cab1ba5420df5bfd232cd14c9bb` |
| ai-film-skills | https://github.com/nigo-studio/ai-film-skills | MIT | © 2026 NIGO Studio | `d975e617e46377673dc7161a9acda2834854e7c6` |
| last30days-skill | https://github.com/mvanhorn/last30days-skill | MIT | © 2026 Matt Van Horn | `736e2ea715d52645f14542f448980166d49d5a05` |
| social-media-research-skills | https://github.com/ScrapeCreators/social-media-research-skills | MIT | © 2026 ScrapeCreators | `20905eda7cf7f77c806479e74f0cc7f98be41258` |
| construcao-viral | https://github.com/thenecohub/construcao-viral | MIT | © 2026 TheNecoHub | `d6454c414503af6b2621079699e83085ded2e73a` |

`alchaincyf/nuwa-skill` (MIT, © 2026 Huashu) fue evaluado y excluido del
framework; no se instala ni se distribuye.

## Contenido derivado en este repo

`curated/motion-design-render/` es una reescritura limpia y portable inspirada
en:

- **claude-motion-design** (MIT, © 2026 Howseen AI / Raphaël Aubry):
  pipeline HTML `window.seek(t)` → Playwright → ffmpeg, principios de render
  determinista y QA con probes.
- **motion-design-skill** (MIT, © 2025 LottieFiles): principios de animación y
  easing.
- **construcao-viral** (MIT, © 2026 TheNecoHub): prompt de etapas de
  construcción en orden inverso, QA de imágenes, prompt de clips con
  frames inicio/fin, prompt de portada, receta ffmpeg `minterpolate` y tips de
  packaging viral. Ver `curated/construction-timelapse/` y
  `docs/construcao-viral.md`.

Todos conservan su licencia MIT; ver los avisos completos en sus repos.

## Licencias adicionales de dependencias

- **Remotion** (usado opcionalmente por `cinematic-video-remotion`): licencia
  propia; gratis para individuos y equipos pequeños, requiere licencia
  comercial para empresas grandes. Revisar https://www.remotion.dev/license.
- **Playwright** (Apache-2.0) y **Chromium** (BSD-style): usados por
  `motion-design-render/scripts/render.py`.
- **ffmpeg**: depende del build (LGPL/GPL). Se usa como binario externo.
