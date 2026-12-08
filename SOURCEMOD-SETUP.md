# TF2 balance mod

## First-time setup

On Windows, install Git for Windows (including Git Bash), Python with pip, Visual Studio 2022 C++ desktop tools, and a Windows SDK. From Git Bash in this workspace, run:

```bash
bash setup-tf2.sh
```

The setup script installs SteamCMD and the TF2 dedicated server, installs Metamod:Source 1.12.0.1231, clones SourceMod if necessary, and invokes `build-sourcemod-tf2.sh` to build and install SourceMod and its dependencies. The server download is large. Existing complete server and addon installations are reused. The script stops if it finds an incomplete Metamod or SourceMod installation or an existing SourceMod build directory; inspect these before retrying. It does not configure Visual Studio or Python for you. The build targets x64 TF2 and omits the optional MySQL extension and GeoIP database.

The SourceMod checkout uses its development branch, and SourceMod and build dependency branches can change over time. A fresh setup may therefore differ from an earlier build. A source build does not prove that binaries are safe. The previously downloaded SourceMod release ZIP was quarantined by Defender and is not used by these scripts.

## Build and play

```bash
bash build-and-start.sh
```

This compiles `huntsman_balance.sp` in the server's SourceMod scripting directory into the plugins directory, then starts the 64-bit TF2 server on `cp_badlands` in insecure LAN mode. In the server console, use `meta list`, `sm version`, and `sm plugins list` to verify installation. In TF2's developer console, connect with `connect 127.0.0.1:27015`.

`tf2-server/tf/addons/sourcemod/scripting/huntsman_balance.sp` contains the Huntsman change. Its in-game chat message describes the 15% projectile speed bonus; it does not change the standard item tooltip. Actual play testing is still needed. Plugins only affect the server running them.

Reference: [Building SourceMod](https://wiki.alliedmods.net/Building_SourceMod).
