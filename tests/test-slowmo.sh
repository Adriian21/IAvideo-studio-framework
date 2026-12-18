#!/usr/bin/env bash
# Test del script portable slowmo.py (requiere ffmpeg y ffprobe).
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
SLOWMO="$ROOT_DIR/curated/construction-timelapse/scripts/slowmo.py"
PYTHON_BIN="${PYTHON_BIN:-python3}"
REQUIRE_SLOWMO="${REQUIRE_SLOWMO:-0}"

PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/muse-test-slowmo.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT

pass() { PASS=$((PASS + 1)); echo "PASS: $1"; }
fail_test() { FAIL=$((FAIL + 1)); echo "FAIL: $1" >&2; }

if ! command -v "$PYTHON_BIN" >/dev/null 2>&1; then
  if [ "$REQUIRE_SLOWMO" = "1" ]; then
    echo "FAIL: no se encontró $PYTHON_BIN" >&2
    exit 1
  fi
  echo "SKIP: no se encontró $PYTHON_BIN"
  exit 0
fi
if ! command -v ffmpeg >/dev/null 2>&1 || ! command -v ffprobe >/dev/null 2>&1; then
  if [ "$REQUIRE_SLOWMO" = "1" ]; then
    echo "FAIL: se requieren ffmpeg y ffprobe" >&2
    exit 1
  fi
  echo "SKIP: no hay ffmpeg/ffprobe"
  exit 0
fi

ffmpeg -hide_banner -loglevel error -y \
  -f lavfi -i "testsrc=size=160x90:rate=10:duration=0.6" \
  -c:v libx264 -preset ultrafast -pix_fmt yuv420p "$TMP/in.mp4"

echo "== 1. slowmo con escala =="
if "$PYTHON_BIN" "$SLOWMO" "$TMP/in.mp4" "$TMP/out.mp4" \
  --target 1.2 --width 160 --height 90 --fps 30 --preset ultrafast --crf 30 > "$TMP/out.log" 2>&1; then
  pass "slowmo exit 0"
else
  fail_test "slowmo exit 0"
  cat "$TMP/out.log" >&2
fi
if [ -s "$TMP/out.mp4" ]; then pass "MP4 creado"; else fail_test "MP4 creado"; fi
if [ ! -e "$TMP/out.partial.mp4" ]; then pass "sin archivo parcial"; else fail_test "sin archivo parcial"; fi
info="$(ffprobe -v error -select_streams v:0 -show_entries stream=codec_name,width,height -show_entries format=duration -of default=noprint_wrappers=1 "$TMP/out.mp4")"
echo "$info" | sed 's/^/    /'
if echo "$info" | grep -q "codec_name=h264"; then pass "codec h264"; else fail_test "codec h264"; fi
if echo "$info" | grep -q "width=160"; then pass "ancho 160"; else fail_test "ancho 160"; fi
if echo "$info" | grep -q "height=90"; then pass "alto 90"; else fail_test "alto 90"; fi
dur="$(echo "$info" | awk -F= '$1=="duration"{print $2}')"
if awk -v d="$dur" 'BEGIN{exit !(d > 0.7 && d < 1.3)}'; then
  pass "duración desacelerada razonable ($dur s)"
else
  fail_test "duración desacelerada razonable ($dur s)"
fi

echo "== 2. slowmo sin escala =="
if "$PYTHON_BIN" "$SLOWMO" "$TMP/in.mp4" "$TMP/noscale.mp4" \
  --target 1.2 --no-scale --preset ultrafast --crf 30 > "$TMP/noscale.log" 2>&1; then
  pass "slowmo --no-scale exit 0"
else
  fail_test "slowmo --no-scale exit 0"
fi
if ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$TMP/noscale.mp4" | grep -qx "160,90"; then
  pass "conserva resolución original"
else
  fail_test "conserva resolución original"
fi

echo "== 3. objetivo menor o igual a la entrada falla =="
set +e
"$PYTHON_BIN" "$SLOWMO" "$TMP/in.mp4" "$TMP/bad.mp4" --target 0.5 --no-scale > "$TMP/bad.log" 2>&1
bad_code=$?
set -e
if [ "$bad_code" -ne 0 ]; then pass "target <= entrada devuelve != 0"; else fail_test "target <= entrada devuelve != 0"; fi
if [ ! -e "$TMP/bad.mp4" ]; then pass "no crea salida inválida"; else fail_test "no crea salida inválida"; fi

echo "== 4. entrada inexistente falla =="
set +e
"$PYTHON_BIN" "$SLOWMO" "$TMP/no-existe.mp4" "$TMP/nope.mp4" --target 2 > "$TMP/nope.log" 2>&1
nope_code=$?
set -e
if [ "$nope_code" -ne 0 ]; then pass "entrada inexistente devuelve != 0"; else fail_test "entrada inexistente devuelve != 0"; fi

echo ""
echo "Resultado: $PASS PASS, $FAIL FAIL"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
exit 0
