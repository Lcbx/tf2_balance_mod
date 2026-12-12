# TF2 balance mod

This project runs balance changes as SourceMod plugins on a TF2 dedicated server. The plugin sources and shared includes live in `tf2-server/tf/addons/sourcemod/scripting/balance/`; they are tracked in Git, while the server and third-party checkouts are ignored. Changes apply only on this server. Standard client item tooltips do not automatically reflect them.

## Dependencies

### Running the plugins

- A TF2 dedicated server with Metamod:Source and SourceMod installed, including SourceMod's SDKTools, SDKHooks, DHooks, and TF2 extensions.
- The compiled balance plugins (`.smx`) in `tf/addons/sourcemod/plugins/`. This repository tracks the `.sp` sources and shared `.spinc` includes, not the compiled plugins. Compile them as described below or obtain compiled copies from your own build.
- The included `balance-ammo.games.txt` installed in `tf/addons/sourcemod/gamedata/` as `balance-ammo.txt`; the build script installs it automatically. Its Windows x64 signature targets TF2 server build 27300933 and may need updating after a game update.
- The map you choose to run. The scripts default to [tr_walkway](https://gamebanana.com/mods/74812), which is a separate download; extract `tr_walkway_rc2.bsp` to `tf2-server/tf/maps/` and follow the archive's instructions for any additional files.

Once the `.smx` files are installed, the plugins do not require Python, Git, Visual Studio, or the SourceMod source checkout to run. SteamCMD is useful for installing and updating the server, but is not needed while it is running.

### Building and development

- To compile the balance plugins, use SourceMod's `spcomp64.exe` and its scripting includes, together with the tracked `.sp` and `.spinc` files. `python reload-balance.py --build-only` does this; the `reload-balance.sh` wrapper also works from Git Bash. `build-and-start.sh` also compiles the plugins every time it starts the server, so it requires the compiler and Git Bash even when compiled plugins already exist.
- The build and reload script requires Python and uses only its standard library.
- To use the automated first-time setup below and build SourceMod itself, install Git for Windows (including Git Bash, curl, and tar), Python with pip, Visual Studio 2022 with the C++ desktop workload, and a Windows SDK. The setup downloads SteamCMD and the TF2 server, and fetches the SourceMod, Metamod:Source, HL2SDK, and AMBuild source dependencies. These source checkouts and build tools are not needed to run already compiled plugins.

## First-time setup (Windows, from source)

After installing the setup dependencies above, run from Git Bash at the project root:

```bash
bash setup-tf2.sh
```

This downloads SteamCMD, installs the TF2 dedicated server and Metamod:Source, and builds SourceMod from source. The server download is large. Existing complete installations are reused; incomplete installations and an existing SourceMod build directory need inspection before retrying. The script does not install Visual Studio or Python. SourceMod and dependency branches can change, so fresh builds may differ. The x64 build omits the optional MySQL extension and GeoIP database. The previously quarantined SourceMod release ZIP is not used.

## Update the server

Stop the server before updating. From Git Bash at the project root, run:

```bash
./steamcmd/steamcmd.exe +force_install_dir "$(cd tf2-server && pwd -W)" +login anonymous +app_update 232250 +quit
```

Wait for SteamCMD to report that app 232250 is fully installed, then start the server again. `setup-tf2.sh` skips SteamCMD when the server is already installed, so rerunning setup does not update it. After a game update, check `meta list`, `sm version`, and `sm plugins list`; Metamod or SourceMod may also need updates if they no longer load.

## Start and connect

From Git Bash:

```bash
bash build-and-start.sh
# Or choose another installed map:
bash build-and-start.sh cp_process_final
```

The script compiles all balance plugins, then prompts for a nonempty password containing only letters and numbers. It uses that password for both joining and RCON, and starts the 64-bit server in insecure LAN mode. The password appears in the server process command line; use one you do not use elsewhere. Additional arguments after the optional map are passed to the server.

In the server console, `meta list`, `sm version`, and `sm plugins list` show the installed components and loaded plugins. In the TF2 client developer console, connect to the IP and SV port printed by the server, for example:

```text
connect 192.168.1.29:27015
```

Enter the password when prompted. Use the actual address shown by your server; loopback (`127.0.0.1`) may not work with its network configuration.

On `tr_walkway_rc2`, startup enables `sv_cheats 1`, `mp_teams_unbalance_limit 0`, and `sv_allow_point_servercommand always` for the map's controls. These settings persist across map changes; restart on a different map to use normal settings. Downloads are enabled with `net_maxfilesize 64`. If the client reports a missing map, check its `cl_downloadfilter` is `all`, or copy the BSP into the client's `Team Fortress 2/tf/maps/` folder.

## Edit and reload balance plugins

Edit a `.sp` file in `scripting/balance/`, then run in a separate Git Bash window while the server is running:

```bash
bash reload-balance.sh
```

This compiles balance sources in parallel into a staging directory and installs them only after all builds succeed. It prompts for the server's RCON password, then reloads each plugin, or loads it if it was not already loaded, and checks that it reports a running status. A reload deferred to the next frame is reported as unconfirmed; check its status in the server console. The default RCON address is `192.168.1.189:27015`. Pass the server IP or hostname and, if needed, a port:

```bash
bash reload-balance.sh 192.168.1.29 --port 27015
```

You can also set `TF2_RCON_HOST` and `TF2_RCON_PORT`; command-line values take precedence. Run `python reload-balance.py --help` for options, or invoke the Python script directly with the same arguments.

Reload progress is saved in `tf2-server/tf/addons/sourcemod/logs/reload-balance.log`.

For compilation without contacting the server, run `bash reload-balance.sh --build-only`. It still writes `.smx` files to the server's SourceMod plugins directory; it does not reload running plugins. Compilation alone does not verify game behavior. Check the server console and `tf2-server/tf/addons/sourcemod/logs/` for errors, then test in game.

## Current balance changes

Balance messages appear when your class or weapon loadout changes. Use `!balance` in chat (or `sm_balance` in the console) to show the current loadout's changes again. Weapon switches do not print messages.

Values below describe the current source, not a guarantee of in-game behavior. Constants and chat messages can drift; check the relevant source when tuning a change. Several changes, including the Wrangler and the watches, still need in-game verification.

| Plugin | Intended behavior from current source |
| --- | --- |
| `balance_help.sp` | Reports changes for the current loadout and provides the `sm_balance` command. |
| `stock_melee_balance.sp` | Stock melees and supported stat-equivalent reskins, including shared melees and decorated Wrenches, grant +50% primary reserve ammo while equipped, except Spy. Pyro's eligible melees also give +15% jump height while equipped. The bonus raises the ammo cap; refill to use the extra capacity. |
| `weapon_drops_balance.sp` | Removes dropped weapons, preventing players from picking them up. The melee deploy plugin relies on this for inventory tracking. |
| `class_health_balance.sp` | Pyro gains 25 base health, for 200 before equipment modifiers. Other classes keep their normal base health. |
| `heavy_speed_balance.sp` | Heavy's base movement speed increases from 230 to 240 units per second; modifiers continue to apply. |
| `huntsman_balance.sp` | +15% arrow projectile speed, 9 maximum arrows before the stock-melee bonus, and full crits become mini-crits except during Kritzkrieg. |
| `cleaners_carbine_balance.sp` | Removes the Cleaner's Carbine's CRIKEY boost and converts its mini-crits to full crits. |
| `sniper_rifle_balance.sp` | Rifles have 25% less damage, 14 instead of 25 standard reserve ammo before the stock-melee bonus, 25% faster firing and 25% faster base charge, plus tracers. The Classic uses its own trail; Bazaar Bargain's head-based modifier and TF2's charge-rate cap affect the final rate. |
| `razorback_balance.sp` | −40 maximum health; a Sniper with no other health modifiers has 85. |
| `darwin_shield_balance.sp` | Darwin's Danger Shield uses the Cozy Camper's no-flinch attribute when aiming with a fully charged sniper rifle, instead of providing fire resistance and afterburn immunity. |
| `cozy_camper_balance.sp` | The Cozy Camper no longer prevents flinching when aiming with a fully charged sniper rifle. |
| `jarate_balance.sp` | Jarate and its reskins reduce movement speed by 5% while equipped. |
| `scorch_shot_balance.sp` | Reduces the Scorch Shot's explosion radius by 30% and removes direct-hit knockback. |
| `crossbow_balance.sp` | Crusader's Crossbow and its Festive variant have 35% longer deploy time. |
| `baby_face_balance.sp` | Baby Face's Blaster disables double jumping and has no base speed penalty, while retaining its original maximum boost speed. |
| `shortstop_balance.sp` | The Shortstop reloads 30% faster and no longer increases damage or airblast knockback taken while active. |
| `pocket_pistol_balance.sp` | Removes Pretty Boy's Pocket Pistol's fire rate bonus. |
| `buffalo_steak_balance.sp` | Removes the Buffalo Steak Sandvich's damage vulnerability. |
| `homewrecker_balance.sp` | Homewrecker and Maul reduce primary reserve ammo by 30%, cannot remove sappers, and reduce sentry damage by 50% and knockback by 40% while active, including resistance to sentry rockets. |
| `short_circuit_balance.sp` | Limits maximum metal to 65 while equipped. |
| `pomson_balance.sp` | Removes the Pomson 6000's ÜberCharge and cloak drain, reduces its firing rate by 10%, and eliminates reloading. |
| `wrangler_balance.sp` | Drains 10 health per second while the Wrangler or a reskin is active, down to a minimum of 1 health. |
| `demoman_boots_balance.sp` | Bootlegger and Ali Baba's Wee Booties lose their shield-dependent speed bonus and gain +10% melee damage; their health bonus remains. |
| `caber_balance.sp` | Ullapool Caber direct hits deal the Demoman's current health as base damage, with a minimum of 100. Its explosion retains normal splash and self-damage, without adding damage to the direct target. Non-Caber kills restore its explosion. |
| `base_jumper_balance.sp` | The B.A.S.E. Jumper grants 10% movement speed. |
| `dalokohs_balance.sp` | The Dalokohs Bar and Fishcake have 50% shorter eating time. |
| `eyelander_balance.sp` | The Eyelander and its reskins reduce movement speed by 5% while active; head bonuses remain. |
| `vaccinator_balance.sp` | Removes the Vaccinator's ÜberCharge rate bonus; its overheal charge-rate penalty remains. |
| `melee_deploy_balance.sp` | Removes melee deploy-time penalties and compensates the sword draw and holster delay while preserving sword reach. |
| `volcano_fragment_balance.sp` | Missing health increases direct melee damage linearly toward +50%; while held, speed rises by 15%, 25%, 30%, and 40% at or below 80%, 60%, 40%, and 20% health. |
| `lochnload_balance.sp` | Removes the building-damage bonus and clip penalty, gives −35% blast radius and −20% reload speed. |
| `spy_knife_balance.sp` | −5% speed while a knife is active, except while disguised or cloaked. |
| `eternal_reward_balance.sp` | Your Eternal Reward and the Wanga Prick no longer increase cloak drain; normal disguises still require and consume a full cloak meter. |
| `spy_sapper_balance.sp` | Removes the slowdown from disguising as a slower class while holding a sapper; other speed modifiers still apply. |
| `red_tape_balance.sp` | Red-Tape Recorder and its promotional variant disable buildings without damage or downgrades, take an extra wrench swing to remove, and lose health over 20 seconds. |
| `ambassador_balance.sp` | Removes critical damage falloff from the Ambassador and its Festive variant. |
| `diamondback_balance.sp` | Disables stored crits, limits reserve ammo to 6, and heals 10 on eligible hits and 50 on eligible kills, capped at maximum health. |
| `enforcer_balance.sp` | Replaces resistance piercing with mark for death, scales the clip to 2 rounds, and limits reserve ammo to 3. |
| `dead_ringer_balance.sp` | Applies a 2.0 deploy-time multiplier and delays feign readiness using a 0.4-second base deployment time. |
| `invis_watch_balance.sp` | Applies a 1.2 movement-speed multiplier while cloaked with the regular watch or supported stock reskins. |
| `running_gloves_balance.sp` | The Gloves of Running Urgently, its supported variants, and the Eviction Notice replace maximum health drain with being marked for death while active and briefly after switching. |
| `tribalmans_shiv_balance.sp` | Hitting an enemy player grants a three-second speed boost. |

## Addendum: primary ammo balancing

Primary ammo changes use TF2 item attributes to change the reserve capacity calculated by the game. `stock_melee_balance.sp` multiplies the `maxammo primary increased` attribute on eligible stock melees by `PRIMARY_AMMO_SCALE` (currently 1.50). The melee must be in the loadout, but does not have to be the active weapon. Spy is excluded. The higher limit does not give the player ammo immediately; pickups or resupply can fill the added capacity.

`sniper_rifle_balance.sp` and `huntsman_balance.sp` apply their own `maxammo primary reduced` multipliers to the primary weapon. TF2 combines the applicable attributes and other game modifiers when it calculates the effective maximum. The plugins do not need to know the stock-melee multiplier to clamp ammo; TF2's calculation also determines rounding and interactions with other modifiers.

Changing a maximum attribute does not necessarily remove ammo already held above the new limit. After inventory changes, the stock-melee, rifle and Huntsman plugins schedule a clamp for a later frame, after their attributes have been applied. The stock-melee plugin also clamps affected living players when it unloads. The clamp reads the primary weapon's ammo type, calls TF2's `CTFPlayer::GetMaxAmmo` for the current player and ammo type, and reduces the reserve only if it exceeds that result. Ammo types can be shared resources, so check the weapon's ammo type when adding new uses.

The SDK call is initialized by `BalanceInitAmmoLimit` in `balance_common.spinc`. It loads `balance-ammo.txt` from SourceMod's gamedata directory; the build script copies it there from `scripting/balance/balance-ammo.games.txt`. The Windows x64 signature was identified for server build 27300933 and may need updating after TF2 updates. A missing or unmatched signature causes the affected plugins to fail at startup; check the SourceMod logs. Compilation does not verify the SDK call or the in-game ammo behavior, so test equip, refill, replacement and plugin reload after changes.

## Implementation standards

- Put balance plugins in `scripting/balance/` and use a descriptive `<subject>_balance.sp` name. Keep tunable values in named constants near the top and identify affected classes, weapons, item variants, and conditions explicitly.
- Tell affected players about relevant changes in `[Balance]` chat when they switch to a weapon or class, or when an equipped item is applied. Derive displayed values from the same constants as the behavior, including percentage rounding; avoid repeated messages from per-frame or timer updates. Describe equipped versus active effects accurately.
- Prefer native TF2 attributes and existing shared helpers when they express the intended behavior. Check the TF2 source and item schema for the attribute's actual scope and stacking rules; adding an attribute successfully does not by itself prove a gameplay effect. Use hooks or other mechanisms where native attributes are insufficient.
- Apply changes to existing players on plugin load and to new inventory on spawn or resupply. Handle class changes, weapon replacement, disconnect, map changes, and plugin unload as appropriate. Track entities with references rather than assuming entity indexes stay valid. Avoid allowing bonuses to transfer to dropped items.
- Restore owned attributes when unloading or reapplying, without overwriting another plugin's changes. Coordinate plugins that modify the same attribute. Clamp existing ammo or health when lowering a maximum if necessary, while respecting the intended interaction with overheal and other modifiers.
- Compile all plugins, then verify the affected behavior in game, including relevant variants, switching, resupply, pickups, and reloading the plugin. Check server logs. A successful SourcePawn compile does not validate embedded VScript or prove the effect works.

## Shared helpers

`balance_common.spinc` includes the attribute helper and provides:

- Implement `public void BalanceOnLoadoutItem(int client, int item)` to report changes for a matching equipped item. `balance_help.sp` calls this global forward after a class or loadout change and for `!balance`.
- Implement `public void BalanceOnLoadoutClass(int client)` to report a class-wide change through the same loadout report.
- `BalanceIsClass` and `BalanceWeaponClassname` for client/class and entity checks.
- `BalanceApplyWeaponAmmoMultiplier` and `BalanceClampWeaponAmmo` for weapon primary-ammo limits. `BalanceClampPrimaryAmmo` uses TF2's effective maximum through the SDK call initialized by `BalanceInitAmmoLimit`; it requires the installed `balance-ammo` gamedata. The multiplier helper uses the attribute key `ammo`; restore it before reapplying and on unload. The clamp uses the weapon's primary ammo type, so shared resources such as metal need appropriate handling.
- `BalanceEventEnemyAttacker`, `BalanceDamageAttacker`, and `BalanceKillAttacker` to filter event attackers; the kill helper also excludes Dead Ringer fake deaths. `BalanceHealClient` heals up to maximum health without reducing existing overheal.
- `BalanceFormatPercentChange` to format a multiplier as a rounded signed percentage.

`balance_attributes.spinc` manages per-plugin `logic_script` execution and item attribute ownership:

- `BalanceSetAttribute` sets a value; `BalanceApplyAttributeMultiplier` multiplies an existing value; `BalanceDisableAttribute` handles on/off attributes, including integer-backed values. Use the matching restore helper and the same key.
- Track changed entities, restore them before unload or reapplication, call `BalanceAttributesOnMapStart` on map start, and call `BalanceAttributesShutdown` after restoration. Keys are namespaced by plugin filename but do not prevent conflicts between plugins changing the same attribute.
- The helpers verify the resulting item attribute and log failures. TF2's getter cannot distinguish a built-in value from a runtime value, so restoring a pre-existing value can create a runtime override. Player custom attributes use a different API and need their own ownership handling.
- `BalanceAttributesRun` executes supplied VScript; it only reports success when the script sets the expected status. Review and test embedded Squirrel separately from SourcePawn.

## Script reference

| Script | Purpose |
| --- | --- |
| `setup-tf2.sh` | Installs or reuses SteamCMD, the TF2 server and Metamod; clones SourceMod if missing and invokes its build when needed. |
| `compile-sourcemod-tf2.sh` | Fetches build dependencies, configures and compiles x64 SourceMod, and installs the package into the server. It refuses to overwrite an existing registration or build directory. |
| `build-and-start.sh` | Compiles balance plugins, prompts for the shared join/RCON password, and starts the server with an optional map and additional server arguments. |
| `reload-balance.sh` | Runs the Python build and reload script, forwarding its arguments. |
| `reload-balance.py` | Compiles all balance plugins and, unless `--build-only` is passed, reloads or loads them over RCON. |

Reference: [Building SourceMod](https://wiki.alliedmods.net/Building_SourceMod).
