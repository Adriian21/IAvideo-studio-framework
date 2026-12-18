#!/usr/bin/env bash
# Test de humo de Baku (ba): daemon Blender 5.3 in-process, sesión, script
# Psychoscript, render Workbench y shutdown. Requiere el binario `ba` instalado
# (release firmado de anomalyco/baku); si falta, SKIP (o FAIL con REQUIRE_BAKU=1).
# No se agrega a CI por el binario de ~342 MB; correr localmente con `ba` en PATH.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
REQUIRE_BAKU="${REQUIRE_BAKU:-0}"
BA_BIN="${BA_BIN:-$(command -v ba || true)}"

PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/muse-test-baku.XXXXXX")"
SESSION="muse-test-baku-$$"
trap 'rm -rf -- "$TMP"; "$BA_BIN" --session "$SESSION" session.shutdown >/dev/null 2>&1 || true' EXIT

pass() { PASS=$((PASS + 1)); echo "PASS: $1"; }
fail_test() { FAIL=$((FAIL + 1)); echo "FAIL: $1" >&2; }

json_field() { # json_field <json> <python-expr sobre d>
  python3 -c "import json,sys; d=json.load(sys.stdin); print($2)" <<< "$1"
}

if [ -z "$BA_BIN" ] || [ ! -x "$BA_BIN" ]; then
  if [ "$REQUIRE_BAKU" = "1" ]; then
    echo "FAIL: ba no encontrado (BA_BIN='$BA_BIN')" >&2
    exit 1
  fi
  echo "SKIP: ba no encontrado; instala Baku (ver docs/blender-and-3d.md #5) para este test"
  echo ""
  echo "Resultado: $PASS PASS, $FAIL FAIL"
  exit 0
fi

echo "== 1. CLI básico (sin daemon) =="
if "$BA_BIN" --version > "$TMP/version.log" 2>&1; then
  pass "ba --version exit 0"
else
  fail_test "ba --version exit 0"
fi
if "$BA_BIN" status > "$TMP/status.json" 2>&1 && grep -q '"gpu"' "$TMP/status.json"; then
  pass "ba status devuelve JSON con gpu"
else
  fail_test "ba status devuelve JSON con gpu"
fi

echo "== 2. sesión + script Psychoscript =="
if "$BA_BIN" --session "$SESSION" session.reset --json '{"width":320,"height":180,"fps":24}' > "$TMP/reset.json" 2>&1; then
  pass "session.reset exit 0"
else
  fail_test "session.reset exit 0"
  tail -20 "$TMP/reset.json" >&2
fi

cat > "$TMP/add-cube.js" <<'EOF'
bpy.ops.mesh.primitive_cube_add({location:[0,0,0]});
bpy.ops.object.camera_add({location:[4,-4,3]});
C.scene.camera = D.objects[C.scene.collection.objects.length-1];
return {objects: D.objects.length};
EOF
if "$BA_BIN" --session "$SESSION" script "$TMP/add-cube.js" > "$TMP/script.json" 2>&1; then
  n="$(json_field "$(cat "$TMP/script.json")" "d.get('result',{}).get('objects', d.get('objects'))" 2>/dev/null || echo "")"
  if [ "$n" = "2" ] || grep -q '"Cube"' "$TMP/script.json"; then
    pass "script agrega cubo + cámara"
  else
    fail_test "script agrega cubo + cámara (result=$(head -c 200 "$TMP/script.json"))"
  fi
else
  fail_test "script exit 0"
  tail -20 "$TMP/script.json" >&2
fi

echo "== 3. render.frame workbench (GL software) =="
if "$BA_BIN" --session "$SESSION" render.frame --json '{"preset":"workbench","width":320,"height":180,"attach":"none","path":"'"$TMP"'/cube.png"}' > "$TMP/render.json" 2>&1; then
  pass "render.frame exit 0"
else
  fail_test "render.frame exit 0"
  tail -30 "$TMP/render.json" >&2
fi
if [ -s "$TMP/cube.png" ]; then
  pass "PNG creado"
else
  fail_test "PNG creado"
fi
if [ -s "$TMP/cube.png" ]; then
  if python3 - "$TMP/cube.png" <<'EOF'
import sys
# PNG válido: firma mágica + dimensiones 320x180 en el encabezado IHDR
data = open(sys.argv[1], "rb").read(33)
assert data[:8] == b"\x89PNG\r\n\x1a\n", "no es PNG"
import struct
w, h = struct.unpack(">II", data[16:24])
assert (w, h) == (320, 180), f"dimensiones inesperadas {w}x{h}"
print(f"PNG {w}x{h} OK")
EOF
  then
    pass "PNG 320x180 válido"
  else
    fail_test "PNG 320x180 válido"
  fi
  blank="$(json_field "$(cat "$TMP/render.json")" "d.get('stats',{}).get('is_blank')" 2>/dev/null || echo "")"
  if [ "$blank" = "False" ]; then
    pass "frame no en blanco"
  else
    fail_test "frame no en blanco (is_blank=$blank)"
  fi
fi

echo "== 4. shutdown =="
if "$BA_BIN" --session "$SESSION" session.shutdown > "$TMP/shutdown.json" 2>&1 && grep -q '"exited":true\|"bye":true' "$TMP/shutdown.json"; then
  pass "session.shutdown libera el daemon"
else
  fail_test "session.shutdown libera el daemon"
fi

echo ""
echo "Resultado: $PASS PASS, $FAIL FAIL"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
exit 0
