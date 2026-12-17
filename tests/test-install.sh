#!/usr/bin/env bash
# Tests offline del instalador usando repos git locales (sin red).
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
INSTALL="$ROOT_DIR/scripts/install.sh"
CHECK="$ROOT_DIR/scripts/check-manifest.sh"

PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/muse-test-install.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT

pass() {
  PASS=$((PASS + 1))
  echo "PASS: $1"
}

fail_test() {
  FAIL=$((FAIL + 1))
  echo "FAIL: $1" >&2
}

assert_eq() {
  local expected="$1" actual="$2" label="$3"
  if [ "$expected" = "$actual" ]; then
    pass "$label"
  else
    fail_test "$label (esperado '$expected', obtenido '$actual')"
  fi
}

assert_file() {
  local path="$1" label="$2"
  if [ -f "$path" ]; then
    pass "$label"
  else
    fail_test "$label (falta $path)"
  fi
}

assert_no_file() {
  local path="$1" label="$2"
  if [ ! -e "$path" ]; then
    pass "$label"
  else
    fail_test "$label (existe $path)"
  fi
}

make_repo() {
  local name="$1"
  shift
  local work="$TMP/work/$name"
  local bare="$TMP/origins/$name.git"
  mkdir -p "$work"
  git -C "$work" init -q
  git -C "$work" config user.email "test@example.invalid"
  git -C "$work" config user.name "Test"
  local spec target
  for spec in "$@"; do
    target="$work/${spec%%=*}"
    mkdir -p "$(dirname -- "$target")"
    printf '%s\n' "${spec#*=}" > "$target"
  done
  git -C "$work" add -A
  git -C "$work" commit -qm "initial"
  mkdir -p "$TMP/origins"
  git init --bare -q "$bare"
  git -C "$work" push -q "$bare" "HEAD:refs/heads/main"
  printf '%s' "$(git -C "$work" rev-parse HEAD)"
}

advance_repo() {
  local name="$1" file="$2" content="$3"
  local work="$TMP/work/$name"
  printf '%s\n' "$content" > "$work/$file"
  git -C "$work" add -A
  git -C "$work" commit -qm "advance"
  local bare="$TMP/origins/$name.git"
  git -C "$work" push -q "$bare" "HEAD:refs/heads/main"
  printf '%s' "$(git -C "$work" rev-parse HEAD)"
}

ALPHA_SHA="$(make_repo alpha 'SKILL.md=---' 'name: alpha-root' '---' 'root skill')"
# make_repo only writes literal values; build nested skill files explicitly.
ALPHA_WORK="$TMP/work/alpha"
mkdir -p "$ALPHA_WORK/skills/one" "$ALPHA_WORK/skills/two"
printf '%s\n' '---' 'name: alpha-one' '---' > "$ALPHA_WORK/skills/one/SKILL.md"
printf '%s\n' '---' 'name: alpha-two' '---' > "$ALPHA_WORK/skills/two/SKILL.md"
printf '%s\n' 'MIT fixture' > "$ALPHA_WORK/LICENSE"
git -C "$ALPHA_WORK" add -A
git -C "$ALPHA_WORK" commit -qm "nested skills"
git -C "$ALPHA_WORK" push -q "$TMP/origins/alpha.git" "HEAD:refs/heads/main"
ALPHA_SHA="$(git -C "$ALPHA_WORK" rev-parse HEAD)"

BETA_SHA="$(make_repo beta 'SKILL.md=---' 'name: beta-root' '---')"
BETA_WORK="$TMP/work/beta"
mkdir -p "$BETA_WORK/skills/motion-design"
printf '%s\n' '---' 'name: motion-design' '---' > "$BETA_WORK/skills/motion-design/SKILL.md"
git -C "$BETA_WORK" add -A
git -C "$BETA_WORK" commit -qm "nested"
git -C "$BETA_WORK" push -q "$TMP/origins/beta.git" "HEAD:refs/heads/main"
BETA_SHA="$(git -C "$BETA_WORK" rev-parse HEAD)"

GAMMA_SHA="$(make_repo gamma 'SKILL.md=---' 'name: gamma-root' '---')"
GAMMA_WORK="$TMP/work/gamma"
mkdir -p "$GAMMA_WORK/skills/paid-skill"
printf '%s\n' '---' 'name: paid-skill' '---' > "$GAMMA_WORK/skills/paid-skill/SKILL.md"
git -C "$GAMMA_WORK" add -A
git -C "$GAMMA_WORK" commit -qm "nested"
git -C "$GAMMA_WORK" push -q "$TMP/origins/gamma.git" "HEAD:refs/heads/main"
GAMMA_SHA="$(git -C "$GAMMA_WORK" rev-parse HEAD)"

FIXTURES="$TMP/fixtures"
mkdir -p "$FIXTURES"
{
  printf '# repo\turl\tsha\tgroup\tlicense\tcost\tdeps\tnotes\n'
  printf 'alpha\tfile://%s/origins/alpha.git\t%s\tcore\tMIT\tfree\tnone\tfixture\n' "$TMP" "$ALPHA_SHA"
  printf 'beta\tfile://%s/origins/beta.git\t%s\toptional\tMIT\tfree\tnone\tfixture\n' "$TMP" "$BETA_SHA"
  printf 'gamma\tfile://%s/origins/gamma.git\t%s\tpaid\tMIT\tpaid\tnone\tfixture\n' "$TMP" "$GAMMA_SHA"
} > "$FIXTURES/repos.tsv"
{
  printf '# repo\tsubpath\tinstall_as\tgroup\tnotes\n'
  printf '@curated\tmotion-design-render\tmotion-design-render\tcore\tcurada\n'
  printf 'alpha\t.\talpha-root\tcore\troot\n'
  printf 'alpha\tskills/one\talpha-one\tcore\tsub\n'
  printf 'alpha\tskills/two\talpha-two\tcore\tsub\n'
  printf 'beta\t.\tbeta-root\toptional\troot\n'
  printf 'beta\tskills/motion-design\tui-motion-principles\toptional\trename\n'
  printf 'gamma\tskills/paid-skill\tpaid-skill\tpaid\tpaid\n'
} > "$FIXTURES/skills.tsv"

echo "== 1. check-manifest en fixtures =="
if bash "$CHECK" --manifest-dir "$FIXTURES" >/dev/null; then
  pass "check-manifest fixtures"
else
  fail_test "check-manifest fixtures"
fi

echo "== 2. --help =="
if bash "$INSTALL" --help >/dev/null; then
  pass "--help exit 0"
else
  fail_test "--help exit 0"
fi

echo "== 3. git ausente: falla antes de crear carpetas =="
set +e
nogit_out="$(env PATH=/nonexistent /bin/bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$TMP/nogit-base" --agent none 2>&1)"
nogit_code=$?
set -e
if [ "$nogit_code" -ne 0 ]; then pass "git ausente devuelve != 0"; else fail_test "git ausente devuelve != 0"; fi
case "$nogit_out" in
  *"git es requerido"*) pass "git ausente muestra error claro" ;;
  *) fail_test "git ausente muestra error claro ($nogit_out)" ;;
esac
assert_no_file "$TMP/nogit-base" "git ausente no crea carpeta base"

echo "== 4. dry-run no modifica nada =="
if bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$TMP/dry base" --agent-dir "$TMP/dry agent" --dry-run > "$TMP/dry.log"; then
  pass "dry-run exit 0"
else
  fail_test "dry-run exit 0"
fi
assert_no_file "$TMP/dry base" "dry-run no crea base"
assert_no_file "$TMP/dry agent" "dry-run no crea agente"
if grep -q "\[dry-run\]" "$TMP/dry.log"; then pass "dry-run imprime plan"; else fail_test "dry-run imprime plan"; fi

echo "== 5. instalación fresh, ruta relativa con espacios =="
mkdir -p "$TMP/cwd"
set +e
(cd "$TMP/cwd" && bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "rel/with space" --agent-dir "agent dir") > "$TMP/fresh.log" 2>&1
fresh_code=$?
set -e
if [ "$fresh_code" -eq 0 ]; then pass "fresh exit 0"; else fail_test "fresh exit 0"; fi
BASE="$TMP/cwd/rel/with space"
AGENT="$TMP/cwd/agent dir"
assert_no_file "$BASE/rel" "sin bug de ruta relativa anidada"
assert_eq "$ALPHA_SHA" "$(git -C "$BASE/skills/alpha" rev-parse HEAD)" "clone alpha en SHA pinneado"
for id in motion-design-render alpha-root alpha-one alpha-two; do
  assert_file "$BASE/installed/$id/SKILL.md" "installed/$id"
  assert_file "$AGENT/$id/SKILL.md" "agente/$id"
done
assert_no_file "$BASE/skills/beta" "no clona grupo optional en core"
assert_no_file "$BASE/installed/beta-root" "no instala optional en core"
assert_no_file "$AGENT/beta-root" "no copia optional al agente en core"
assert_file "$AGENT/.muse-framework-managed" "lista de gestionadas creada"
if find "$BASE/installed" -name .git | grep -q .; then
  fail_test "las copias instaladas no contienen .git"
else
  pass "las copias instaladas no contienen .git"
fi
managed_count="$(wc -l < "$AGENT/.muse-framework-managed" | tr -d ' ')"
assert_eq "4" "$managed_count" "4 skills gestionadas"

echo "== 6. rerun idempotente =="
if bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$BASE" --agent-dir "$AGENT" > "$TMP/rerun.log" 2>&1; then
  pass "rerun exit 0"
else
  fail_test "rerun exit 0"
fi
if grep -q "= alpha @ ${ALPHA_SHA:0:7}" "$TMP/rerun.log"; then pass "rerun reutiliza clone pinneado"; else fail_test "rerun reutiliza clone pinneado"; fi
assert_no_file "$BASE/.install.lock" "lock liberado tras rerun"
if find "$BASE" -maxdepth 3 -name '.tmp-*' | grep -q .; then fail_test "sin temporales sueltos"; else pass "sin temporales sueltos"; fi

echo "== 7. grupo optional =="
OPT_BASE="$TMP/opt base"
if bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$OPT_BASE" --agent none --group optional > "$TMP/opt.log" 2>&1; then
  pass "group optional exit 0"
else
  fail_test "group optional exit 0"
fi
assert_file "$OPT_BASE/installed/ui-motion-principles/SKILL.md" "rename ui-motion-principles"
assert_file "$OPT_BASE/installed/beta-root/SKILL.md" "beta-root opcional"
assert_no_file "$OPT_BASE/installed/alpha-root" "optional no instala core"
assert_no_file "$OPT_BASE/skills/alpha" "optional no clona repos core"

echo "== 8. grupo all incluye paid =="
ALL_BASE="$TMP/all base"
if bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$ALL_BASE" --agent none --group all > "$TMP/all.log" 2>&1; then
  pass "group all exit 0"
else
  fail_test "group all exit 0"
fi
assert_file "$ALL_BASE/installed/paid-skill/SKILL.md" "paid incluido en all"
assert_file "$ALL_BASE/installed/alpha-root/SKILL.md" "core incluido en all"
assert_file "$ALL_BASE/skills/gamma/.git/HEAD" "repo paid clonado en all"

echo "== 9. --only =="
ONLY_BASE="$TMP/only base"
if bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$ONLY_BASE" --agent none --only alpha-one > "$TMP/only.log" 2>&1; then
  pass "--only exit 0"
else
  fail_test "--only exit 0"
fi
assert_file "$ONLY_BASE/installed/alpha-one/SKILL.md" "--only instala la skill pedida"
assert_no_file "$ONLY_BASE/installed/alpha-root" "--only no instala otras skills"
assert_no_file "$ONLY_BASE/skills/beta" "--only no clona repos ajenos"

echo "== 10. fallo de repo: tolerante y con resumen =="
BAD="$TMP/badfixtures"
mkdir -p "$BAD"
cp "$FIXTURES/repos.tsv" "$BAD/repos.tsv"
printf 'broken\tfile://%s/origins/missing.git\t%s\tcore\tMIT\tfree\tnone\tbroken\n' "$TMP" "1111111111111111111111111111111111111111" >> "$BAD/repos.tsv"
cp "$FIXTURES/skills.tsv" "$BAD/skills.tsv"
printf 'broken\t.\tbroken-skill\tcore\tbroken\n' >> "$BAD/skills.tsv"
set +e
bash "$INSTALL" --manifest-dir "$BAD" --dir "$TMP/bad base" --agent none > "$TMP/bad.log" 2>&1
bad_code=$?
set -e
if [ "$bad_code" -ne 0 ]; then pass "fallo parcial devuelve != 0"; else fail_test "fallo parcial devuelve != 0"; fi
if grep -q "Instalación completada con" "$TMP/bad.log"; then pass "fallo parcial muestra resumen con fallos"; else fail_test "fallo parcial muestra resumen con fallos"; fi
if grep -q "Framework instalado correctamente" "$TMP/bad.log"; then fail_test "fallo parcial no imprime éxito"; else pass "fallo parcial no imprime éxito"; fi
assert_file "$TMP/bad base/installed/alpha-root/SKILL.md" "fallo parcial instala lo bueno"
assert_no_file "$TMP/bad base/installed/broken-skill" "fallo parcial no instala lo roto"
assert_no_file "$TMP/bad base/.install.lock" "fallo parcial libera lock"

echo "== 11. conflicto no gestionado y --force =="
CONFLICT_BASE="$TMP/conflict base"
CONFLICT_AGENT="$TMP/conflict agent"
mkdir -p "$CONFLICT_AGENT/alpha-root"
printf 'USER CONTENT\n' > "$CONFLICT_AGENT/alpha-root/SKILL.md"
set +e
bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$CONFLICT_BASE" --agent-dir "$CONFLICT_AGENT" > "$TMP/conflict.log" 2>&1
conflict_code=$?
set -e
if [ "$conflict_code" -ne 0 ]; then pass "conflicto no gestionado devuelve != 0"; else fail_test "conflicto no gestionado devuelve != 0"; fi
assert_eq "USER CONTENT" "$(head -1 "$CONFLICT_AGENT/alpha-root/SKILL.md")" "conflicto preserva archivo del usuario"
if bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$CONFLICT_BASE" --agent-dir "$CONFLICT_AGENT" --force > "$TMP/force.log" 2>&1; then
  pass "--force exit 0"
else
  fail_test "--force exit 0"
fi
if head -1 "$CONFLICT_AGENT/alpha-root/SKILL.md" | grep -q -- "---"; then
  pass "--force sobrescribe skill del usuario"
else
  fail_test "--force sobrescribe skill del usuario"
fi

echo "== 12. uninstall =="
mkdir -p "$CONFLICT_AGENT/user-skill"
printf 'keep\n' > "$CONFLICT_AGENT/user-skill/SKILL.md"
if bash "$INSTALL" --manifest-dir "$FIXTURES" --agent-dir "$CONFLICT_AGENT" --uninstall > "$TMP/uninstall.log" 2>&1; then
  pass "--uninstall exit 0"
else
  fail_test "--uninstall exit 0"
fi
assert_no_file "$CONFLICT_AGENT/alpha-root" "uninstall quita skill gestionada"
assert_no_file "$CONFLICT_AGENT/.muse-framework-managed" "uninstall borra lista"
assert_file "$CONFLICT_AGENT/user-skill/SKILL.md" "uninstall conserva skill del usuario"

echo "== 13. upstream avanzó: se mantiene el SHA pinneado =="
ALPHA_NEW_SHA="$(advance_repo alpha SKILL.md "new upstream content")"
PIN_BASE="$TMP/pin base"
if bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$PIN_BASE" --agent none --only alpha-root > "$TMP/pin.log" 2>&1; then
  pass "clone con upstream adelantado exit 0"
else
  fail_test "clone con upstream adelantado exit 0"
fi
assert_eq "$ALPHA_SHA" "$(git -C "$PIN_BASE/skills/alpha" rev-parse HEAD)" "checkout del SHA pinneado (no HEAD remoto)"

echo "== 14. clon sucio divergente: falla sin destruir cambios =="
DIRTY_BASE="$TMP/dirty base"
bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$DIRTY_BASE" --agent none --only alpha-root >/dev/null 2>&1
printf 'LOCAL CHANGE\n' > "$DIRTY_BASE/skills/alpha/LOCAL.txt"
NEW_MANIFEST="$TMP/newfixtures"
mkdir -p "$NEW_MANIFEST"
sed "s/$ALPHA_SHA/$ALPHA_NEW_SHA/" "$FIXTURES/repos.tsv" > "$NEW_MANIFEST/repos.tsv"
cp "$FIXTURES/skills.tsv" "$NEW_MANIFEST/skills.tsv"
set +e
bash "$INSTALL" --manifest-dir "$NEW_MANIFEST" --dir "$DIRTY_BASE" --agent none --only alpha-root > "$TMP/dirty.log" 2>&1
dirty_code=$?
set -e
if [ "$dirty_code" -ne 0 ]; then pass "clon sucio divergente devuelve != 0"; else fail_test "clon sucio divergente devuelve != 0"; fi
assert_file "$DIRTY_BASE/skills/alpha/LOCAL.txt" "clon sucio preserva cambio local"

echo "== 15. lock concurrente =="
LOCK_BASE="$TMP/lock base"
mkdir -p "$LOCK_BASE/.install.lock"
set +e
bash "$INSTALL" --manifest-dir "$FIXTURES" --dir "$LOCK_BASE" --agent none --only alpha-root > "$TMP/lock.log" 2>&1
lock_code=$?
set -e
if [ "$lock_code" -ne 0 ]; then pass "lock ocupado devuelve != 0"; else fail_test "lock ocupado devuelve != 0"; fi
if [ -d "$LOCK_BASE/.install.lock" ]; then pass "lock ajeno no se borra"; else fail_test "lock ajeno no se borra"; fi

echo ""
echo "Resultado: $PASS PASS, $FAIL FAIL"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
exit 0
