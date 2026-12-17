# Muse Video Studio Framework — Setup Completo

Framework modular listo para usar en Muse / Claude Code / Codex / Gemini.

## Estructura

```
muse-video-studio-framework/
├── README.md                          # Arquitectura y guía
├── SETUP.md                           # Este archivo
├── cinematic-video-master/            # Dirección cinematográfica (FULL)
│   ├── SKILL.md
│   ├── references/
│   │   ├── consistency.md
│   │   ├── stitch-workflow.md
│   │   ├── model-notes.md
│   │   └── ...
│   └── ...
├── motion-design-skill/               # Disney 12 + motion principles
├── social-media-research-skills/      # Investigación social
├── nuwa-skill/                        # Destilación de pensamiento
└── last30days-skill/                  # Investigación multi-fuente
```

## Instalación (recomendada)

1. Cloná este repo:
   ```bash
   git clone https://github.com/Adriian21/muse-video-studio-framework.git
   cd muse-video-studio-framework
   ```

2. Para las skills grandes (last30days, nuwa), cloná también los originales:
   ```bash
   # last30days
   git clone https://github.com/anthropics/last30days-skill.git last30days-skill-original
   
   # nuwa (buscar el repo original o usar el zip local)
   ```

3. Copiá las carpetas de skills a la ubicación de tu agente:
   - Claude Code: `~/.claude/skills/`
   - Muse: carpeta de skills personalizadas
   - O usá `npx skills add <ruta>`

## Uso rápido

En Muse / Claude:
```
启动人像大师
```
o
```
帮我做一段电影级短视频，usá last30days para investigar el tema
```

## Notas

- El contenido completo de cinematic-video-master está siendo subido.
- last30days-skill y nuwa-skill son muy grandes; se recomienda clonar los repos originales para tener el 100%.
- Todo el framework es MIT / open source según los repos originales.
