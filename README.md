# TF2 Balance Mod

A SourceMod plugin suite for a Team Fortress 2 dedicated server that modifies class stats and weapon mechanics.

* **Source Location:** `tf2-server/tf/addons/sourcemod/scripting/balance/` (tracked in Git; server files and third-party checkouts are ignored)
* **Scope:** Server-side only. Standard client weapon tooltips will not automatically update to show these custom stats
* **In-Game Help:** Chat messages display changes whenever you switch classes or loadouts. Type `!balance` in chat (or `sm_balance` in console) to view your current loadout's changes at any time

## Balance Guide Website

See the [balance guide](https://lcbx.github.io/tf2_balance_mod/) for the class and weapon changes.

The static, class-by-class guide is in [`docs/`](docs/index.html). Open `docs/index.html` locally to preview it. To publish it on GitHub Pages, push the files to GitHub, then open the repository's **Settings → Pages**, choose **Deploy from a branch**, and select the `master` branch and `/docs` folder. Save to start deployment.

The guide's classes, cards, and displayed attributes are maintained in `docs/stats.py`, in page order. Each attribute specifies its type, text, and removed/change styling. After editing it, run `python docs/build.py` and commit the regenerated `docs/index.html` along with the source. The optional `python docs/fetch-wiki-stats.py` prints Wiki tooltips for manual review and requires network access; it does not change the guide. Check the balance plugin constants when updating the guide; generation does not extract values from the scripts automatically.

---

## Quick Start & Daily Operations

### 1. First-Time Setup (Windows, From Source)

Requires **Git for Windows** (with Git Bash, curl, and tar), **Python** (with pip), **Visual Studio 2022** (C++ desktop workload), and a **Windows SDK**. Run from Git Bash at the project root:

```bash
bash setup-tf2.sh

```

* Downloads SteamCMD, the TF2 dedicated server, and Metamod:Source, then builds x64 SourceMod from source (omitting optional MySQL/GeoIP components)
* Reuses existing complete installations. If a previous installation or SourceMod build directory is incomplete, inspect it manually before retrying

### 2. Starting the Server

From Git Bash:

The default map, [tr_walkway](https://gamebanana.com/mods/74812), is a separate download. Extract `tr_walkway_rc2.bsp` to `tf2-server/tf/maps/` and follow the archive's instructions for any additional files, or choose another installed map below.

```bash
bash build-and-start.sh                   # Defaults to tr_walkway_rc2
bash build-and-start.sh cp_process_final  # Or specify any installed map

```

* Compiles all plugins automatically before launch
* Prompts for an alphanumeric password (used for both server joining and RCON; avoid reusing personal passwords, as it appears in the process command line)
* Starts the 64-bit server in insecure LAN mode on UDP port 27015, with Steam Networking disabled and the name `TF2 Balance LAN`

**Connecting on the local network:**

In TF2, open the community server browser, select the **LAN** tab, clear any filters, and refresh. Look for `TF2 Balance LAN` and enter the password when prompted. The computers must be on the same local network; guest Wi-Fi or network isolation can prevent discovery. If the server does not appear, allow inbound UDP traffic to `srcds_win64.exe` on port 27015 through the host's firewall.

You can also connect through the TF2 console:

```text
connect <SERVER_IP>:27015

```

* Use the exact IP and port printed in the server console (loopback `127.0.0.1` may not work)
* **Map Notes:** Launching `tr_walkway_rc2` enables `sv_cheats 1`, `mp_teams_unbalance_limit 0`, and `sv_allow_point_servercommand always`. Restart on a different map to clear these settings. If a client is missing a map, ensure `cl_downloadfilter all` is set or manually copy the `.bsp` to `Team Fortress 2/tf/maps/`

#### Public server with Sandboxie

The normal `build-and-start.sh` launcher is for private testing: it requires a player password and starts an insecure LAN server. To run a public server without a player password:

1. Build and install the balance plugins from Git Bash at the project root:

   ```bash
   bash reload-balance.sh --build-only
   ```

2. Create a Steam game server login token for app ID **440** at [Steam Game Server Account Management](https://steamcommunity.com/dev/managegameservers). Keep the token private.

3. Create `tf2-server/tf/cfg/public.cfg` with the following settings, replacing the placeholders:

   ```cfg
   hostname "My TF2 Balance Server"
   sv_lan 0
   sv_password ""
   sv_tags "rebalance"
   // server_token "YOUR_SERVER_TOKEN"
   rcon_password "CHOOSE_A_LONG_RANDOM_PASSWORD"
   ```

   An empty `sv_password` lets players join without a password; the separate RCON password protects remote administration. `sv_tags` adds the `rebalance` browser tag; TF2 may add its own mode tags. Keep both the token and RCON password private. The server's `tf/cfg` directory is ignored by this repository, but check before sharing or force-adding configuration files.

4. Start the server from Git Bash at the project root using the Sandboxie Plus launcher:

   ```bash
   bash start-public-server.sh             # Defaults to cp_badlands
   # Optional: choose another installed map.
   bash start-public-server.sh ctf_2fort
   ```

   The standalone Bash launcher starts the server with 24 player slots, enables Steam Networking, and uses Sandboxie Plus's `DefaultBox` and the default installation path `C:\Program Files\Sandboxie-Plus\Start.exe`. It fills each team to five players with bots, removing its bots as players join and removing all filler bots from a team once it has four human players. It also keeps a slot open. Bots need a navigation mesh for the current map. The launcher reads the token from the comment in `public.cfg` and supplies it to the server at startup, before Steam logs in. The token can be visible to local process-inspection tools while the server is running. Stop the existing server before starting another instance on the same port.

5. Steam Networking uses a relay, so players do not need router port forwarding to join. Allow the server outbound Internet access in Sandboxie and any other firewall. To check the relay address, connect to the server locally and use the TF2 console:

   ```text
   connect YOUR_SERVER_LAN_IP:27015
   rcon_password YOUR_RCON_PASSWORD
   rcon status
   ```

   Use the RCON password from `public.cfg`. In the status output, the first address on the `udp/ip` line is the Steam FakeIP and port; the address labeled `local` is the server's LAN address. The FakeIP can change when the server restarts or after a hard map change. A persistent game-server Steam ID starts with `[G:`; the separate `account` line can say `not logged in` even when that Steam ID is registered.

6. Look for the server in the community server browser with filters cleared, or ask someone on another network to try `connect FAKE_IP:PORT` in the TF2 console. The configured server was visible in the browser with Steam Networking enabled; an external connection test verifies that other players can join. The FakeIP is for TF2 connections, not RCON. Local RCON has been verified using the server's LAN address; remote RCON access through the relay is not supported. Use `rcon quit` after authenticating if you need to stop the server. See the [Steam Networking guide](https://steamcommunity.com/sharedfiles/filedetails/?id=3430169055) for its caveats.

Sandboxie can retain its own copies of files modified inside the sandbox. If plugins rebuilt outside the sandbox do not appear to update, check for sandboxed copies shadowing the host files. See [Sandboxie's file virtualization documentation](https://sandboxie-plus.com/sandboxie/filevirtualization/).

### 3. Live Editing & Reloading Plugins

After editing a `.sp` file in `scripting/balance/`, run this in a separate Git Bash window while the server is active:

```bash
bash reload-balance.sh

```

* Compiles missing or outdated plugins in parallel, stages them, and installs them only if all builds succeed. Source and output modification times determine which plugins need rebuilding; a newer compiler or a changed, added, or removed shared `.inc`/`.spinc` file rebuilds all plugins. The first run using this build state also rebuilds them all.
* Tracks installed plugin revisions per RCON host and port, including builds from earlier `--build-only` runs. A server's first reload checks all plugins; later reloads apply only changes since its last successful reload. A gamedata change queues all plugins for reload, and failed reloads remain pending. If nothing needs reloading, no RCON connection is made. Builds and reloads sharing the installation run one at a time.
* Connects via RCON (default `192.168.1.189:27015`; override via CLI flags like `bash reload-balance.sh 192.168.1.29 --port 27015` or `TF2_RCON_HOST`/`TF2_RCON_PORT` environment variables)
* **Compile Only:** Run `bash reload-balance.sh --build-only` to compile `.smx` files without contacting the server
* **Logs:** Check reload progress in `tf2-server/tf/addons/sourcemod/logs/reload-balance.log` and runtime errors in the server console or `sourcemod/logs/`

### 4. Updating the TF2 Server

Stop the server completely, then run from Git Bash at the project root:

```bash
./steamcmd/steamcmd.exe +force_install_dir "$(cd tf2-server && pwd -W)" +login anonymous +app_update 232250 +quit

```

* Rerunning `setup-tf2.sh` will **not** update an existing server
* After an update, verify `meta list`, `sm version`, and `sm plugins list` in the server console. Note that `balance-ammo.games.txt` targets Windows x64 server build `27300933` and may require signature updates after major TF2 patches

---

## Balance Plugin Mapping

### General & All-Class

* **Stock Melees & Reskins** (`stock_melee_balance.sp`)
* **Melee Draw & Holster** (`melee_deploy_balance.sp`)
* **Weapon Drops** (`weapon_drops_balance.sp`)
* **Panic Attack** (`panic_attack_balance.sp`)

### Scout

* **Baby Face's Blaster** (`baby_face_balance.sp`)
* **Back Scatter** (`back_scatter_balance.sp`)
* **Candy Cane** (`candy_cane_balance.sp`)
* **Fan O'War** (`fan_of_war_balance.sp`)
* **Flying Guillotine** (`flying_guillotine_balance.sp`)
* **Sun-on-a-Stick** (`sun_on_a_stick_balance.sp`)
* **Sandman** (`sandman_balance.sp`)
* **Shortstop** (`shortstop_balance.sp`)
* **Pretty Boy's Pocket Pistol** (`pocket_pistol_balance.sp`)
* **Mad Milk & Reskins** (`jar_resupply_balance.sp`)
* **Winger** (`winger_balance.sp`)

### Soldier

* **Air Strike** (`air_strike_balance.sp`)
* **Righteous Bison** (`bison_balance.sp`)
* **B.A.S.E. Jumper** (`base_jumper_balance.sp`)

### Pyro

* **Base Health** (`class_health_balance.sp`)
* **Degreaser** (`degreaser_balance.sp`)
* **Backburner** (`backburner_balance.sp`)
* **Phlogistinator** (`phlogistinator_balance.sp`)
* **Stock Melees** (`stock_melee_balance.sp`)
* **Thermal Thruster** (`thermal_thruster_balance.sp`)
* **Gas Passer** (`gas_passer_balance.sp`)
* **Detonator** (`detonator_balance.sp`)
* **Scorch Shot** (`scorch_shot_balance.sp`)
* **Homewrecker & Maul** (`homewrecker_balance.sp`)
* **Sharpened Volcano Fragment** (`volcano_fragment_balance.sp`)

### Demoman

* **Bootlegger & Ali Baba's Wee Booties** (`demoman_boots_balance.sp`)
* **Loch-n-Load** (`lochnload_balance.sp`)
* **B.A.S.E. Jumper** (`base_jumper_balance.sp`)
* **Eyelander & Reskins** (`eyelander_balance.sp`)
* **Claidheamh Mòr** (`claidheamh_mor_balance.sp`)
* **Ullapool Caber** (`caber_balance.sp`)

### Heavy

* **Natascha** (`natascha_balance.sp`)
* **Dalokohs Bar & Fishcake** (`dalokohs_balance.sp`)
* **Buffalo Steak Sandvich** (`buffalo_steak_balance.sp`)
* **Fists of Steel** (`fists_of_steel_balance.sp`)
* **Gloves of Running Urgently & Eviction Notice** (`running_gloves_balance.sp`)

### Engineer

* **Pomson 6000** (`pomson_balance.sp`)
* **Wrangler & Reskins** (`wrangler_balance.sp`)
* **Short Circuit** (`short_circuit_balance.sp`)
* **Southern Hospitality** (`southern_hospitality_balance.sp`)

### Medic

* **Crusader's Crossbow** (`crossbow_balance.sp`)
* **Syringe Guns** (`syringe_gun_balance.sp`)
* **Ubersaw** (`ubersaw_balance.sp`)
* **Vita-Saw** (`vita_saw_balance.sp`)
* **Vaccinator** (`vaccinator_balance.sp`)

### Sniper

* **Sniper Rifles** (`sniper_rifle_balance.sp`)
* **The Classic** (`classic_balance.sp`)
* **Huntsman** (`huntsman_balance.sp`)
* **Cleaner's Carbine** (`cleaners_carbine_balance.sp`)
* **Jarate & Reskins** (`jarate_balance.sp`)
* **Razorback** (`razorback_balance.sp`)
* **Darwin's Danger Shield** (`darwin_shield_balance.sp`)
* **Cozy Camper** (`cozy_camper_balance.sp`)
* **Tribalman's Shiv** (`tribalmans_shiv_balance.sp`)
* **Bushwacka** (`bushwacka_balance.sp`)

### Spy

* **Ambassador** (`ambassador_balance.sp`)
* **Diamondback** (`diamondback_balance.sp`)
* **Enforcer** (`enforcer_balance.sp`)
* **Knives** (`spy_knife_balance.sp`)
* **Your Eternal Reward & Wanga Prick** (`eternal_reward_balance.sp`)
* **Sappers** (`spy_sapper_balance.sp`)
* **Red-Tape Recorder** (`red_tape_balance.sp`)
* **Invis Watch** (`invis_watch_balance.sp`)
* **Dead Ringer** (`dead_ringer_balance.sp`)

---

## Developer & Architecture Reference

### Directory & File Overview

| File / Path | Purpose |
| --- | --- |
| `scripting/balance/*.sp` | Individual weapon/class balance plugins (`<subject>_balance.sp`) |
| `scripting/balance/balance_help.sp` | Powers the `!balance` / `sm_balance` loadout summary command |
| `scripting/balance/balance_jar_resupply.spinc` | Shared cabinet resupply protection for Jarate and Mad Milk |
| `scripting/balance/balance_common.spinc` | Shared utilities for class/weapon checks, ammo clamping, event filtering, healing, and chat formatting |
| `scripting/balance/balance_pushback.spinc` | Shared knockback and slowdown behavior for melee weapons |
| `scripting/balance/balance_attributes.spinc` | Manages item attribute overrides, entity tracking, restoration on unload, and VScript execution |
| `scripting/balance/balance-ammo.games.txt` | Gamedata signatures for ammo limits and player pushback (copied to `gamedata/balance-ammo.txt` during build) |
| `setup-tf2.sh` | Bootstraps SteamCMD, TF2 server, Metamod, and SourceMod from source |
| `compile-sourcemod-tf2.sh` | Configures and compiles x64 SourceMod (refuses to overwrite existing builds) |
| `build-and-start.sh` | Compiles plugins, sets join/RCON password, and launches the server |
| `reload-balance.sh` / `.py` | Compiles plugins and hot-reloads them over RCON |

### Runtime Requirements (Standalone Deployment)

Once compiled (`.smx`), running the plugins requires only a TF2 dedicated server with **Metamod:Source**, **SourceMod** (with SDKTools, SDKHooks, DHooks, and TF2 extensions), the `.smx` files in `addons/sourcemod/plugins/`, and `balance-ammo.txt` in `addons/sourcemod/gamedata/`. Python, Git, Visual Studio, and SourceMod source checkouts are not required on a production server.

### How Primary Ammo Scaling Works

1. **Attribute Stacking:** `stock_melee_balance.sp` multiplies `maxammo primary increased` by `PRIMARY_AMMO_SCALE` (`1.50`). Primary weapons like the Sniper Rifle and Huntsman apply their own `maxammo primary reduced` multipliers, and TF2 natively calculates the combined cap
2. **Next-Frame Clamping:** Lowering max ammo does not automatically remove excess ammo already held. Plugins schedule a next-frame clamp using `BalanceClampPrimaryAmmo` (via `BalanceInitAmmoLimit` in `balance_common.spinc`), which calls TF2's `CTFPlayer::GetMaxAmmo` to trim excess reserve ammo
3. **Shared Ammo Pools:** Because some weapons share ammo pools (e.g., Engineer metal), always verify the weapon's ammo type before applying clamps

### Coding Standards for New Plugins

* **Constants & Clarity:** Define tunable numbers as named constants at the top of `<subject>_balance.sp`. Explicitly list affected classes, weapons, reskins, and active/equipped conditions
* **Chat Reporting:** Implement `BalanceOnLoadoutItem` or `BalanceOnLoadoutClass` so `balance_help.sp` can report changes in `[Balance]` chat. Derive displayed percentages directly from your constants (`BalanceFormatPercentChange`) and avoid spamming messages on timers or frames
* **Attribute Ownership & Cleanup:** Prefer native TF2 attributes via `balance_attributes.spinc` (`BalanceSetAttribute`, `BalanceApplyAttributeMultiplier`, `BalanceDisableAttribute`). Track entities by reference, clean up and restore attributes on plugin unload/map change, and prevent bonuses from persisting on dropped items
* **Testing:** A clean `spcomp64.exe` compile does not validate gamedata signatures or embedded VScript (Squirrel). Always test weapon switching, resupply cabinets, ammo pickups, and live plugin reloads in-game while monitoring SourceMod logs
