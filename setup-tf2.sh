#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
for tool in git curl tar python; do
  command -v "$tool" >/dev/null || { echo "Missing required tool: $tool" >&2; exit 1; }
done
mkdir -p steamcmd tf2-server setup-downloads

if [[ ! -f steamcmd/steamcmd.exe ]]; then
  echo 'Downloading SteamCMD...'
  curl -fL --retry 3 -o setup-downloads/steamcmd.zip https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip
  tar -xf setup-downloads/steamcmd.zip -C steamcmd
fi

if [[ ! -f tf2-server/srcds_win64.exe || ! -f tf2-server/tf/steam.inf ]]; then
  echo 'Installing the TF2 dedicated server. This can take a while...'
  server_dir="$(cd tf2-server && pwd -W)"
  installed=false
  for attempt in 1 2; do
    echo "SteamCMD attempt $attempt of 2"
    # SteamCMD's output includes the success marker even on some error paths.
    if ./steamcmd/steamcmd.exe +force_install_dir "$server_dir" +login anonymous +app_update 232250 validate +quit 2>&1 | tee setup-downloads/steamcmd-install.log; then
      if grep -Fq "Success! App '232250' fully installed" setup-downloads/steamcmd-install.log && [[ -f tf2-server/srcds_win64.exe && -f tf2-server/tf/steam.inf ]]; then
        installed=true
        break
      fi
    fi
  done
  "$installed" || { echo 'SteamCMD did not complete the server installation; check its output and retry.' >&2; exit 1; }
else
  echo 'TF2 server already installed; skipping SteamCMD.'
fi

metamod=tf2-server/tf/addons/metamod
if [[ -f "$metamod/bin/win64/server.dll" && -f tf2-server/tf/addons/metamod_x64.vdf ]]; then
  echo 'Metamod already installed; skipping.'
elif [[ -e "$metamod" || -e tf2-server/tf/addons/metamod_x64.vdf ]]; then
  echo 'Metamod appears partially installed; inspect tf2-server/tf/addons before retrying.' >&2
  exit 1
else
  echo 'Installing Metamod:Source 1.12.0.1231...'
  curl -fL --retry 3 -o setup-downloads/metamod.zip https://github.com/alliedmodders/metamod-source/releases/download/1.12.0.1231/mmsource-1.12.0-git1231-windows.zip
  tar -xf setup-downloads/metamod.zip -C tf2-server/tf
  [[ -f "$metamod/bin/win64/server.dll" && -f tf2-server/tf/addons/metamod_x64.vdf ]] || { echo 'Metamod archive was incomplete.' >&2; exit 1; }
fi

if [[ ! -e sourcemod ]]; then
  git clone --depth 1 --branch master https://github.com/alliedmodders/sourcemod.git sourcemod
elif [[ ! -d sourcemod/.git ]]; then
  echo 'sourcemod exists but is not a Git checkout.' >&2
  exit 1
fi

if [[ -f tf2-server/tf/addons/metamod/sourcemod.vdf && -f tf2-server/tf/addons/sourcemod/scripting/spcomp64.exe && -f tf2-server/tf/addons/sourcemod/bin/sourcemod_mm.x64.dll ]]; then
  echo 'SourceMod already installed; skipping build.'
else
  bash "$root/compile-sourcemod-tf2.sh"
fi
echo 'Setup complete. Run: bash build-and-start.sh'
