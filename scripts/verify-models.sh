#!/usr/bin/env bash
# Verifica que los IDs de manifest/models.txt existan en `opencode models`.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
MODELS_FILE="$ROOT_DIR/manifest/models.txt"
OPENCODE_BIN="${OPENCODE_BIN:-opencode}"

usage() {
  cat <<'EOF'
Uso: scripts/verify-models.sh [--file RUTA] [--help]

Compara los IDs de modelo en manifest/models.txt contra `opencode models`.
Usa OPENCODE_BIN=/ruta/a/opencode para override (útil en tests).
Devuelve 1 si falta algún ID o si opencode no está disponible.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --help|-h)
      usage
      exit 0
      ;;
    --file)
      if [ "${2:-}" = "" ]; then
        echo "ERROR: falta el valor para --file" >&2
        exit 2
      fi
      MODELS_FILE="$2"
      shift 2
      ;;
    *)
      echo "Opción desconocida: $1 (usá --help)" >&2
      exit 2
      ;;
  esac
done

if [ ! -f "$MODELS_FILE" ]; then
  echo "ERROR: no existe $MODELS_FILE" >&2
  exit 2
fi

if ! command -v "$OPENCODE_BIN" >/dev/null 2>&1; then
  echo "ERROR: no se encontró '$OPENCODE_BIN' en PATH (usá OPENCODE_BIN=...)" >&2
  exit 2
fi

catalog="$("$OPENCODE_BIN" models 2>/dev/null || true)"
if [ -z "$catalog" ]; then
  echo "ERROR: '$OPENCODE_BIN models' no devolvió ningún modelo" >&2
  exit 2
fi

missing=0
checked=0
while IFS= read -r line || [ -n "$line" ]; do
  line="${line%$'\r'}"
  case "$line" in
    ""|\#*) continue ;;
  esac
  checked=$((checked + 1))
  if printf '%s\n' "$catalog" | grep -Fxq -- "$line"; then
    echo "  [OK]      $line"
  else
    echo "  [MISSING] $line"
    missing=$((missing + 1))
  fi
done < "$MODELS_FILE"

echo ""
echo "Modelos verificados: $checked; faltantes: $missing"
if [ "$missing" -gt 0 ]; then
  exit 1
fi
exit 0
