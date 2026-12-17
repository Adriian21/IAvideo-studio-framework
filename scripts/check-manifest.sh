#!/usr/bin/env bash
# Valida la estructura interna de manifest/repos.tsv y manifest/skills.tsv.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
MANIFEST_DIR="$ROOT_DIR/manifest"

usage() {
  cat <<'EOF'
Uso: scripts/check-manifest.sh [--manifest-dir DIR] [--help]

Valida columnas, SHAs, grupos, IDs únicos y rutas de las skills curadas.
No hace red; no clona repos.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --help|-h)
      usage
      exit 0
      ;;
    --manifest-dir)
      if [ "${2:-}" = "" ]; then
        echo "ERROR: falta el valor para --manifest-dir" >&2
        exit 2
      fi
      MANIFEST_DIR="$2"
      shift 2
      ;;
    *)
      echo "Opción desconocida: $1 (usá --help)" >&2
      exit 2
      ;;
  esac
done

REPOS_TSV="$MANIFEST_DIR/repos.tsv"
SKILLS_TSV="$MANIFEST_DIR/skills.tsv"
errors=0

fail() {
  echo "ERROR: $*" >&2
  errors=$((errors + 1))
}

[ -f "$REPOS_TSV" ] || fail "falta $REPOS_TSV"
[ -f "$SKILLS_TSV" ] || fail "falta $SKILLS_TSV"
if [ "$errors" -gt 0 ]; then
  exit 1
fi

repo_names="$(mktemp "${TMPDIR:-/tmp}/muse-check-repos.XXXXXX")"
trap 'rm -f -- "$repo_names"' EXIT

# repos.tsv: repo, url, sha, group, license, cost, deps, notes (8 columnas)
line_no=0
while IFS= read -r line || [ -n "$line" ]; do
  line_no=$((line_no + 1))
  line="${line%$'\r'}"
  case "$line" in
    ""|\#*) continue ;;
  esac
  if [ "$(printf '%s' "$line" | awk -F'\t' '{print NF}')" -ne 8 ]; then
    fail "repos.tsv:$line_no no tiene 8 columnas separadas por tab"
    continue
  fi
  IFS=$'\t' read -r name url sha group license cost deps notes <<< "$line"
  if ! printf '%s' "$name" | grep -Eq '^[a-z0-9][a-z0-9-]*$'; then
    fail "repos.tsv:$line_no nombre inválido: $name"
  fi
  if ! printf '%s' "$url" | grep -Eq '^(https://|file://)'; then
    fail "repos.tsv:$line_no URL inválida para $name: $url"
  fi
  if ! printf '%s' "$sha" | grep -Eq '^[0-9a-f]{40}$'; then
    fail "repos.tsv:$line_no SHA inválido para $name: $sha"
  fi
  case "$group" in
    core|optional|paid) ;;
    *) fail "repos.tsv:$line_no grupo inválido para $name: $group" ;;
  esac
  if grep -Fxq -- "$name" "$repo_names"; then
    fail "repos.tsv:$line_no repo duplicado: $name"
  else
    printf '%s\n' "$name" >> "$repo_names"
  fi
  [ -n "$license" ] || fail "repos.tsv:$line_no licencia vacía para $name"
  [ -n "$cost" ] || fail "repos.tsv:$line_no costo vacío para $name"
done < "$REPOS_TSV"

# skills.tsv: repo, subpath, install_as, group, notes (5 columnas)
skill_ids="$(mktemp "${TMPDIR:-/tmp}/muse-check-skills.XXXXXX")"
trap 'rm -f -- "$repo_names" "$skill_ids"' EXIT
line_no=0
count=0
while IFS= read -r line || [ -n "$line" ]; do
  line_no=$((line_no + 1))
  line="${line%$'\r'}"
  case "$line" in
    ""|\#*) continue ;;
  esac
  if [ "$(printf '%s' "$line" | awk -F'\t' '{print NF}')" -ne 5 ]; then
    fail "skills.tsv:$line_no no tiene 5 columnas separadas por tab"
    continue
  fi
  IFS=$'\t' read -r repo subpath install_as group notes <<< "$line"
  count=$((count + 1))
  if [ "$repo" = "@curated" ]; then
    if [ ! -f "$ROOT_DIR/curated/$subpath/SKILL.md" ]; then
      fail "skills.tsv:$line_no skill curada sin SKILL.md: curated/$subpath"
    fi
  else
    if ! grep -Fxq -- "$repo" "$repo_names"; then
      fail "skills.tsv:$line_no repo desconocido: $repo"
    fi
  fi
  case "$subpath" in
    /*|*..*) fail "skills.tsv:$line_no subpath inválido: $subpath" ;;
  esac
  if ! printf '%s' "$install_as" | grep -Eq '^[a-z0-9][a-z0-9-]*$'; then
    fail "skills.tsv:$line_no install_as inválido: $install_as"
  fi
  if grep -Fxq -- "$install_as" "$skill_ids"; then
    fail "skills.tsv:$line_no install_as duplicado: $install_as"
  else
    printf '%s\n' "$install_as" >> "$skill_ids"
  fi
  case "$group" in
    core|optional|paid) ;;
    *) fail "skills.tsv:$line_no grupo inválido para $install_as: $group" ;;
  esac
done < "$SKILLS_TSV"

if [ "$errors" -gt 0 ]; then
  echo "Manifiesto inválido: $errors error(es)." >&2
  exit 1
fi

repos_count="$(wc -l < "$repo_names" | tr -d ' ')"
echo "Manifiesto OK: $repos_count repos, $count skills."
awk -F'\t' '!/^#/ && NF==5 {c[$4]++} END {for (g in c) printf "  %s: %d skills\n", g, c[g]}' "$SKILLS_TSV" | sort
