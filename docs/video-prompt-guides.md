# Guía de prompts de HappyWan (Alibaba Cloud Model Studio)

Resumen práctico de la *HappyWan Video Generation Prompt Guide* de Alibaba
Cloud Model Studio (última actualización: 2026-12-11), relevada el 2026-12-18:

<https://www.alibabacloud.com/help/en/model-studio/happywan-video-generation-prompt-guide>

No es un repo ni una skill instalable: es documentación oficial de prompts para
la familia HappyWan/HappyHorse. La API/modelo es paga y no se integra al
pipeline 0 USD, pero la estructura de prompts es portable a otros modelos de
video (con límites distintos).

## Capacidades que declara la guía

- Hasta **45 segundos** de video en una pasada.
- Hasta **70 assets de referencia** combinados: 50 imágenes, 10 videos y
  10 audios.
- Estilos realistas o estilizados y decenas de idiomas/dialectos.
- Prompts de hasta **25.000 caracteres**.
- Tareas: texto→video; imagen→video (primer frame, último frame, ambos);
  referencia→video (sujeto, movimiento, estilo, audio, clay render, grilla de
  tomas, storyboard, combinada); edición de video (por prompt, con referencias,
  de audio); extensión y puente entre clips.

## Fórmulas

**Básica**

```
Prompt = Sujeto + Escena + Acción o evento + Assets de referencia (opcional)
```

**Avanzada** (para multi-toma o varias referencias)

```
Prompt = Overview + Reference mapping + Overall setup + Shots
```

- **Overview**: tipo de video, evento central y tono en una oración.
- **Reference mapping**: qué asset representa cada objeto, qué conservar,
  ajustar o ignorar y en qué tomas aplica.
- **Overall setup** = Escena + Sujeto + Estética + Controles globales
  (música, audio, cámara, exclusiones y continuidad entre tomas).
- **Shots** = Sujeto + Acción/evento + Cámara + Sonido; podés usar números de
  toma o timestamps con precisión de 0,1 s (por ejemplo `0:00–0:10`).

## Referencias

- Numerá por tipo en orden de subida: `@Image1`, `@Video1`, `@Audio1` (también
  acepta `@图1`, `@图片1`, `@视频1`, `@音频1`). No inventes nombres.
- Decí explícitamente el rol: “usá `@Image1` para la cara y el peinado, no la
  ropa”; “usá el movimiento de cámara de `@Video1` de 2–5 s, no el sujeto”;
  “usá `@Audio1` solo para el timbre de voz, no el diálogo”.
- Imagen → apariencia, vestuario, poses, escena, composición y estilo.
- Video → acciones, expresiones, bloqueo, cámara, ritmo de edición,
  transiciones, diálogo, SFX, ambiente y música.
- Audio → timbre, entrega, diálogo, música, SFX y ambiente.

## Storyboard, continuidad y sonido

- Por toma: tamaño/ángulo de plano, posición de cámara, visual, acción,
  diálogo exacto, SFX y ambiente.
- Revisá entre tomas: estado de personajes, posición, mirada, dueño de props,
  escenario y luz; si algo cambia, explicá cómo.
- Escribí el diálogo textual y quién lo dice. Para música: estilo, mood y
  cuándo entra o se desvanece.
- Dejá tiempo suficiente por segmento: poco contenido da espacio a improvisar;
  demasiado comprime acciones o corta diálogo.

## Negativos y exclusiones

La guía pide decir qué excluir y qué conservar, por ejemplo:

```text
No subtitles. No BGM. No cuts. No camera movement. No watermarks.
No dialogue. Keep the rain and footsteps.
```

## Skills oficiales de la guía (opt-in)

La página ofrece dos skills instalables con `npx`:

```bash
npx --yes skills@latest add "https://www.happywan.com" --skill happywan-pe-en --yes
npx --yes skills@latest add "https://www.happywan.com" --skill happywan-clay-render-en --yes
```

- `happywan-pe-en`: mejora un brief o borrador de prompt.
- `happywan-clay-render-en`: planifica layout, movimiento y cámara para un
  video de clay render.

**No las instalamos por defecto**: `npx` ejecuta/descarga código remoto y
dependen de un servicio pago. Si querés usarlas, revisá el paquete y fijá
versión. Los principios de esta guía sirven igual para `video-prompt-craft`,
`video-prompt-director` y `story-and-shots` del framework.

## Límites honestos

- Las capacidades de 45 s / 70 referencias aplican solo a HappyWan; no las
  prometas en otros modelos.
- La guía incluye ejemplos y assets de Alibaba; este documento resume la
  estructura sin copiar los ejemplos largos. El texto original es de Alibaba
  Cloud y tiene su propio copyright.
- No probamos la API ni las skills oficiales: no hay saldo/cuenta gratuita
  verificada en esta máquina.
