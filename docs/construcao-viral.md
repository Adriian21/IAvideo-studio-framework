# Análisis de `thenecohub/construcao-viral`

Repo analizado: https://github.com/thenecohub/construcao-viral
SHA pinneado: `d6454c414503af6b2621079699e83085ded2e73a` (2026-12-07)
Licencia: MIT (© 2026 TheNecoHub)

## Qué es

Dos skills para el app de Claude en escritorio que convierten una foto 9:16
de un inmueble terminado en un **timelapse de construcción** de más de 60 s
para TikTok/Reels/Shorts:

1. `construcao-viral`: abre Google Flow en el navegador interno del app,
   genera 4 imágenes de etapas **en orden inverso** (04→01) a partir de la foto
   final (Etapa 05), las revisa, genera una portada y, tras un “ok”, autoriza
   4 clips de 8 s con inicio/fin (Frames).
2. `construcao-viral-finalizar`: descarga los clips en 720p, los desacelera a
   15 s con `ffmpeg` (`minterpolate`), escribe un guion nuevo, genera narración
   local en portugués con Kokoro (`pm_santa`), y monta el video final con
   `recursos/montar.py` (hook, subtítulos, CTA con flecha, zoom lento, música).

## Qué sumamos a nuestro repo

### 1. Skill curada: `construction-timelapse` (grupo `optional`)

En [`curated/construction-timelapse/`](../curated/construction-timelapse/SKILL.md),
adaptada para ser agnóstica de modelo y de idioma:

- **Prompts reutilizables** (en inglés):
  - generación de las 4 etapas en orden inverso con referencias encadenadas,
    cámara/luz/entorno bloqueados y descripciones por etapa;
  - verificación de las 5 imágenes (escenario fijo, luz igual, continuidad,
    operarios) con prompt de regeneración y estrategia de hasta 4 intentos;
  - prompt de clips con frames de inicio/fin y líneas `[ACTION]` por clip;
  - prompt de portada (golden hour + texto + flecha) con fallback sin texto.
- **Script portable** `scripts/slowmo.py`: calcula el factor con la duración
  real de `ffprobe` y desacelera con `minterpolate` + escalado opcional,
  escribiendo a un parcial y validando la salida.
- **Tips de packaging viral**: hook 0–3 s, subtítulos de máximo 2 palabras,
  CTA con flecha en los últimos 3–4 s, zoom continuo 1.0→1.25x, efecto de
  apertura solo en los primeros 0.6 s, narración ~2.9 palabras/s (41–43
  palabras por línea de ~14 s), voz ~-16 LUFS y música ~-30 LUFS con fade-out
  de 2.5 s, guion distinto por video con historial, declarar contenido
  generado por IA y usar música con licencia.
- **Troubleshooting**: casa que aparece de golpe, clip casi estático, clip que
  se oscurece, operarios deformes, clip embolado, efecto cera al desacelerar
  (generar clips de 10 s ⇒ factor 1.5x), demora de `minterpolate`, texto mal
  renderizado en la portada.

### 2. Upstream pinneado en el manifiesto (grupo `optional`)

Agregamos `thenecohub/construcao-viral` a `manifest/repos.tsv` con sus dos
skills (`construcao-viral` y `construcao-viral-finalizar`) para quien use
Claude Desktop + Google Flow. Se instala solo con `--group optional` o
`--group all`.

## Qué NO tomamos y por qué

- **Dependencia del navegador interno de Claude Desktop**
  (`mcp__remote-devices__Claude_Browser__*`, `device_*`, `SendUserFile`): no
  existe en OpenCode ni en otros agentes; por eso el flujo útil quedó curado
  como prompts/tips agnósticos y el upstream quedó opt-in.
- **Automatización de gasto de créditos y tareas agendadas**: el upstream
  autoriza gastar créditos de Google Flow y agenda reintentos; preferimos que
  el gasto sea siempre una decisión explícita del usuario.
- **CTA promocional fijo** (X y comunidad de WhatsApp al final de cada
  reporte): no corresponde en un framework propio.
- **Portugués fijo / hook "Você compraria ESSA CASA?"**: el guion y el hook
  del skill curado son configurables por idioma y proyecto.
- **`montar.py` vendorizado**: el script upstream funciona, pero está atado a
  portugués, 4 clips exactos, rutas `/tmp/montar`, `/tmp/tts`, fuente Poppins
  y descarga modelos/pip sin pin. Se dejó en el upstream opt-in; el skill
  curado documenta las recetas y el script portable de slow-motion.

## Cuidados / honestidad

- El video muestra una construcción que **no ocurrió**: hay que marcarlo como
  contenido generado por IA en la plataforma y no inventar precio/metros/ubicación.
- Las imágenes suelen ser gratis en Flow; los 4 clips consumen créditos (en
  plan gratuito suele alcanzar para ~1 video por día). Verificar modelos y
  costos en la UI antes de generar.
- La interfaz de Google Flow cambia seguido y los modelos tienen fecha de
  salida; revisar el catálogo vigente.
- La música debe tener licencia para redes sociales.
