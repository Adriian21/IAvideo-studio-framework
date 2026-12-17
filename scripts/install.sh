#!/usr/bin/env bash
# Muse Video Studio Framework — instalador
# Clona repos pinneados por SHA, instala skills curadas y las copia al agente.
set -euo pipefail

_script_path="${BASH_SOURCE[0]}"
case "$_script_path" in
  */*) _script_dir="${_script_path%/*}" ;;
  *) _script_dir="." ;;
esac
SCRIPT_DIR="$(cd -- "$_script_dir" && pwd -P)"
ROOT_DIR="$(cd -- "$SCRIPT_DIR/.." && pwd -P)"
unset _script_path _script_dir

BASE_DIR=""
MANIFEST_DIR="$ROOT_DIR/manifest"
AGENT_CHOICE="auto"
AGENT_DIR_OVERRIDE=""
GROUP_LIST=""
ONLY_LIST=""
DRY_RUN=0
FORCE=0
UNINSTALL=0
AGENT_FLAG_SET=0
AGENT_DIR_FLAG_SET=0
TMP_DIR=""
LOCK_OWNED=0
LOCK_DIR=""
MANAGED_FILE=""
SKILLS_DIR=""
INSTALLED_DIR=""

usage() {
  cat <<'EOF'
Uso: scripts/install.sh [opciones]

Clona los repositorios de skills en un SHA fijo, instala las skills curadas en
una carpeta plana y las copia a la carpeta de skills de tu agente.

Opciones:
  --dir DIR            Carpeta base (default: ${XDG_DATA_HOME:-$HOME/.local/share}/muse-framework)
  --agent NAME         opencode | claude | auto | none (default: auto)
  --agent-dir DIR      Copia las skills directamente en DIR (ignora --agent)
  --group LIST         core (default) | optional | paid | all; acepta coma y repetición
  --only NAMES         Instala solo repos/skills indicados (coma); ignora --group
  --manifest-dir DIR   Carpeta con repos.tsv y skills.tsv (default: ./manifest)
  --force              Sobrescribe skills del agente no gestionadas por este instalador
  --dry-run            Muestra el plan sin crear ni modificar archivos
  --uninstall          Quita del agente las skills gestionadas por este instalador
  --help, -h           Muestra esta ayuda

Grupos:
  core      Skills gratis y portables para producir video (default)
  optional  Skills gratis pero pesadas, con deps o avisos (cinewright, last30days, Remotion, etc.)
  paid      Skills que requieren una API key paga (social-media-research-skills)
  all       core + optional + paid

Ejemplos:
  bash scripts/install.sh --dry-run
  bash scripts/install.sh --agent opencode
  bash scripts/install.sh --dir "/ruta/con espacios" --group optional
  bash scripts/install.sh --only universal-video-skills,motion-design-render
  bash scripts/install.sh --uninstall
EOF
}

die() {
  echo "ERROR: $*" >&2
  exit 1
}

warn() {
  echo "AVISO: $*" >&2
}

cleanup() {
  if [ -n "$TMP_DIR" ] && [ -d "$TMP_DIR" ]; then
    rm -rf -- "$TMP_DIR"
  fi
  if [ "$LOCK_OWNED" = "1" ] && [ -n "$LOCK_DIR" ] && [ -d "$LOCK_DIR" ]; then
    rmdir -- "$LOCK_DIR" 2>/dev/null || true
  fi
}
trap cleanup EXIT

require_value() {
  local option="$1"
  local value="${2:-}"
  if [ -z "$value" ]; then
    die "Falta el valor para $option"
  fi
}

add_group_list() {
  local input="$1" item
  local IFS=','
  for item in $input; do
    item="${item//[[:space:]]/}"
    [ -n "$item" ] || continue
    case "$item" in
      all)
        GROUP_LIST="${GROUP_LIST:+$GROUP_LIST,}core,optional,paid"
        ;;
      core|optional|paid)
        GROUP_LIST="${GROUP_LIST:+$GROUP_LIST,}$item"
        ;;
      *)
        die "Grupo inválido: $item (usá core, optional, paid o all)"
        ;;
    esac
  done
}

parse_args() {
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --help|-h)
        usage
        exit 0
        ;;
      --dir)
        require_value "$1" "${2:-}"
        BASE_DIR="$2"
        shift 2
        ;;
      --agent)
        require_value "$1" "${2:-}"
        case "$2" in
          opencode|claude|auto|none) AGENT_CHOICE="$2" ;;
          *) die "Agente inválido: $2 (usá opencode, claude, auto o none)" ;;
        esac
        AGENT_FLAG_SET=1
        shift 2
        ;;
      --agent-dir)
        require_value "$1" "${2:-}"
        AGENT_DIR_OVERRIDE="$2"
        AGENT_DIR_FLAG_SET=1
        shift 2
        ;;
      --group)
        require_value "$1" "${2:-}"
        add_group_list "$2"
        shift 2
        ;;
      --only)
        require_value "$1" "${2:-}"
        if [ -n "$ONLY_LIST" ]; then
          ONLY_LIST="$ONLY_LIST,$2"
        else
          ONLY_LIST="$2"
        fi
        shift 2
        ;;
      --manifest-dir)
        require_value "$1" "${2:-}"
        MANIFEST_DIR="$2"
        shift 2
        ;;
      --force)
        FORCE=1
        shift
        ;;
      --dry-run)
        DRY_RUN=1
        shift
        ;;
      --uninstall)
        UNINSTALL=1
        shift
        ;;
      *)
        die "Opción desconocida: $1 (usá --help)"
        ;;
    esac
  done

  if [ "$AGENT_FLAG_SET" = "1" ] && [ "$AGENT_DIR_FLAG_SET" = "1" ]; then
    die "Usá --agent o --agent-dir, no ambos"
  fi
  if [ -z "$GROUP_LIST" ]; then
    GROUP_LIST="core"
  fi
  if [ -z "$BASE_DIR" ]; then
    if [ -n "${XDG_DATA_HOME:-}" ]; then
      BASE_DIR="$XDG_DATA_HOME/muse-framework"
    elif [ -n "${HOME:-}" ]; then
      BASE_DIR="$HOME/.local/share/muse-framework"
    else
      die "HOME no está definido; pasá --dir explícito"
    fi
  fi
  if [ -z "${HOME:-}" ] && [ "$AGENT_DIR_FLAG_SET" != "1" ] && [ "$AGENT_CHOICE" != "none" ]; then
    die "HOME no está definido; pasá --agent-dir o --agent none"
  fi
}

csv_contains() {
  local csv="$1" needle="$2"
  case ",$csv," in
    *",$needle,"*) return 0 ;;
    *) return 1 ;;
  esac
}

is_managed() {
  local id="$1" line
  [ -n "$MANAGED_FILE" ] && [ -f "$MANAGED_FILE" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    if [ "$line" = "$id" ]; then
      return 0
    fi
  done < "$MANAGED_FILE"
  return 1
}

add_managed() {
  local id="$1"
  if [ -z "$MANAGED_FILE" ]; then
    return 0
  fi
  if ! is_managed "$id"; then
    printf '%s\n' "$id" >> "$MANAGED_FILE"
  fi
}

resolve_agent_dir() {
  local home_dir="${HOME:-}"
  local xdg_config="${XDG_CONFIG_HOME:-$home_dir/.config}"
  if [ "$AGENT_DIR_FLAG_SET" = "1" ]; then
    AGENT_DIR="$AGENT_DIR_OVERRIDE"
    AGENT_LABEL="agent-dir"
    return 0
  fi
  case "$AGENT_CHOICE" in
    opencode)
      AGENT_DIR="$xdg_config/opencode/skills"
      AGENT_LABEL="opencode"
      ;;
    claude)
      AGENT_DIR="$home_dir/.claude/skills"
      AGENT_LABEL="claude"
      ;;
    none)
      AGENT_DIR=""
      AGENT_LABEL="none"
      ;;
    auto)
      if [ -d "$xdg_config/opencode" ]; then
        AGENT_DIR="$xdg_config/opencode/skills"
        AGENT_LABEL="opencode"
      elif [ -d "$home_dir/.claude" ]; then
        AGENT_DIR="$home_dir/.claude/skills"
        AGENT_LABEL="claude"
      else
        AGENT_DIR=""
        AGENT_LABEL="none"
      fi
      ;;
  esac
}

validate_skill_tree() {
  local source_dir="$1"
  local skill_id="$2"
  if [ ! -f "$source_dir/SKILL.md" ]; then
    warn "La skill '$skill_id' no tiene SKILL.md en $source_dir"
    return 1
  fi
  if [ -n "$(find "$source_dir" -type l 2>/dev/null)" ]; then
    warn "La skill '$skill_id' contiene symlinks; se rechaza por seguridad"
    return 1
  fi
  return 0
}

copy_tree() {
  local source_dir="$1" dest_dir="$2"
  local parent base tmp_dest
  parent="$(dirname -- "$dest_dir")"
  base="$(basename -- "$dest_dir")"
  mkdir -p -- "$parent"
  tmp_dest="$parent/.${base}.tmp-$$"
  rm -rf -- "$tmp_dest"
  mkdir -p -- "$tmp_dest"
  if ! cp -R -- "$source_dir/." "$tmp_dest/"; then
    rm -rf -- "$tmp_dest"
    warn "No se pudo copiar $source_dir"
    return 1
  fi
  rm -rf -- "$tmp_dest/.git"
  rm -rf -- "$dest_dir"
  if ! mv -- "$tmp_dest" "$dest_dir"; then
    rm -rf -- "$tmp_dest"
    warn "No se pudo mover la copia a $dest_dir"
    return 1
  fi
  return 0
}

ensure_repo() {
  local repo="$1" url="$2" sha="$3"
  local dest="$SKILLS_DIR/$repo"
  local tmp_clone="$SKILLS_DIR/.tmp-$repo-$$"
  local head=""
  local dirty=""

  if [ -d "$dest/.git" ]; then
    head="$(git -C "$dest" rev-parse HEAD 2>/dev/null || true)"
    if [ "$head" = "$sha" ]; then
      echo "  = $repo @ ${sha:0:7}"
      REPO_OK=$((REPO_OK + 1))
      return 0
    fi
    dirty="$(git -C "$dest" status --porcelain 2>/dev/null || true)"
    if [ -n "$dirty" ]; then
      warn "  ! $repo tiene cambios locales y HEAD no coincide con el SHA pinneado; se omite"
      REPO_FAILS=$((REPO_FAILS + 1))
      return 1
    fi
    echo "  ↻ $repo -> ${sha:0:7}"
    if ! git -C "$dest" fetch --depth 1 origin "$sha" >/dev/null 2>&1; then
      if ! git -C "$dest" fetch origin "$sha" >/dev/null 2>&1; then
        warn "  ! No se pudo obtener $repo en $sha"
        REPO_FAILS=$((REPO_FAILS + 1))
        return 1
      fi
    fi
    if ! git -C "$dest" checkout --detach -q FETCH_HEAD; then
      warn "  ! No se pudo hacer checkout del SHA pinneado en $repo"
      REPO_FAILS=$((REPO_FAILS + 1))
      return 1
    fi
    head="$(git -C "$dest" rev-parse HEAD 2>/dev/null || true)"
    if [ "$head" != "$sha" ]; then
      warn "  ! $repo quedó en $head en lugar de $sha"
      REPO_FAILS=$((REPO_FAILS + 1))
      return 1
    fi
    REPO_OK=$((REPO_OK + 1))
    return 0
  fi

  if [ -e "$dest" ]; then
    warn "  ! $dest existe y no es un clon git; se omite (mové o borrá esa carpeta)"
    REPO_FAILS=$((REPO_FAILS + 1))
    return 1
  fi

  echo "  ↓ $repo @ ${sha:0:7}"
  rm -rf -- "$tmp_clone"
  if ! mkdir -p -- "$tmp_clone"; then
    warn "  ! No se pudo crear el directorio temporal para $repo"
    REPO_FAILS=$((REPO_FAILS + 1))
    return 1
  fi
  if ! git -C "$tmp_clone" init -q; then
    rm -rf -- "$tmp_clone"
    warn "  ! No se pudo inicializar el repo $repo"
    REPO_FAILS=$((REPO_FAILS + 1))
    return 1
  fi
  if ! git -C "$tmp_clone" remote add origin "$url"; then
    rm -rf -- "$tmp_clone"
    warn "  ! URL inválida para $repo: $url"
    REPO_FAILS=$((REPO_FAILS + 1))
    return 1
  fi
  if ! git -C "$tmp_clone" fetch --depth 1 origin "$sha" >/dev/null 2>&1; then
    if ! git -C "$tmp_clone" fetch origin "$sha" >/dev/null 2>&1; then
      rm -rf -- "$tmp_clone"
      warn "  ! No se pudo clonar $repo en el SHA $sha ($url)"
      REPO_FAILS=$((REPO_FAILS + 1))
      return 1
    fi
  fi
  if ! git -C "$tmp_clone" checkout --detach -q FETCH_HEAD; then
    rm -rf -- "$tmp_clone"
    warn "  ! No se pudo hacer checkout del SHA pinneado en $repo"
    REPO_FAILS=$((REPO_FAILS + 1))
    return 1
  fi
  head="$(git -C "$tmp_clone" rev-parse HEAD 2>/dev/null || true)"
  if [ "$head" != "$sha" ]; then
    rm -rf -- "$tmp_clone"
    warn "  ! $repo quedó en $head en lugar de $sha"
    REPO_FAILS=$((REPO_FAILS + 1))
    return 1
  fi
  if ! mv -- "$tmp_clone" "$dest"; then
    rm -rf -- "$tmp_clone"
    warn "  ! No se pudo mover el clon a $dest"
    REPO_FAILS=$((REPO_FAILS + 1))
    return 1
  fi
  REPO_OK=$((REPO_OK + 1))
  return 0
}

install_one_skill() {
  local repo="$1" subpath="$2" install_as="$3"
  local source_dir target_flat target_agent

  if [ "$repo" = "@curated" ]; then
    source_dir="$ROOT_DIR/curated/$subpath"
  elif [ "$subpath" = "." ]; then
    source_dir="$SKILLS_DIR/$repo"
  else
    source_dir="$SKILLS_DIR/$repo/$subpath"
  fi

  if [ ! -d "$source_dir" ]; then
    warn "No existe la ruta de la skill $install_as: $source_dir"
    SKILL_FAILS=$((SKILL_FAILS + 1))
    return 1
  fi
  if ! validate_skill_tree "$source_dir" "$install_as"; then
    SKILL_FAILS=$((SKILL_FAILS + 1))
    return 1
  fi

  target_flat="$INSTALLED_DIR/$install_as"
  if [ "$DRY_RUN" = "1" ]; then
    echo "  [dry-run] copiaría $install_as -> $target_flat"
    SKILL_OK=$((SKILL_OK + 1))
    return 0
  fi
  if [ -n "$AGENT_DIR" ]; then
    target_agent="$AGENT_DIR/$install_as"
    if [ -e "$target_agent" ] && ! is_managed "$install_as" && [ "$FORCE" != "1" ]; then
      warn "La skill '$install_as' ya existe en $AGENT_DIR y no fue instalada por este framework; se omite (usá --force para sobrescribir)"
      SKILL_FAILS=$((SKILL_FAILS + 1))
      return 1
    fi
  fi
  if ! copy_tree "$source_dir" "$target_flat"; then
    SKILL_FAILS=$((SKILL_FAILS + 1))
    return 1
  fi

  if [ -n "$AGENT_DIR" ]; then
    if ! copy_tree "$source_dir" "$target_agent"; then
      SKILL_FAILS=$((SKILL_FAILS + 1))
      return 1
    fi
    add_managed "$install_as"
  fi

  SKILL_OK=$((SKILL_OK + 1))
  echo "  ✓ $install_as"
  return 0
}

run_uninstall() {
  local line target count=0
  if [ -z "$AGENT_DIR" ]; then
    die "No hay carpeta de agente para desinstalar (definí --agent o --agent-dir)"
  fi
  MANAGED_FILE="$AGENT_DIR/.muse-framework-managed"
  if [ ! -f "$MANAGED_FILE" ]; then
    echo "No hay skills gestionadas por este instalador en $AGENT_DIR"
    return 0
  fi
  if [ "$DRY_RUN" = "1" ]; then
    while IFS= read -r line || [ -n "$line" ]; do
      [ -n "$line" ] || continue
      echo "  [dry-run] quitaría $AGENT_DIR/$line"
      count=$((count + 1))
    done < "$MANAGED_FILE"
    echo "Total a quitar: $count"
    return 0
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    [ -n "$line" ] || continue
    case "$line" in
      */*|.*|"")
        warn "Entrada inválida en la lista de gestionadas: '$line'; se ignora"
        continue
        ;;
    esac
    target="$AGENT_DIR/$line"
    if [ -d "$target" ]; then
      rm -rf -- "$target"
      count=$((count + 1))
      echo "  - $line"
    fi
  done < "$MANAGED_FILE"
  rm -f -- "$MANAGED_FILE"
  echo "Skills gestionadas quitadas de $AGENT_DIR: $count"
  return 0
}

main() {
  parse_args "$@"

  if [ ! -f "$MANIFEST_DIR/repos.tsv" ] || [ ! -f "$MANIFEST_DIR/skills.tsv" ]; then
    die "No se encontraron manifest/repos.tsv y manifest/skills.tsv en $MANIFEST_DIR"
  fi

  resolve_agent_dir
  SKILLS_DIR="$BASE_DIR/skills"
  INSTALLED_DIR="$BASE_DIR/installed"

  if [ "$UNINSTALL" = "1" ]; then
    MANAGED_FILE=""
    run_uninstall
    exit 0
  fi

  if [ "$DRY_RUN" != "1" ]; then
    command -v git >/dev/null 2>&1 || die "git es requerido y no está en PATH"
  fi
  if [ "$DRY_RUN" = "1" ]; then
    command -v git >/dev/null 2>&1 || warn "git no está en PATH; en una corrida real fallaría"
  fi

  TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/muse-install.XXXXXX")"
  local selected_skills="$TMP_DIR/skills.selected"
  local selected_repos="$TMP_DIR/repos.selected"
  local repo_rows="$TMP_DIR/repo.rows"
  local selected_repo_list="$TMP_DIR/repo.list"
  local selected_ids="$TMP_DIR/ids.list"
  : > "$selected_skills"
  : > "$repo_rows"
  : > "$selected_repo_list"
  : > "$selected_ids"

  local line repo subpath install_as sgroup snote
  while IFS= read -r line || [ -n "$line" ]; do
    if [ -z "$line" ]; then
      continue
    fi
    case "$line" in
      \#*) continue ;;
    esac
    IFS=$'\t' read -r repo subpath install_as sgroup snote <<< "$line"
    if [ -z "${repo:-}" ] || [ -z "${subpath:-}" ] || [ -z "${install_as:-}" ] || [ -z "${sgroup:-}" ]; then
      die "Fila inválida en skills.tsv: $line"
    fi
    if [ -n "$ONLY_LIST" ]; then
      if ! csv_contains "$ONLY_LIST" "$repo" && ! csv_contains "$ONLY_LIST" "$install_as"; then
        continue
      fi
    else
      if ! csv_contains "$GROUP_LIST" "$sgroup"; then
        continue
      fi
    fi
    if [ -f "$selected_ids" ]; then
      while IFS= read -r existing || [ -n "$existing" ]; do
        if [ "$existing" = "$install_as" ]; then
          die "ID de skill duplicado en la selección: $install_as"
        fi
      done < "$selected_ids"
    fi
    printf '%s\n' "$install_as" >> "$selected_ids"
    printf '%s\t%s\t%s\t%s\n' "$repo" "$subpath" "$install_as" "$snote" >> "$selected_skills"
    if [ "$repo" != "@curated" ]; then
      local found_repo=0
      if [ -s "$selected_repo_list" ]; then
        while IFS= read -r existing || [ -n "$existing" ]; do
          if [ "$existing" = "$repo" ]; then
            found_repo=1
            break
          fi
        done < "$selected_repo_list"
      fi
      if [ "$found_repo" = "0" ]; then
        printf '%s\n' "$repo" >> "$selected_repo_list"
      fi
    fi
  done < "$MANIFEST_DIR/skills.tsv"

  if [ ! -s "$selected_skills" ]; then
    die "No hay skills seleccionadas para grupos '$GROUP_LIST' o filtro '$ONLY_LIST'"
  fi

  local repo_name
  if [ -s "$selected_repo_list" ]; then
    while IFS= read -r repo_name || [ -n "$repo_name" ]; do
      local repo_found=0
      while IFS= read -r line || [ -n "$line" ]; do
        if [ -z "$line" ]; then
          continue
        fi
        case "$line" in
          \#*) continue ;;
        esac
        IFS=$'\t' read -r r_name r_url r_sha r_group r_license r_cost r_deps r_notes <<< "$line"
        if [ "$r_name" = "$repo_name" ]; then
          printf '%s\t%s\t%s\t%s\n' "$r_name" "$r_url" "$r_sha" "$r_group" >> "$repo_rows"
          repo_found=1
          break
        fi
      done < "$MANIFEST_DIR/repos.tsv"
      if [ "$repo_found" = "0" ]; then
        die "El repo '$repo_name' usado por skills.tsv no existe en repos.tsv"
      fi
    done < "$selected_repo_list"
  fi

  echo "Muse Video Studio Framework — plan de instalación"
  echo "  Carpeta base: $BASE_DIR"
  echo "  Grupos: $GROUP_LIST$([ -n "$ONLY_LIST" ] && printf ' (--only %s)' "$ONLY_LIST")"
  echo "  Agente: $AGENT_LABEL$([ -n "$AGENT_DIR" ] && printf ' -> %s' "$AGENT_DIR")"
  echo "  Repos a sincronizar: $(wc -l < "$selected_repo_list" | tr -d ' ')"
  echo "  Skills a instalar: $(wc -l < "$selected_skills" | tr -d ' ')"
  echo ""

  if [ "$DRY_RUN" = "1" ]; then
    echo "=== Repos (dry-run) ==="
    if [ -s "$repo_rows" ]; then
      while IFS=$'\t' read -r r_name r_url r_sha r_group || [ -n "${r_name:-}" ]; do
        [ -n "${r_name:-}" ] || continue
        if [ -d "$BASE_DIR/skills/$r_name/.git" ]; then
          echo "  [dry-run] verificaría/actualizaría $r_name @ ${r_sha:0:7}"
        else
          echo "  [dry-run] clonaría $r_name @ ${r_sha:0:7} desde $r_url"
        fi
      done < "$repo_rows"
    else
      echo "  (ninguno: solo skills curadas locales)"
    fi
    echo ""
    echo "=== Skills (dry-run) ==="
    while IFS=$'\t' read -r repo subpath install_as snote || [ -n "${install_as:-}" ]; do
      [ -n "${install_as:-}" ] || continue
      if [ "$repo" = "@curated" ]; then
        echo "  [dry-run] instalaría $install_as (curada: curated/$subpath)"
      else
        echo "  [dry-run] instalaría $install_as ($repo:$subpath)"
      fi
    done < "$selected_skills"
    echo ""
    echo "Dry-run: no se modificó nada."
    exit 0
  fi

  mkdir -p -- "$BASE_DIR" || die "No se pudo crear la carpeta base: $BASE_DIR"
  BASE_DIR="$(cd -- "$BASE_DIR" && pwd -P)"
  SKILLS_DIR="$BASE_DIR/skills"
  INSTALLED_DIR="$BASE_DIR/installed"
  LOCK_DIR="$BASE_DIR/.install.lock"

  if ! mkdir -- "$LOCK_DIR" 2>/dev/null; then
    die "Hay otra instalación en curso (o quedó un lock viejo en $LOCK_DIR); si no hay otro proceso, borrá ese directorio"
  fi
  LOCK_OWNED=1
  mkdir -p -- "$SKILLS_DIR" "$INSTALLED_DIR"
  if [ -n "$AGENT_DIR" ]; then
    mkdir -p -- "$AGENT_DIR"
    MANAGED_FILE="$AGENT_DIR/.muse-framework-managed"
    if [ ! -f "$MANAGED_FILE" ]; then
      : > "$MANAGED_FILE"
    fi
  fi

  REPO_OK=0
  REPO_FAILS=0
  SKILL_OK=0
  SKILL_FAILS=0

  echo "=== Sincronizando repos (SHA pinneado) ==="
  if [ -s "$repo_rows" ]; then
    while IFS=$'\t' read -r r_name r_url r_sha r_group || [ -n "${r_name:-}" ]; do
      [ -n "${r_name:-}" ] || continue
      if ensure_repo "$r_name" "$r_url" "$r_sha"; then
        printf '%s\tok\n' "$r_name" >> "$TMP_DIR/repo.status"
      else
        printf '%s\tfail\n' "$r_name" >> "$TMP_DIR/repo.status"
      fi
    done < "$repo_rows"
  fi
  echo ""

  echo "=== Instalando skills ==="
  local repo_status
  while IFS=$'\t' read -r repo subpath install_as snote || [ -n "${install_as:-}" ]; do
    [ -n "${install_as:-}" ] || continue
    if [ "$repo" != "@curated" ]; then
      repo_status="$(awk -F'\t' -v r="$repo" '$1==r {print $2; exit}' "$TMP_DIR/repo.status" 2>/dev/null || true)"
      if [ "$repo_status" != "ok" ]; then
        warn "Se omite $install_as porque el repo $repo no se pudo sincronizar"
        SKILL_FAILS=$((SKILL_FAILS + 1))
        continue
      fi
    fi
    if [ "$DRY_RUN" = "1" ]; then
      install_one_skill "$repo" "$subpath" "$install_as" || true
    else
      install_one_skill "$repo" "$subpath" "$install_as" || true
    fi
  done < "$selected_skills"
  echo ""

  local total_fails=$((REPO_FAILS + SKILL_FAILS))
  echo "=== Resumen ==="
  echo "  Repos OK: $REPO_OK / $((REPO_OK + REPO_FAILS))"
  echo "  Skills OK: $SKILL_OK / $((SKILL_OK + SKILL_FAILS))"
  echo "  Fallos: $total_fails"
  echo "  Skills planas: $INSTALLED_DIR"
  if [ -n "$AGENT_DIR" ]; then
    echo "  Skills del agente ($AGENT_LABEL): $AGENT_DIR"
  fi
  echo ""

  if [ "$total_fails" -gt 0 ]; then
    echo "Instalación completada con $total_fails fallo(s). Revisá los avisos de arriba." >&2
    exit 1
  fi

  echo "Framework instalado correctamente."
  if [ -z "$AGENT_DIR" ]; then
    echo "No se detectó agente; las skills quedaron en $INSTALLED_DIR."
    echo "Para copiarlas a OpenCode: bash scripts/install.sh --agent opencode"
  else
    echo "Reiniciá tu agente ($AGENT_LABEL) para que descubra las skills."
  fi
  echo "Probá con el skill motion-design-render o consultá README.md."
}

main "$@"
