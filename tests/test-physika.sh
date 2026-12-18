#!/usr/bin/env bash
# Test de humo de Physika standalone (sin Blender): instala la wheel pinneada,
# corre el ejemplo de pared y verifica take + USD.
# Requiere uv y red; si falta uv, SKIP (o FAIL con REQUIRE_PHYSIKA=1).
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
EXAMPLE="$ROOT_DIR/examples/physika-standalone/wall.py"
REQUIRE_PHYSIKA="${REQUIRE_PHYSIKA:-0}"
UV_BIN="${UV_BIN:-$(command -v uv || true)}"
PHYSIKA_VERSION="${PHYSIKA_VERSION:-0.2.1}"
PHYSIKA_PYTHON="${PHYSIKA_PYTHON:-3.12}"

PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/muse-test-physika.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT

pass() { PASS=$((PASS + 1)); echo "PASS: $1"; }
fail_test() { FAIL=$((FAIL + 1)); echo "FAIL: $1" >&2; }

if [ -z "$UV_BIN" ] || [ ! -x "$UV_BIN" ]; then
  if [ "$REQUIRE_PHYSIKA" = "1" ]; then
    echo "FAIL: uv no encontrado (UV_BIN='$UV_BIN')" >&2
    exit 1
  fi
  echo "SKIP: uv no encontrado; el test de Physika necesita uv"
  echo ""
  echo "Resultado: $PASS PASS, $FAIL FAIL"
  exit 0
fi

echo "== 1. instalar physika[usd]==$PHYSIKA_VERSION =="
if "$UV_BIN" venv "$TMP/venv" --python "$PHYSIKA_PYTHON" --quiet > "$TMP/venv.log" 2>&1; then
  pass "uv venv"
else
  fail_test "uv venv"
  tail -20 "$TMP/venv.log" >&2
  echo "Resultado: $PASS PASS, $FAIL FAIL"
  exit 1
fi
PY="$TMP/venv/bin/python"
if "$UV_BIN" pip install --python "$PY" --quiet "physika[usd]==$PHYSIKA_VERSION" > "$TMP/pip.log" 2>&1; then
  pass "uv pip install physika[usd]==$PHYSIKA_VERSION"
else
  fail_test "uv pip install physika[usd]==$PHYSIKA_VERSION"
  tail -30 "$TMP/pip.log" >&2
  echo "Resultado: $PASS PASS, $FAIL FAIL"
  exit 1
fi

echo "== 2. CLI y schema =="
if "$TMP/venv/bin/physika" --help > "$TMP/help.log" 2>&1; then
  pass "physika --help exit 0"
else
  fail_test "physika --help exit 0"
fi
if "$TMP/venv/bin/physika" help smoke --json > "$TMP/smoke-schema.json" 2> "$TMP/schema.log"; then
  if "$PY" - "$TMP/smoke-schema.json" <<'EOF'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
if not isinstance(data, dict) or not data:
    raise SystemExit("schema vacío")
EOF
  then
    pass "physika help smoke --json devuelve JSON"
  else
    fail_test "physika help smoke --json devuelve JSON"
  fi
else
  fail_test "physika help smoke --json exit 0"
fi

echo "== 3. bake standalone a USD =="
if "$PY" "$EXAMPLE" --out-dir "$TMP/out" > "$TMP/run.log" 2>&1; then
  pass "ejemplo wall.py exit 0"
else
  fail_test "ejemplo wall.py exit 0"
  tail -30 "$TMP/run.log" >&2
fi
if [ -d "$TMP/out/wall.vsim" ] && [ -n "$(find "$TMP/out/wall.vsim" -type f -print -quit)" ]; then
  pass "take wall.vsim creado"
else
  fail_test "take wall.vsim creado"
fi
if [ -s "$TMP/out/wall.usdc" ]; then
  pass "wall.usdc creado"
else
  fail_test "wall.usdc creado"
fi
if [ -s "$TMP/out/wall.usdc" ] && [ "$(head -c 8 "$TMP/out/wall.usdc")" = "PXR-USDC" ]; then
  pass "wall.usdc tiene magic USD"
else
  fail_test "wall.usdc tiene magic USD"
fi
if "$PY" - "$TMP/run.log" <<'EOF'
import json, sys
lines = [l for l in open(sys.argv[1], encoding="utf-8").read().splitlines() if l.strip()]
summary = json.loads(lines[-1])
assert summary["frames"] == 48, summary
assert summary["pieces_requested"] == 24, summary
assert isinstance(summary["broken"], int) and summary["broken"] > 0, summary
EOF
then
  pass "resumen JSON con piezas rotas"
else
  fail_test "resumen JSON con piezas rotas"
fi

echo ""
echo "Resultado: $PASS PASS, $FAIL FAIL"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
exit 0
