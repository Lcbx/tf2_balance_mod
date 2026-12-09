# TF2 balance mod

## First-time setup

On Windows, install Git for Windows (including Git Bash), Python with pip, Visual Studio 2022 C++ desktop tools, and a Windows SDK. From Git Bash in this workspace, run:

```bash
bash setup-tf2.sh
```

The setup script installs SteamCMD and the TF2 dedicated server, installs Metamod:Source 1.12.0.1231, clones SourceMod if necessary, and invokes `compile-sourcemod-tf2.sh` to build and install SourceMod and its dependencies. The server download is large. Existing complete server and addon installations are reused. The script stops if it finds an incomplete Metamod or SourceMod installation or an existing SourceMod build directory; inspect these before retrying. It does not configure Visual Studio or Python for you. The build targets x64 TF2 and omits the optional MySQL extension and GeoIP database.

The SourceMod checkout uses its development branch, and SourceMod and build dependency branches can change over time. A fresh setup may therefore differ from an earlier build. A source build does not prove that binaries are safe. The previously downloaded SourceMod release ZIP was quarantined by Defender and is not used by these scripts.

Download [tr_walkway from GameBanana](https://gamebanana.com/mods/74812) and extract `tr_walkway_rc2.bsp` from the archive into `tf2-server/tf/maps/`. The map is a third-party download and is not installed by `setup-tf2.sh`. Follow any installation instructions included with the download for additional files.

## Build and play

```bash
bash build-and-start.sh
```

This compiles every `.sp` file in `tf2-server/tf/addons/sourcemod/scripting/balance/`, prompts for a password, then starts the 64-bit TF2 server on `tr_walkway_rc2` in insecure LAN mode. To choose another installed map, pass its name as the first argument, for example `bash build-and-start.sh cp_process_final`.

When starting on `tr_walkway_rc2`, the script enables `sv_cheats 1`, `mp_teams_unbalance_limit 0`, and `sv_allow_point_servercommand always` for the map's bot controls. These settings persist if you change maps while the server is running; restart with a different map to use its normal settings. The map and its bots on a dedicated server have not been tested. The same password is used to join and for RCON. It appears in the server process command line, so choose one you don't use elsewhere. In the server console, use `meta list`, `sm version`, and `sm plugins list` to verify installation. In TF2's developer console, connect using the IP and SV port reported by the server, for example `connect 192.168.1.29:27015` (your IP can differ), and enter the password when prompted. On the server computer, `connect 127.0.0.1:27015` may also work.

The server allows downloads and sets `net_maxfilesize 64` for the roughly 30 MiB walkway map. Direct downloads can be slow. If the client still reports a missing map, check that `cl_downloadfilter` is set to `all` in the client console, or copy the server's `tr_walkway_rc2.bsp` into the client's `Team Fortress 2/tf/maps/` folder.

`tf2-server/tf/addons/sourcemod/scripting/balance/huntsman_balance.sp` changes the Huntsman's arrow speed, reduces its normal maximum ammo from 12 to 9, and converts its full crits to mini-crits, including crit-boosted bodyshots. Its in-game chat message describes these changes; it does not change the standard item tooltip. The balance plugins share `balance_common.spinc` for switch hooks and message formatting. Plugins only affect the server running them.

`sniper_rifle_balance.sp` applies TF2 runtime attributes to sniper rifles, including the Bazaar Bargain, Classic, Machina, and rifle reskins; the Huntsman is separate. Rifles fire tracers using the Machina's tracer attribute; the Classic uses its own trail effect. Damage, ammo, and base charge-rate multipliers are defined at the top of the source file. The current ammo multiplier reduces the standard 25-round reserve to 14, and base charge rate increases by 20%. The Bazaar Bargain's head-based charge modifier is added separately, and TF2 caps charge rate, so its final charge rate may not increase by exactly 20%. The switch message displays percentage changes calculated from the multipliers. Existing attributes and other equipment may affect the final values. The changes do not update the standard item tooltip. Please test scoped firing, rifle variants, resupply, and client behavior in game.

`razorback_balance.sp` gives the Razorback a 40 maximum health penalty. With the class health change, a Sniper normally has 100 maximum health while wearing it; other health modifiers can change that total.

`short_circuit_balance.sp` reduces the Engineer's normal maximum metal from 200 to 65 while the Short Circuit is equipped, including when another weapon is active. Other maximum-metal modifiers can change the total.

`wrangler_balance.sp` halves the Engineer's maximum health while a Wrangler or its reskins are equipped. This normally reduces the mod's 140 health to 70, and adjusts to other maximum-health bonuses and penalties.

`demoman_boots_balance.sp` gives the Bootlegger and Ali Baba's Wee Booties a 10% melee damage bonus and removes their shield-dependent movement speed bonus. Their original +25 health bonus and other attributes are unchanged. The damage bonus is a player attribute while melee is active, so it is not copied into dropped weapons. The plugin will not overwrite another plugin's custom player `damage bonus` attribute.

`melee_deploy_balance.sp` removes increased deploy-time attributes from melee weapons, including the Ullapool Caber and Atomizer. It also cancels the 75% sword draw and holster delay while preserving the sword attribute and its increased reach. The sword correction briefly uses the player's custom `deploy time decreased` attribute and will not overwrite another plugin's value.

`volcano_fragment_balance.sp` gives the Sharpened Volcano Fragment a melee damage bonus that grows linearly with missing health, approaching +65% at zero health. While held, it grants Escape Plan-style speed tiers: +10%, +20%, +40% and +60% at or below 80%, 60%, 40% and 20% health respectively. Its existing damage penalty and ignition remain. The plugin uses the player's current maximum health and does not overwrite another plugin's custom player `move speed bonus` attribute.

`lochnload_balance.sp` removes the Loch-n-Load's building damage bonus and clip size penalty, sets its blast radius penalty to 35%, and reduces reload speed by 20% (25% longer reload time). Its other attributes remain unchanged; a chat message describes the changes when the weapon is selected.

`class_health_balance.sp` adds 15 maximum health to Scout, Engineer, Sniper, and Spy: their ordinary 125 base health becomes 140. This uses a player attribute so item health bonuses and penalties still apply. The attribute also affects TF2's normal overheal calculation. The change is removed when the plugin is unloaded or a player switches to another class.

`heavy_speed_balance.sp` gives Heavy a movement speed multiplier of 240/230, bringing his normal speed from 230 to 240 units per second. It also scales movement with other speed modifiers, including while the minigun is spun up. The bonus is removed on class change or plugin unload.

`spy_knife_balance.sp` reduces Spy's movement speed by 5% while a knife is active, unless he is disguised or cloaked. The multiplier is applied to the knife's active-weapon speed attribute and stacks with other speed modifiers. A chat message appears when switching to the knife.

`spy_sapper_balance.sp` lets Spy move at his normal class speed while holding a sapper and disguised as a slower class. Other movement modifiers still apply, and putting the sapper away restores the normal disguise slowdown. TF2 calculates a Heavy disguise using Heavy's original 230 base speed; the Heavy plugin's 240 speed applies to actual Heavy players.

`diamondback_balance.sp` disables the Diamondback's stored revenge crits, limits its reserve ammo to 6, heals the Spy by 15 on each damaging bullet hit against an enemy player, and restores full health on a kill. Healing is capped at maximum health. Its normal damage penalty and random-crit restriction remain. The weapon's regular tooltip is unchanged.

`enforcer_balance.sp` replaces the Enforcer's resistance piercing with TF2's mark-for-death-on-hit attribute, halves its clip size from 6 to 3, and limits reserve ammo to 3. The standard effect marks one enemy at a time, normally for 15 seconds. Its other attributes remain unchanged; a chat message describes the change when the weapon is selected.

`balance_attributes.spinc` provides helpers for setting, multiplying, and restoring float attributes via TF2's VScript. A plugin using it should track modified entities, restore each attribute before unloading or reapplying, call `BalanceAttributesOnMapStart` at map start, and call `BalanceAttributesShutdown` after restoration. Give each change a distinct key; the helper also namespaces it by plugin filename. The helpers check the resulting attribute value and log failures. TF2's VScript getter does not distinguish a built-in value from a runtime value, so restoring a pre-existing value can create a runtime override. Plugins that modify the same attribute must coordinate; separate keys do not make those changes stack safely.

## Reload while the server is running

After editing a source file, run this from a separate Git Bash window:

```bash
bash reload-balance.sh
```

The script compiles every balance source and prompts for the password chosen when starting the server, then reloads each plugin over RCON. New plugins are loaded if they aren't already running. Enter the password without quotes; it won't be displayed. Keep it secret: RCON grants server command access. The default address is 192.168.1.29:27015. To use a different address or port, set them for the command, for example `TF2_RCON_HOST=192.168.1.29 TF2_RCON_PORT=27015 bash reload-balance.sh`. Use `bash reload-balance.sh --build-only` to compile without contacting the server.

Reference: [Building SourceMod](https://wiki.alliedmods.net/Building_SourceMod).
