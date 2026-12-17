# Muse Video Studio Framework

Framework modular de skills para producción de video AI.

**Repo:** https://github.com/Adriian21/muse-video-studio-framework

## Instalación rápida (recomendada)

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/Adriian21/muse-video-studio-framework/main/setup-muse-framework.sh)
```

O descargá y ejecutá el script localmente.

## Skills incluidos

### Core (del post original)
| Skill | Repo | Descripción |
|-------|------|-------------|
| cinematic-video-master | tianlaiyinge/cinematic-video-master | Dirección cinematográfica + QA por frames |
| motion-design-skill | LottieFiles/motion-design-skill | Disney 12 + motion principles |
| nuwa-skill | alchaincyf/nuwa-skill | Destilación de pensamiento |
| last30days-skill | mvanhorn/last30days-skill | Investigación multi-fuente |
| social-media-research-skills | ScrapeCreators/social-media-research-skills | Investigación social |

### Adicionales (encontrados)
| Skill | Repo | Descripción |
|-------|------|-------------|
| universal-video-skills | svenkatreddy/universal-video-skills | Pack vendor-neutral |
| cinematic-video-skill | mylxsw/cinematic-video-skill | Motion graphics con Remotion |
| claude-motion-design | howseen-ai/claude-motion-design | Motion design en código puro |
| cinewright | m4bwav/cinewright | Continuidad y film craft |
| ai-film-skills | nigo-studio/ai-film-skills | Prompt + character consistency |

## Modelos y esfuerzos recomendados

Con tu cuenta de Claude (tokens) para máxima calidad:

| Tarea | Modelo | Esfuerzo |
|-------|--------|----------|
| Dirección cinematográfica | Claude Opus 5.5 | Alto (`xhigh`) |
| Investigación (last30days) | **DeepSeek V4.1 Flash Free** (OpenCode) | Máximo (`max`) |
| Motion design | Claude Sonnet 5.5 | Medio-Alto (`high`) |
| Nuwa (destilación) | Claude Opus 5.5 | Alto (`xhigh`) |
| QA de frames | Claude Sonnet 5.5 | Bajo-Medio (`low`) |

### Alternativas 100% gratis (OpenCode / OpenRouter)

| Tarea | Modelo gratis | Esfuerzo |
|-------|---------------|----------|
| Dirección / Nuwa | GLM 5.3 Free — OpenRouter | Máximo (`max`) |
| Investigación (last30days) | DeepSeek V4.1 Flash Free — OpenCode | Máximo (`max`) |
| Motion design | DeepSeek V4.1 Flash Free — OpenCode | Máximo (`max`) |
| QA de frames | Nemotron 3.5 Super VL Free — OpenCode | Bajo (`low`) |

**IDs exactos:**
- Claude: `openrouter/anthropic/claude-opus-5.5`, `openrouter/anthropic/claude-sonnet-5.5`, `openrouter/anthropic/claude-haiku-5.5`
- Gratis: `opencode/deepseek-v4.1-flash-free`, `openrouter/z-ai/glm-5.3:free`, `opencode/nemotron-3.5-super-vl-free`

Los gratis se listan con `opencode models` o desde `/models` en OpenCode. El esfuerzo se elige como variante del modelo (`low`, `high`, `max`, etc.). Los tiers gratis tienen rate limits: para producción pesada, usá Claude. Si tu cuenta no expone 5.5, usá el Opus/Sonnet más reciente disponible.

## Uso

```
启动人像大师
```
