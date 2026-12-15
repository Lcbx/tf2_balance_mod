#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

if [[ $# -gt 1 ]]; then
    echo "Usage: bash start-public-server.sh [map]" >&2
    exit 1
fi
map="${1:-cp_badlands}"
if [[ ! "$map" =~ ^[A-Za-z0-9_]+$ ]]; then
    echo 'Map names may contain only letters, numbers, and underscores.' >&2
    exit 1
fi

export TF2_PUBLIC_SERVER_DIR="$(cygpath -w "$PWD/tf2-server")"
export TF2_PUBLIC_MAP="$map"

# Windows process launching is handled inline; no separate PowerShell file is needed.
windows_command="$(cat <<'POWERSHELL'
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$serverDir = $env:TF2_PUBLIC_SERVER_DIR
$map = $env:TF2_PUBLIC_MAP
$config = Join-Path $serverDir 'tf\cfg\public.cfg'
$server = Join-Path $serverDir 'srcds_win64.exe'
$sandboxie = 'C:\Program Files\Sandboxie-Plus\Start.exe'

if (-not (Test-Path -LiteralPath $sandboxie -PathType Leaf)) {
    throw "Sandboxie Plus was not found at $sandboxie."
}
if (-not (Test-Path -LiteralPath $server -PathType Leaf)) {
    throw "The TF2 server was not found at $server."
}
if (-not (Test-Path -LiteralPath $config -PathType Leaf)) {
    throw "Create $config first; see the public server instructions in README.md."
}
$match = [regex]::Match([System.IO.File]::ReadAllText($config), '(?m)^\s*//\s*server_token\s+"([A-Fa-f0-9]{32})"\s*$')
if (-not $match.Success) {
    throw 'Add // server_token "YOUR_SERVER_TOKEN" to public.cfg.'
}
if (@(netstat -ano -p UDP | Where-Object { $_ -match '^\s*UDP\s+\S+:27015\s' }).Count -gt 0) {
    throw 'UDP port 27015 is already in use. Stop the existing server or other application before starting this one.'
}

# Steam reads the token during startup, before public.cfg is executed.
$serverArgs = @(
    '/box:DefaultBox', ('"' + $server + '"'), '-console', '-usercon', '-game', 'tf', '-enablefakeip', '-balance_public_bots',
    '-port', '27015', '+sv_setsteamaccount', $match.Groups[1].Value,
    '+exec', 'public.cfg', '+sv_use_steam_networking', '1', '+maxplayers', '24', '+map', $map
)
Start-Process -FilePath $sandboxie -WorkingDirectory $serverDir -ArgumentList $serverArgs -WindowStyle Hidden
Write-Output 'Started the TF2 server in Sandboxie. The token is visible to local process-inspection tools while it runs.'
POWERSHELL
)"
encoded_command="$(printf '%s' "$windows_command" | iconv -f UTF-8 -t UTF-16LE | base64 | tr -d '\r\n')"
powershell.exe -NoProfile -NonInteractive -EncodedCommand "$encoded_command"
