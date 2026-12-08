#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
[[ -d sourcemod/.git ]] || { echo 'Missing sourcemod checkout.' >&2; exit 1; }
[[ -f tf2-server/srcds_win64.exe ]] || { echo 'Missing 64-bit TF2 server.' >&2; exit 1; }
sm_dir=tf2-server/tf/addons/sourcemod
[[ ! -e tf2-server/tf/addons/metamod/sourcemod.vdf ]] || { echo 'SourceMod registration already exists; refusing to overwrite it.' >&2; exit 1; }
# A fresh checkout contains our source under scripting. Refuse other pre-existing
# files so an incomplete installation is never silently overwritten.
if [[ -d "$sm_dir" ]]; then
  unexpected=$(find "$sm_dir" -type f ! -path "$sm_dir/scripting/huntsman_balance.sp" -print -quit)
  [[ -z "$unexpected" ]] || { echo "Existing SourceMod file found: $unexpected; inspect before retrying." >&2; exit 1; }
elif [[ -e "$sm_dir" ]]; then
  echo "Unexpected path: $sm_dir" >&2; exit 1
fi
[[ ! -e sourcemod/build-tf2 ]] || { echo 'sourcemod/build-tf2 already exists; inspect it before retrying.' >&2; exit 1; }

git -C sourcemod submodule update --init --recursive --depth 1
clone_dep() {
  local dir="$1" branch="$2" url="$3"
  if [[ -e "$dir" ]]; then
    [[ -d "$dir/.git" ]] || { echo "$dir exists but is not a Git checkout." >&2; exit 1; }
    echo "Using existing checkout: $dir"
  else
    git clone --depth 1 --branch "$branch" --recurse-submodules --shallow-submodules "$url" "$dir"
  fi
}
clone_dep mmsource-1.12 1.12-dev https://github.com/alliedmodders/metamod-source.git
clone_dep hl2sdk-tf2 tf2 https://github.com/alliedmodders/hl2sdk.git
clone_dep ambuild master https://github.com/alliedmodders/ambuild.git

[[ -f .sourcemod-build-env/Scripts/python.exe ]] || python -m venv .sourcemod-build-env
"$root/.sourcemod-build-env/Scripts/python.exe" -m pip install "$root/ambuild"
mkdir sourcemod/build-tf2
cd sourcemod/build-tf2
# Windows-native Python needs Windows paths for options with embedded '='.
winroot="$(cd "$root" && pwd -W)"
"$root/.sourcemod-build-env/Scripts/python.exe" ../configure.py --enable-optimize --disable-auto-versioning --no-mysql --sdks=tf2 --targets=x86_64 "--mms-path=$winroot/mmsource-1.12" "--hl2sdk-root=$winroot"
"$root/.sourcemod-build-env/Scripts/ambuild.exe"

package="$root/sourcemod/build-tf2/package"
[[ -d "$package/addons/sourcemod" && -f "$package/addons/metamod/sourcemod.vdf" ]] || { echo 'Expected SourceMod build output is missing.' >&2; exit 1; }
mkdir -p "$root/$sm_dir"
cp -Rn "$package/addons/sourcemod/." "$root/$sm_dir/"
cp "$package/addons/metamod/sourcemod.vdf" "$root/tf2-server/tf/addons/metamod/"
if [[ ! -e "$root/tf2-server/tf/cfg/sourcemod" ]]; then
  cp -R "$package/cfg/sourcemod" "$root/tf2-server/tf/cfg/"
fi
echo 'SourceMod installed. Start the server and run meta list and sm version.'
