#!/usr/bin/env bash
# Test de la skill blender-headless: wrapper, validaciones y render real corto.
# Requiere Blender 4.2+ y ffmpeg para el render; si faltan, SKIP (o FAIL con REQUIRE_BLENDER=1).
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
WRAPPER="$ROOT_DIR/curated/blender-headless/scripts/blender_render.py"
SCENE="$ROOT_DIR/examples/blender-first-video/scene.py"
RENDER_PYTHON="${RENDER_PYTHON:-python3}"
REQUIRE_BLENDER="${REQUIRE_BLENDER:-0}"
BLENDER_BIN="${BLENDER_BIN:-}"

PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/muse-test-blender.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT

pass() { PASS=$((PASS + 1)); echo "PASS: $1"; }
fail_test() { FAIL=$((FAIL + 1)); echo "FAIL: $1" >&2; }

if [ -z "$BLENDER_BIN" ]; then
  BLENDER_BIN="$(command -v blender || true)"
fi
HAVE_FFMPEG=0
if command -v ffmpeg >/dev/null 2>&1; then HAVE_FFMPEG=1; fi
FFPROBE="$(command -v ffprobe || true)"

echo "== 1. validaciones sin render =="
if "$RENDER_PYTHON" "$WRAPPER" --help > "$TMP/help.log" 2>&1; then
  pass "--help exit 0"
else
  fail_test "--help exit 0"
fi

set +e
"$RENDER_PYTHON" "$WRAPPER" "$TMP/no-existe.py" --out "$TMP/x.mp4" > "$TMP/missing-scene.log" 2>&1
code=$?
set -e
if [ "$code" -ne 0 ] && grep -q "no existe el scene script" "$TMP/missing-scene.log"; then
  pass "scene inexistente falla con mensaje claro"
else
  fail_test "scene inexistente falla con mensaje claro (code=$code)"
fi

set +e
"$RENDER_PYTHON" "$WRAPPER" "$SCENE" --out "$TMP/x.mp4" --blender "$TMP/blender-falso" > "$TMP/missing-blender.log" 2>&1
code=$?
set -e
if [ "$code" -ne 0 ] && grep -q "Blender no encontrado" "$TMP/missing-blender.log"; then
  pass "blender inexistente falla con mensaje claro"
else
  fail_test "blender inexistente falla con mensaje claro (code=$code)"
fi

set +e
"$RENDER_PYTHON" "$WRAPPER" "$SCENE" --out "$TMP/x.mp4" --duration 0 > "$TMP/bad-duration.log" 2>&1
code=$?
set -e
if [ "$code" -ne 0 ] && grep -q "deben ser > 0" "$TMP/bad-duration.log"; then
  pass "duración inválida falla"
else
  fail_test "duración inválida falla (code=$code)"
fi

if [ -z "$BLENDER_BIN" ] || [ ! -x "$BLENDER_BIN" ]; then
  if [ "$REQUIRE_BLENDER" = "1" ]; then
    echo "FAIL: Blender no encontrado (BLENDER_BIN='$BLENDER_BIN')" >&2
    exit 1
  fi
  echo "SKIP: Blender no encontrado; el resto de los tests necesita Blender"
  echo ""
  echo "Resultado: $PASS PASS, $FAIL FAIL"
  if [ "$FAIL" -gt 0 ]; then exit 1; fi
  exit 0
fi
if [ "$HAVE_FFMPEG" != "1" ]; then
  if [ "$REQUIRE_BLENDER" = "1" ]; then
    echo "FAIL: ffmpeg no encontrado" >&2
    exit 1
  fi
  echo "SKIP: ffmpeg no encontrado; el render real necesita ffmpeg"
  echo ""
  echo "Resultado: $PASS PASS, $FAIL FAIL"
  if [ "$FAIL" -gt 0 ]; then exit 1; fi
  exit 0
fi

echo "== 2. render real corto (160x90, 12 fps, 0.5 s) =="
if "$RENDER_PYTHON" "$WRAPPER" "$SCENE" --out "$TMP/out.mp4" \
  --blender "$BLENDER_BIN" --width 160 --height 90 --fps 12 --duration 0.5 \
  --crf 28 --preset veryfast > "$TMP/render.log" 2>&1; then
  pass "render exit 0"
else
  fail_test "render exit 0"
  tail -30 "$TMP/render.log" >&2
fi
if [ -s "$TMP/out.mp4" ]; then pass "MP4 creado"; else fail_test "MP4 creado"; fi
if [ -n "$FFPROBE" ] && [ -s "$TMP/out.mp4" ]; then
  info="$("$FFPROBE" -v error -select_streams v:0 -show_entries stream=codec_name,width,height,nb_frames -show_entries format=duration -of default=noprint_wrappers=1 "$TMP/out.mp4")"
  echo "$info" | sed 's/^/    /'
  if echo "$info" | grep -q "codec_name=h264"; then pass "codec h264"; else fail_test "codec h264"; fi
  if echo "$info" | grep -q "width=160"; then pass "ancho 160"; else fail_test "ancho 160"; fi
  if echo "$info" | grep -q "height=90"; then pass "alto 90"; else fail_test "alto 90"; fi
  if echo "$info" | grep -q "nb_frames=6"; then pass "6 frames"; else fail_test "6 frames"; fi
  if echo "$info" | grep -q "duration=0.500000"; then pass "duración 0.5 s"; else fail_test "duración 0.5 s ($info)"; fi
fi

echo "== 3. audio mux =="
ffmpeg -hide_banner -loglevel error -y -f lavfi -i "sine=frequency=440:duration=0.5" "$TMP/tone.wav"
if "$RENDER_PYTHON" "$WRAPPER" "$SCENE" --out "$TMP/with-audio.mp4" \
  --blender "$BLENDER_BIN" --width 160 --height 90 --fps 12 --duration 0.5 \
  --crf 28 --preset veryfast --audio "$TMP/tone.wav" > "$TMP/audio.log" 2>&1; then
  pass "render con audio exit 0"
else
  fail_test "render con audio exit 0"
  tail -30 "$TMP/audio.log" >&2
fi
if [ -n "$FFPROBE" ] && [ -s "$TMP/with-audio.mp4" ]; then
  if "$FFPROBE" -v error -select_streams a:0 -show_entries stream=codec_name -of default=noprint_wrappers=1 "$TMP/with-audio.mp4" | grep -q "codec_name=aac"; then
    pass "audio AAC presente"
  else
    fail_test "audio AAC presente"
  fi
fi

echo "== 4. escena sin render falla =="
cat > "$TMP/no-render.py" <<'EOF'
# No llama a bpy.ops.render.render(animation=True): el wrapper debe fallar.
import sys
print("nada que renderizar")
EOF
set +e
"$RENDER_PYTHON" "$WRAPPER" "$TMP/no-render.py" --out "$TMP/none.mp4" \
  --blender "$BLENDER_BIN" --width 160 --height 90 --fps 12 --duration 0.5 > "$TMP/no-render.log" 2>&1
code=$?
set -e
if [ "$code" -ne 0 ] && grep -q "no generó frames PNG" "$TMP/no-render.log"; then
  pass "escena sin render falla con mensaje claro"
else
  fail_test "escena sin render falla con mensaje claro (code=$code)"
fi

echo ""
echo "Resultado: $PASS PASS, $FAIL FAIL"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
exit 0
