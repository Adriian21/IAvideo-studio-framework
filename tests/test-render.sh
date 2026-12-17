#!/usr/bin/env bash
# Test end-to-end del render local (requiere playwright + chromium + ffmpeg).
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
RENDER="$ROOT_DIR/curated/motion-design-render/scripts/render.py"
EXAMPLE="$ROOT_DIR/examples/first-video/film.html"
RENDER_PYTHON="${RENDER_PYTHON:-python3}"
REQUIRE_RENDER="${REQUIRE_RENDER:-0}"

PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/muse-test-render.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT

pass() { PASS=$((PASS + 1)); echo "PASS: $1"; }
fail_test() { FAIL=$((FAIL + 1)); echo "FAIL: $1" >&2; }

if ! "$RENDER_PYTHON" -c "import playwright" >/dev/null 2>&1; then
  if [ "$REQUIRE_RENDER" = "1" ]; then
    echo "FAIL: $RENDER_PYTHON no tiene playwright instalado" >&2
    exit 1
  fi
  echo "SKIP: $RENDER_PYTHON no tiene playwright; instalá playwright para correr este test"
  exit 0
fi
if ! command -v ffmpeg >/dev/null 2>&1 && ! "$RENDER_PYTHON" -c "import imageio_ffmpeg" >/dev/null 2>&1; then
  if [ "$REQUIRE_RENDER" = "1" ]; then
    echo "FAIL: no hay ffmpeg ni imageio_ffmpeg" >&2
    exit 1
  fi
  echo "SKIP: no hay ffmpeg ni imageio_ffmpeg"
  exit 0
fi
FFPROBE="$(command -v ffprobe || true)"

echo "== 1. probe stills + contact sheet =="
if "$RENDER_PYTHON" "$RENDER" "$EXAMPLE" --probe 0,0.5,1.0,1.9 --probe-out "$TMP/probe" > "$TMP/probe.log" 2>&1; then
  pass "probe exit 0"
else
  fail_test "probe exit 0"
  cat "$TMP/probe.log" >&2
fi
for f in p_00.png p_01.png p_02.png p_03.png sheet.png; do
  if [ -s "$TMP/probe/$f" ]; then pass "probe generó $f"; else fail_test "probe generó $f"; fi
done

echo "== 2. render MP4 =="
if "$RENDER_PYTHON" "$RENDER" "$EXAMPLE" --out "$TMP/out.mp4" \
  --width 480 --height 270 --fps 30 --duration 1.0 --crf 23 --preset veryfast > "$TMP/render.log" 2>&1; then
  pass "render exit 0"
else
  fail_test "render exit 0"
  cat "$TMP/render.log" >&2
fi
if [ -s "$TMP/out.mp4" ]; then pass "MP4 creado"; else fail_test "MP4 creado"; fi
if [ -n "$FFPROBE" ] && [ -s "$TMP/out.mp4" ]; then
  info="$("$FFPROBE" -v error -select_streams v:0 -show_entries stream=codec_name,width,height,nb_frames -show_entries format=duration -of default=noprint_wrappers=1 "$TMP/out.mp4")"
  echo "$info" | sed 's/^/    /'
  if echo "$info" | grep -q "codec_name=h264"; then pass "codec h264"; else fail_test "codec h264"; fi
  if echo "$info" | grep -q "width=480"; then pass "ancho 480"; else fail_test "ancho 480"; fi
  if echo "$info" | grep -q "height=270"; then pass "alto 270"; else fail_test "alto 270"; fi
  if echo "$info" | grep -q "nb_frames=30"; then pass "30 frames"; else fail_test "30 frames"; fi
  if echo "$info" | grep -q "duration=1.000000"; then pass "duración 1s"; else fail_test "duración 1s ($info)"; fi
fi

echo "== 3. HTML roto sin seek falla =="
cat > "$TMP/broken.html" <<'EOF'
<!DOCTYPE html><html><body><div id="stage">x</div>
<script>window.DURATION = 1; window.ready = true;</script></body></html>
EOF
set +e
"$RENDER_PYTHON" "$RENDER" "$TMP/broken.html" --out "$TMP/broken.mp4" --duration 1 > "$TMP/broken.log" 2>&1
broken_code=$?
set -e
if [ "$broken_code" -ne 0 ]; then pass "HTML sin seek devuelve != 0"; else fail_test "HTML sin seek devuelve != 0"; fi

echo ""
echo "Resultado: $PASS PASS, $FAIL FAIL"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
exit 0
