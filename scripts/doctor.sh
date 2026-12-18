#!/usr/bin/env bash
# Diagnóstico de dependencias y entorno para Muse Video Studio Framework.
set -uo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"

FAILS=0
WARNS=0

ok() { echo "  [OK]   $*"; }
warn() { echo "  [WARN] $*"; WARNS=$((WARNS + 1)); }
fail() { echo "  [FAIL] $*"; FAILS=$((FAILS + 1)); }
info() { echo "  [INFO] $*"; }

usage() {
  cat <<'EOF'
Uso: scripts/doctor.sh [--help]

Revisa herramientas necesarias y recomendadas para el framework.
No instala nada. Devuelve código 1 si falta una herramienta requerida (git).
EOF
}

case "${1:-}" in
  --help|-h)
    usage
    exit 0
    ;;
  "")
    ;;
  *)
    echo "Opción desconocida: $1 (usá --help)" >&2
    exit 2
    ;;
esac

echo "Muse Video Studio Framework — doctor"
echo "  Repo: $ROOT_DIR"
echo "  Bash: ${BASH_VERSION:-desconocida}"
echo ""

echo "=== Requerido ==="
if command -v git >/dev/null 2>&1; then
  ok "git $(git --version 2>/dev/null | awk '{print $3}')"
else
  fail "git no está en PATH (instalalo antes de correr scripts/install.sh)"
fi
if command -v awk >/dev/null 2>&1; then
  ok "awk"
else
  fail "awk no está en PATH"
fi

echo ""
echo "=== Recomendado para render/QA local gratis ==="
if command -v ffmpeg >/dev/null 2>&1; then
  ok "ffmpeg $(ffmpeg -version 2>/dev/null | head -1 | awk '{print $3}')"
else
  warn "ffmpeg no está en PATH (necesario para render y QA; instalá ffmpeg)"
fi
if command -v ffprobe >/dev/null 2>&1; then
  ok "ffprobe"
else
  warn "ffprobe no está en PATH (lo usa la QA de video)"
fi
if command -v python3 >/dev/null 2>&1; then
  py_ver="$(python3 --version 2>&1 | awk '{print $2}')"
  ok "python3 $py_ver"
  if python3 -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)' 2>/dev/null; then
    ok "python3 >= 3.9 (compatible con render.py y scripts de universal-video-skills)"
  else
    warn "python3 < 3.9; actualizá para usar render.py/universal-video-skills"
  fi
  if python3 -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 12) else 1)' 2>/dev/null; then
    ok "python3 >= 3.12 (last30days-skill listo)"
  else
    info "python3 < 3.12: last30days-skill (opcional) requiere Python 3.12+"
  fi
else
  warn "python3 no está en PATH (render.py, scripts de universal y last30days lo necesitan)"
fi

echo ""
echo "=== Opcionales por skill ==="
if command -v blender >/dev/null 2>&1; then
  ok "blender $(blender --version 2>/dev/null | head -1 | awk '{print $2}') (skill blender-headless y grupo optional)"
else
  info "blender no está en PATH (opcional: skill blender-headless; instalá Blender 4.2+)"
fi
if command -v cargo >/dev/null 2>&1; then
  ok "cargo $(cargo --version 2>/dev/null | awk '{print $2}') (ejemplo opcional examples/rust-vello-cpu)"
else
  info "cargo no está en PATH (solo para el ejemplo Rust vello_cpu)"
fi
if command -v node >/dev/null 2>&1; then
  node_ver="$(node --version 2>/dev/null)"
  node_major="${node_ver#v}"
  node_major="${node_major%%.*}"
  if [ "${node_major:-0}" -ge 18 ] 2>/dev/null; then
    ok "node $node_ver (Remotion y skills con Node)"
  else
    warn "node $node_ver (< 18); Remotion pide Node 18+"
  fi
else
  info "node no está en PATH (solo necesario para cinematic-video-remotion)"
fi
if command -v uv >/dev/null 2>&1; then
  ok "uv $(uv --version 2>/dev/null | awk '{print $2}')"
else
  info "uv no está en PATH (algunos pipelines Remotion lo usan)"
fi
if command -v npx >/dev/null 2>&1; then
  ok "npx"
else
  info "npx no está en PATH (útil para instalaciones alternativas con npx skills add)"
fi
if command -v opencode >/dev/null 2>&1; then
  ok "opencode $(opencode --version 2>/dev/null | head -1)"
else
  info "opencode no está en PATH (opcional; modelos gratis de chat)"
fi
if command -v claude >/dev/null 2>&1; then
  ok "claude $(claude --version 2>/dev/null | head -1)"
else
  info "claude no está en PATH (opcional; Claude Code CLI con tu cuenta)"
fi
if python3 -c 'import playwright' 2>/dev/null; then
  ok "módulo Python playwright presente"
else
  info "playwright no está instalado en python3 (para render.py: pip install playwright && playwright install chromium)"
fi
if command -v chromium >/dev/null 2>&1 || command -v chromium-browser >/dev/null 2>&1 || command -v google-chrome >/dev/null 2>&1; then
  ok "Chromium/Chrome del sistema presente"
elif [ -d "${HOME:-}/.cache/ms-playwright" ]; then
  ok "Chromium de Playwright presente en ${HOME}/.cache/ms-playwright"
else
  info "no se detectó Chromium; para render.py corré: playwright install chromium"
fi

echo ""
echo "=== Carpetas del framework/agente ==="
xdg_config="${XDG_CONFIG_HOME:-${HOME:-}/.config}"
for dir in \
  "${XDG_DATA_HOME:-${HOME:-}/.local/share}/muse-framework" \
  "$xdg_config/opencode/skills" \
  "${HOME:-}/.claude/skills" \
  "${HOME:-}/.agents/skills"; do
  if [ -d "$dir" ]; then
    info "existe: $dir"
  else
    info "no existe: $dir"
  fi
done

echo ""
echo "Resultado: $FAILS fallo(s) requerido(s), $WARNS aviso(s)."
if [ "$FAILS" -gt 0 ]; then
  exit 1
fi
exit 0
