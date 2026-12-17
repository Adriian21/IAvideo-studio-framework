# Modelos, IDs y esfuerzos

Verificado el **2026-12-17** con `opencode models`. Los catálogos cambian seguido: corré `bash scripts/verify-models.sh` para confirmar que los IDs de `manifest/models.txt` sigan existiendo en tu entorno.

## Dos rutas distintas que no hay que mezclar

### 1. Claude Code CLI (suscripción)

Usa tu sesión de Claude Code (`claude`), no una API key de OpenRouter:

| Tarea | Modelo (CLI) | Esfuerzo |
|-------|--------------|----------|
| Dirección cinematográfica / storyboard | `opus` | `high` o `xhigh` |
| Motion design / guion / prompts | `sonnet` | `high` |
| QA de frames / tareas rápidas | `haiku` o `sonnet` | `low` |

```bash
claude --model opus --effort high
claude --model sonnet --effort high
```

Es “gratis” solo dentro de tu suscripción de Claude Code; el login vence y se renueva con `claude auth login` (o `claude setup-token`).

### 2. OpenCode / OpenRouter

Los IDs `openrouter/anthropic/claude-*` **se cobran en OpenRouter**, no usan tu suscripción de Claude Code. Con una API key de OpenRouter con límite $0 fallan con “Key limit exceeded”.

| Tarea | Modelo gratuito | ID | Esfuerzo |
|-------|-----------------|----|----------|
| Dirección / prompts / research | DeepSeek V4.1 Flash Free | `opencode/deepseek-v4.1-flash-free` | `max` |
| Alternativa gratis | GLM 5.3 Free | `openrouter/z-ai/glm-5.3:free` | `max` |
| QA visual / frames | Nemotron 3.5 Super VL Free | `opencode/nemotron-3.5-super-vl-free` | `low` |

Notas:

- El esfuerzo se pasa como variante en OpenCode: por ejemplo `opencode/deepseek-v4.1-flash-free#max`, `openrouter/z-ai/glm-5.3:free#max` y `opencode/nemotron-3.5-super-vl-free#low`. Variantes observadas: DeepSeek y GLM `low/high/max`; Nemotron `none/minimal/low/medium/high/xhigh`.
- `opencode/nemotron-3.5-super-vl-free` falla hasta que actives el opt-in de privacidad (entrenamiento con datos) en OpenCode. Es un intercambio de privacidad: decidilo vos.
- Los tiers gratis tienen rate limits y disponibilidad variable; sirven para prototipar y para este pipeline local, no para producción pesada garantizada.

## Lo que NO es gratis de forma confiable

- **Video/imagen generativos gratis vía OpenCode/OpenRouter**: en esta máquina `opencode/grok-imagine-video-1.5`, `-lite` y `opencode/grok-imagine-image-2.0` fallan con “Your balance is empty”, e imagen en OpenRouter falla con “Key limit exceeded ... $0.00 of $0.00”.
- Por eso el pipeline 0 USD se basa en **render local por código** (HTML/SVG/Canvas + Playwright + ffmpeg) y en LLMs de chat gratuitos para ideación, guion, prompts y QA. Si tu cuenta tiene créditos o un tier gratuito activo de media, podés sumar clips AI, pero no forma parte de la promesa $0.

## Configurar en OpenCode

En OpenCode seleccioná el modelo con `/models` o pasalo al invocar una sesión (`opencode run -m opencode/deepseek-v4.1-flash-free`). El catálogo real de tu instalación se lista con:

```bash
opencode models
bash scripts/verify-models.sh
```
