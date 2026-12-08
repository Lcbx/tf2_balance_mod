#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
sm="$root/tf2-server/tf/addons/sourcemod"
compiler="$sm/scripting/spcomp64.exe"
server="$root/tf2-server/srcds_win64.exe"
[[ -f "$compiler" && -f "$server" ]] || { echo 'SourceMod or TF2 server is missing; run bash setup-tf2.sh first.' >&2; exit 1; }
mkdir -p "$sm/plugins"
shopt -s nullglob
sources=("$sm/scripting/huntsman_balance.sp")
[[ -f "${sources[0]}" ]] || { echo 'Missing huntsman_balance.sp in SourceMod scripting directory.' >&2; exit 1; }
for source in "${sources[@]}"; do
  name="$(basename "$source" .sp)"
  echo "Compiling $source..."
  # Native Windows programs need Windows-style absolute paths.
  source_win="$(cd "$(dirname "$source")" && pwd -W)/$(basename "$source")"
  output_win="$(cd "$sm/plugins" && pwd -W)/$name.smx"
  "$compiler" "$source_win" -o "$output_win"
done
echo 'Starting the TF2 LAN server...'
cd "$root/tf2-server"
exec ./srcds_win64.exe -console -game tf -insecure +sv_lan 1 +maxplayers 12 +map cp_badlands "$@"
