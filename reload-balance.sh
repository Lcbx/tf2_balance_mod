#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
sm="$root/tf2-server/tf/addons/sourcemod"
compiler="$sm/scripting/spcomp64.exe"
[[ $# -eq 0 || ( $# -eq 1 && "$1" == --build-only ) ]] || { echo 'Usage: bash reload-balance.sh [--build-only]' >&2; exit 1; }
[[ -f "$compiler" ]] || { echo 'SourceMod compiler is missing; run bash setup-tf2.sh first.' >&2; exit 1; }
shopt -s nullglob
sources=("$sm"/scripting/balance/*.sp)
(( ${#sources[@]} > 0 )) || { echo 'No balance plugins found in SourceMod scripting/balance.' >&2; exit 1; }
mkdir -p "$sm/plugins"
names=()
for source in "${sources[@]}"; do
  name="$(basename "$source" .sp)"
  [[ "$name" =~ ^[A-Za-z_][A-Za-z0-9_-]*$ ]] || { echo "Unsupported plugin filename: $name.sp" >&2; exit 1; }
  names+=("$name")
  echo "Compiling $name.sp..."
  source_win="$(cd "$(dirname "$source")" && pwd -W)/$name.sp"
  output_win="$(cd "$sm/plugins" && pwd -W)/$name.smx"
  include_win="$(cd "$sm/scripting/include" && pwd -W)"
  "$compiler" "$source_win" -i "$include_win" -o "$output_win"
done
if [[ ${1:-} != --build-only ]]; then
  python "$root/reload-balance.py" "${names[@]}"
fi
