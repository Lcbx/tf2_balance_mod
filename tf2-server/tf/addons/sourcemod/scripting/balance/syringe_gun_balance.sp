#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include "balance_common.spinc"

// Time spent continuously holstered before a magazine is reloaded.
#define HOLSTER_RELOAD_TIME 1.3
#define RELOAD_CHECK_INTERVAL 0.1
#define SCRIPT_RETRY_DELAY 5.0
#define SYRINGE_SPEED_SCALE 1.4
#define SYRINGE_HEAL 6

public Plugin myinfo =
{
    name = "Syringe Gun Balance",
    author = "TF2 balance mod",
    description = "Faster syringes heal allies; syringe guns reload while holstered",
    version = "1.0"
};

int g_Weapon[MAXPLAYERS + 1];
float g_ReloadAt[MAXPLAYERS + 1];
int g_LastClip[MAXPLAYERS + 1];
int g_LastReserve[MAXPLAYERS + 1];
ArrayList g_PendingSyringes;

public void OnPluginStart()
{
    g_PendingSyringes = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    AddTempEntHook("EffectDispatch", OnEffectDispatch);
    CreateTimer(RELOAD_CHECK_INTERVAL, CheckReloads, _, TIMER_REPEAT);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
        {
            OnClientPutInServer(client);
            RequestFrame(RefreshInventory, GetClientUserId(client));
        }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_PendingSyringes.Clear();
    for (int client = 1; client <= MaxClients; client++)
        g_Weapon[client] = INVALID_ENT_REFERENCE;
}

public void OnPluginEnd()
{
    BalanceAttributesShutdown();
}

public void OnClientPutInServer(int client)
{
    g_Weapon[client] = INVALID_ENT_REFERENCE;
    SDKHook(client, SDKHook_WeaponSwitchPost, OnWeaponSwitchPost);
}

public void OnClientDisconnect(int client)
{
    g_Weapon[client] = INVALID_ENT_REFERENCE;
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(RefreshInventory, event.GetInt("userid"));
}

bool IsSyringeGun(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_syringegun_medic");
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "tf_projectile_syringe"))
    {
        SDKHook(entity, SDKHook_SpawnPost, OnSyringeSpawned);
        SDKHook(entity, SDKHook_Touch, OnSyringeTouch);
    }
}

public void OnSyringeSpawned(int entity)
{
    // The launcher and velocity are assigned after the projectile spawns.
    // TF2 can call Spawn twice for the same syringe; schedule only one boost.
    int reference = EntIndexToEntRef(entity);
    if (g_PendingSyringes.FindValue(reference) == -1)
    {
        g_PendingSyringes.Push(reference);
        RequestFrame(BoostSyringe, reference);
    }
}

public void BoostSyringe(any reference)
{
    int pending = g_PendingSyringes.FindValue(reference);
    if (pending != -1)
        g_PendingSyringes.Erase(pending);
    int syringe = EntRefToEntIndex(reference);
    if (syringe == INVALID_ENT_REFERENCE || !HasEntProp(syringe, Prop_Send, "m_hLauncher")
        || !IsSyringeGun(GetEntPropEnt(syringe, Prop_Send, "m_hLauncher")))
        return;
    float velocity[3];
    GetEntPropVector(syringe, Prop_Data, "m_vecAbsVelocity", velocity);
    ScaleVector(velocity, SYRINGE_SPEED_SCALE);
    TeleportEntity(syringe, NULL_VECTOR, NULL_VECTOR, velocity);
}

// Scale the server-dispatched visual for recipients. The shooter's predicted
// client-side effect does not pass through this hook and still uses stock speed.
public Action OnEffectDispatch(const char[] name, const int[] clients, int count, float delay)
{
    int table = FindStringTable("EffectDispatch");
    if (table == INVALID_STRING_TABLE || !TE_IsValidProp("m_iEffectName")
        || !TE_IsValidProp("m_vStart[0]") || !TE_IsValidProp("m_vStart[1]")
        || !TE_IsValidProp("m_vStart[2]"))
        return Plugin_Continue;
    int effect = TE_ReadNum("m_iEffectName");
    if (effect < 0 || effect >= GetStringTableNumStrings(table))
        return Plugin_Continue;
    char effectName[64];
    ReadStringTable(table, effect, effectName, sizeof(effectName));
    if (!StrEqual(effectName, "ClientProjectile_Syringe"))
        return Plugin_Continue;
    TE_WriteFloat("m_vStart[0]", TE_ReadFloat("m_vStart[0]") * SYRINGE_SPEED_SCALE);
    TE_WriteFloat("m_vStart[1]", TE_ReadFloat("m_vStart[1]") * SYRINGE_SPEED_SCALE);
    TE_WriteFloat("m_vStart[2]", TE_ReadFloat("m_vStart[2]") * SYRINGE_SPEED_SCALE);
    return Plugin_Continue;
}

public Action OnSyringeTouch(int syringe, int target)
{
    if (target < 1 || target > MaxClients || !IsClientInGame(target) || !IsPlayerAlive(target)
        || !HasEntProp(syringe, Prop_Send, "m_hLauncher"))
        return Plugin_Continue;
    int owner = GetEntPropEnt(syringe, Prop_Send, "m_hOwnerEntity");
    int weapon = GetEntPropEnt(syringe, Prop_Send, "m_hLauncher");
    if (owner < 1 || owner > MaxClients || owner == target || !IsClientInGame(owner)
        || GetClientTeam(owner) != GetClientTeam(target) || !IsSyringeGun(weapon))
        return Plugin_Continue;

    BalanceHealClient(target, SYRINGE_HEAL);
    RemoveEntity(syringe);
    return Plugin_Handled;
}

public void RefreshInventory(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client))
        return;
    g_Weapon[client] = INVALID_ENT_REFERENCE;
    if (IsPlayerAlive(client))
        UpdateHolsteredWeapon(client, GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon"));
}

public void OnWeaponSwitchPost(int client, int weapon)
{
    UpdateHolsteredWeapon(client, weapon);
}

void UpdateHolsteredWeapon(int client, int active)
{
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!BalanceIsClass(client, TFClass_Medic) || !IsPlayerAlive(client)
        || !IsSyringeGun(weapon) || weapon == active)
    {
        g_Weapon[client] = INVALID_ENT_REFERENCE;
        return;
    }

    int reference = EntIndexToEntRef(weapon);
    if (g_Weapon[client] != reference)
    {
        g_Weapon[client] = reference;
        g_ReloadAt[client] = GetGameTime() + HOLSTER_RELOAD_TIME;
        g_LastClip[client] = -1;
        g_LastReserve[client] = -1;
    }
}

// Use the game's calculated maximum, including item attributes and MvM upgrades.
int GetMaximumClip(int weapon)
{
    int script = EntRefToEntIndex(g_BalanceAttributeScriptRef);
    if (script == INVALID_ENT_REFERENCE || !IsValidEntity(script))
    {
        script = CreateEntityByName("logic_script");
        if (script == -1 || !DispatchSpawn(script))
            return -1;
        g_BalanceAttributeScriptRef = EntIndexToEntRef(script);
    }
    char code[256];
    Format(code, sizeof(code),
        "local w=EntIndexToHScript(%d);if(w!=null) self.__KeyValueFromString(\"targetname\",format(\"clip_%%d\",w.GetMaxClip1()));", weapon);
    DispatchKeyValue(script, "targetname", "clip_error");
    SetVariantString(code);
    if (!AcceptEntityInput(script, "RunScriptCode"))
        return -1;
    char result[32];
    GetEntPropString(script, Prop_Data, "m_iName", result, sizeof(result));
    if (strncmp(result, "clip_", 5) != 0 || result[5] < '0' || result[5] > '9')
        return -1;
    return StringToInt(result[5]);
}

public Action CheckReloads(Handle timer)
{
    float now = GetGameTime();
    for (int client = 1; client <= MaxClients; client++)
    {
        int weapon = EntRefToEntIndex(g_Weapon[client]);
        if (weapon == INVALID_ENT_REFERENCE || now < g_ReloadAt[client])
            continue;
        if (!IsClientInGame(client) || !IsPlayerAlive(client)
            || !BalanceIsClass(client, TFClass_Medic) || !IsSyringeGun(weapon)
            || GetPlayerWeaponSlot(client, TFWeaponSlot_Primary) != weapon
            || GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") == weapon)
        {
            g_Weapon[client] = INVALID_ENT_REFERENCE;
            continue;
        }

        int ammoType = GetEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType");
        if (ammoType < 0 || ammoType >= GetEntPropArraySize(client, Prop_Send, "m_iAmmo"))
            continue;
        int clip = GetEntProp(weapon, Prop_Send, "m_iClip1");
        int reserve = GetEntProp(client, Prop_Send, "m_iAmmo", _, ammoType);
        if (clip < 0 || reserve <= 0 || (clip == g_LastClip[client] && reserve == g_LastReserve[client]))
            continue;

        int maximum = GetMaximumClip(weapon);
        if (maximum < 0)
        {
            LogError("Could not read maximum clip for syringe gun %d", weapon);
            g_ReloadAt[client] = now + SCRIPT_RETRY_DELAY;
            continue;
        }
        int amount = maximum - clip;
        if (amount > reserve)
            amount = reserve;
        if (amount > 0)
        {
            clip += amount;
            reserve -= amount;
            SetEntProp(weapon, Prop_Send, "m_iClip1", clip);
            SetEntProp(client, Prop_Send, "m_iAmmo", reserve, _, ammoType);
        }
        g_LastClip[client] = clip;
        g_LastReserve[client] = reserve;
    }
    return Plugin_Continue;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Medic) && IsSyringeGun(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Syringe guns: +40%% projectile speed; heal allies for %d; reload after %.1f seconds holstered.", SYRINGE_HEAL, HOLSTER_RELOAD_TIME);
}
