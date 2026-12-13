#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
server="$root/tf2-server/srcds_win64.exe"
map=tr_walkway_rc2
if [[ $# -gt 0 && "$1" != [-+]* ]]; then
    map="$1"
    shift
fi
training_options=()
if [[ "$map" == tr_walkway_rc2 ]]; then
    [[ -s "$root/tf2-server/tf/maps/tr_walkway_rc2.bsp" ]] || { echo 'tr_walkway_rc2 is missing; see SOURCEMOD-SETUP.md for installation.' >&2; exit 1; }
    training_options=(+sv_cheats 1 +mp_teams_unbalance_limit 0 +sv_allow_point_servercommand always)
fi
[[ -f "$server" ]] || { echo 'TF2 server is missing; run bash setup-tf2.sh first.' >&2; exit 1; }
bash "$root/reload-balance.sh" --build-only
read -r -s -p 'Server and RCON password (letters and numbers only): ' server_password
echo
[[ "$server_password" =~ ^[A-Za-z0-9]+$ ]] || { echo 'Password must contain only letters and numbers and must not be empty.' >&2; exit 1; }
cd "$root/tf2-server"
exec ./srcds_win64.exe -console -usercon -game tf -insecure -port 27015 +sv_lan 1 +sv_use_steam_networking 0 +hide_server 0 +hostname "TF2 Balance LAN" +maxplayers 12 +sv_password "$server_password" +rcon_password "$server_password" +sv_allowdownload 1 +net_maxfilesize 64 "${training_options[@]}" +map "$map" "$@"
