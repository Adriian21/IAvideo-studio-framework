#!/usr/bin/env bash
# Tests offline de scripts/verify-models.sh con un opencode falso.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
VERIFY="$ROOT_DIR/scripts/verify-models.sh"

PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/muse-test-models.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT

pass() { PASS=$((PASS + 1)); echo "PASS: $1"; }
fail_test() { FAIL=$((FAIL + 1)); echo "FAIL: $1" >&2; }

cat > "$TMP/fake-opencode" <<'EOF'
#!/usr/bin/env bash
if [ "${1:-}" = "models" ]; then
  cat <<'MODELS'
opencode/deepseek-v4.1-flash-free
openrouter/z-ai/glm-5.3:free
opencode/nemotron-3.5-super-vl-free
openrouter/anthropic/claude-opus-5.5
openrouter/anthropic/claude-sonnet-5.5
openrouter/anthropic/claude-haiku-5.5
MODELS
  exit 0
fi
exit 1
EOF
chmod +x "$TMP/fake-opencode"

cat > "$TMP/good.txt" <<'EOF'
# comentario
opencode/deepseek-v4.1-flash-free
openrouter/z-ai/glm-5.3:free
EOF

cat > "$TMP/bad.txt" <<'EOF'
opencode/deepseek-v4.1-flash-free
opencode/modelo-que-no-existe
EOF

echo "== 1. todos presentes =="
if OPENCODE_BIN="$TMP/fake-opencode" bash "$VERIFY" --file "$TMP/good.txt" > "$TMP/ok.log"; then
  pass "verify-models OK"
else
  fail_test "verify-models OK"
fi
if grep -q "faltantes: 0" "$TMP/ok.log"; then pass "reporta 0 faltantes"; else fail_test "reporta 0 faltantes"; fi

echo "== 2. falta un modelo =="
set +e
OPENCODE_BIN="$TMP/fake-opencode" bash "$VERIFY" --file "$TMP/bad.txt" > "$TMP/bad.log" 2>&1
bad_code=$?
set -e
if [ "$bad_code" -ne 0 ]; then pass "modelo faltante devuelve != 0"; else fail_test "modelo faltante devuelve != 0"; fi
if grep -q "MISSING.*modelo-que-no-existe" "$TMP/bad.log"; then pass "marca MISSING"; else fail_test "marca MISSING"; fi

echo "== 3. opencode inexistente =="
set +e
OPENCODE_BIN="$TMP/no-existe" bash "$VERIFY" --file "$TMP/good.txt" > "$TMP/nobin.log" 2>&1
nobin_code=$?
set -e
if [ "$nobin_code" -ne 0 ]; then pass "binario faltante devuelve != 0"; else fail_test "binario faltante devuelve != 0"; fi

echo ""
echo "Resultado: $PASS PASS, $FAIL FAIL"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
exit 0
