#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# Muse Video Studio Framework — Setup Completo
# =============================================================================
# Clona todos los skills originales + extras útiles y deja todo listo para usar.
# Uso: bash setup-muse-framework.sh
# =============================================================================

BASE_DIR="${1:-$HOME/muse-video-studio-framework}"
SKILLS_DIR="$BASE_DIR/skills"
echo "🚀 Instalando Muse Video Studio Framework en: $BASE_DIR"
mkdir -p "$SKILLS_DIR"
cd "$BASE_DIR"

# --- Core skills del post original ---
echo ""
echo "=== Core Skills ==="

clone_or_update() {
  local url="$1"
  local dest="$2"
  if [ -d "$dest/.git" ]; then
    echo "  ↻ Actualizando $dest"
    git -C "$dest" pull --ff-only || true
  else
    echo "  ↓ Clonando $dest"
    git clone --depth 1 "$url" "$dest"
  fi
}

clone_or_update "https://github.com/tianlaiyinge/cinematic-video-master.git" "$SKILLS_DIR/cinematic-video-master"
clone_or_update "https://github.com/LottieFiles/motion-design-skill.git" "$SKILLS_DIR/motion-design-skill"
clone_or_update "https://github.com/alchaincyf/nuwa-skill.git" "$SKILLS_DIR/nuwa-skill"
clone_or_update "https://github.com/mvanhorn/last30days-skill.git" "$SKILLS_DIR/last30days-skill"
clone_or_update "https://github.com/ScrapeCreators/social-media-research-skills.git" "$SKILLS_DIR/social-media-research-skills"

# --- Skills adicionales útiles ---
echo ""
echo "=== Skills Adicionales ==="

clone_or_update "https://github.com/svenkatreddy/universal-video-skills.git" "$SKILLS_DIR/universal-video-skills"
clone_or_update "https://github.com/mylxsw/cinematic-video-skill.git" "$SKILLS_DIR/cinematic-video-skill-remotion"
clone_or_update "https://github.com/howseen-ai/claude-motion-design.git" "$SKILLS_DIR/claude-motion-design"
clone_or_update "https://github.com/m4bwav/cinewright.git" "$SKILLS_DIR/cinewright"
clone_or_update "https://github.com/nigo-studio/ai-film-skills.git" "$SKILLS_DIR/ai-film-skills"

echo ""
echo "✅ Framework instalado en: $BASE_DIR"
echo "   Skills en: $SKILLS_DIR"
echo ""
echo "Próximos pasos:"
echo "  1. Copiá las skills a tu agente"
echo "  2. Reiniciá el agente"
echo "  3. Probá: 启动人像大师"
