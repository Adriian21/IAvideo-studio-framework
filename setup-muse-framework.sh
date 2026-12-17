#!/usr/bin/env bash
# Envoltorio de compatibilidad: delega en scripts/install.sh.
set -euo pipefail

_script_path="${BASH_SOURCE[0]}"
case "$_script_path" in
  */*) _script_dir="${_script_path%/*}" ;;
  *) _script_dir="." ;;
esac
ROOT_DIR="$(cd -- "$_script_dir" && pwd -P)"
unset _script_path _script_dir

if [ ! -f "$ROOT_DIR/scripts/install.sh" ] || [ ! -f "$ROOT_DIR/manifest/repos.tsv" ]; then
  echo "ERROR: este script necesita el repo completo (scripts/install.sh y manifest/)." >&2
  echo "Cloná https://github.com/Adriian21/muse-video-studio-framework y ejecutá bash scripts/install.sh" >&2
  exit 1
fi

exec bash "$ROOT_DIR/scripts/install.sh" "$@"
