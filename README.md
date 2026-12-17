# Muse Video Studio Framework

Framework modular de skills + herramientas para convertir Muse (o Claude Code / Codex / Gemini) en un estudio completo de creación de short videos.

Basado en el post de @zhngly165618 y los repositorios originales.

## Arquitectura del Pipeline

```
Investigación (last30days / Social Media Research / Scrapling)
        ↓
Dirección (Cinematic Video Master + Motion Design Skill)
        ↓
Generación (Muse Video / otro modelo)
        ↓
Post-producción (Remotion + librosa + Concat)
        ↓
QA (Frame sampling del Cinematic Video Master)
        ↓
Entrega (vertical + copy)
```

### Prioridad recomendada (5 skills esenciales)

1. **cinematic-video-master** — Dirección cinematográfica + QA por frames
2. **last30days-skill** — Investigación de temas calientes
3. **motion-design-skill** — Principios de animación (Disney 12)
4. **Remotion skills** — Acabado profesional con código
5. **librosa** — Detección de BPM para card points

Repo creado y listo. El resto de skills se está subiendo por batches.
