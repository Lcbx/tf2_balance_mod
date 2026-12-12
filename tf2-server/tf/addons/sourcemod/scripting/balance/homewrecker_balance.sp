#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define AMMO_SCALE 0.70
#define RESISTANCE_SCALE 0.6
#define SENTRY_DAMAGE_SCALE 0.5
#define AMMO_ATTRIBUTE "maxammo primary reduced"
#define SAPPER_ATTRIBUTE "damage applies to sappers"
#define SENTRY_ATTRIBUTE "SET BONUS: dmg from sentry reduced"
#define FORCE_ATTRIBUTE "damage force reduction"
#define RETRY_DELAY 5.0

public Plugin myinfo =
{
    name = "Homewrecker Balance",
    author = "TF2 balance mod",
    description = "Change ammo, sapper removal and active resistances",
    version = "1.0"
};

int g_WeaponRef[MAXPLAYERS + 1];
bool g_Resistance[MAXPLAYERS + 1];
bool g_ResistanceTracked[MAXPLAYERS + 1];
float g_ResistanceRetry[MAXPLAYERS + 1];

public void OnPluginStart()
{
    BalanceInitAmmoLimit();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        g_WeaponRef[client] = INVALID_ENT_REFERENCE;
        if (IsClientInGame(client))
        {
            SDKHook(client, SDKHook_WeaponSwitchPost, OnWeaponSwitch);
            SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
            RequestFrame(ApplyToClient, GetClientUserId(client));
        }
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    for (int client = 1; client <= MaxClients; client++)
    {
        g_WeaponRef[client] = INVALID_ENT_REFERENCE;
        g_Resistance[client] = false;
        g_ResistanceTracked[client] = false;
        g_ResistanceRetry[client] = 0.0;
    }
}

public void OnClientPutInServer(int client)
{
    g_WeaponRef[client] = INVALID_ENT_REFERENCE;
    g_Resistance[client] = false;
    g_ResistanceTracked[client] = false;
    g_ResistanceRetry[client] = 0.0;
    SDKHook(client, SDKHook_WeaponSwitchPost, OnWeaponSwitch);
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
}

bool IsHomewrecker(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_fireaxe"))
        return false;
    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return item == 153 || item == 466;
}

bool RestoreResistance(int client, int weapon)
{
    if (!g_ResistanceTracked[client])
        return true;
    bool sentry = BalanceRestoreAttribute(weapon, SENTRY_ATTRIBUTE, "sentry");
    bool force = BalanceRestoreAttribute(weapon, FORCE_ATTRIBUTE, "force");
    g_Resistance[client] = false;
    g_ResistanceTracked[client] = !sentry || !force;
    return !g_ResistanceTracked[client];
}

void RestoreClient(int client)
{
    int weapon = EntRefToEntIndex(g_WeaponRef[client]);
    if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
    {
        RestoreResistance(client, weapon);
        BalanceRestoreDisabledAttribute(weapon, SAPPER_ATTRIBUTE, "sapper");
        BalanceRestoreAttribute(weapon, AMMO_ATTRIBUTE, "ammo");
    }
    g_WeaponRef[client] = INVALID_ENT_REFERENCE;
    g_Resistance[client] = false;
    g_ResistanceTracked[client] = false;
    g_ResistanceRetry[client] = 0.0;
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        RestoreClient(client);
        BalanceClampPrimaryAmmo(client);
    }
    BalanceAttributesShutdown();
}

public void OnClientDisconnect(int client)
{
    RestoreClient(client);
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void ClampAmmo(any userid)
{
    BalanceClampPrimaryAmmo(GetClientOfUserId(userid));
}

void UpdateResistance(int client, int activeWeapon)
{
    int weapon = EntRefToEntIndex(g_WeaponRef[client]);
    if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
        return;
    bool active = activeWeapon == weapon;
    if ((active && g_Resistance[client]) || (!active && !g_ResistanceTracked[client]))
        return;
    if (GetGameTime() < g_ResistanceRetry[client])
        return;
    if (g_ResistanceTracked[client] && !RestoreResistance(client, weapon))
    {
        g_ResistanceRetry[client] = GetGameTime() + RETRY_DELAY;
        return;
    }
    if (!active)
        return;

    // Track first so partial application can be rolled back on failure.
    g_ResistanceTracked[client] = true;
    if (!BalanceApplyAttributeMultiplier(weapon, SENTRY_ATTRIBUTE, "sentry", SENTRY_DAMAGE_SCALE)
        || !BalanceApplyAttributeMultiplier(weapon, FORCE_ATTRIBUTE, "force", RESISTANCE_SCALE))
    {
        RestoreResistance(client, weapon);
        g_ResistanceRetry[client] = GetGameTime() + RETRY_DELAY;
        return;
    }
    g_Resistance[client] = true;
    g_ResistanceRetry[client] = 0.0;
}

public void OnWeaponSwitch(int client, int weapon)
{
    UpdateResistance(client, GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon"));
}

public void OnGameFrame()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (IsClientInGame(client) && g_WeaponRef[client] != INVALID_ENT_REFERENCE)
            UpdateResistance(client, GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon"));
    }
}

public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damageType)
{
    if (!g_Resistance[victim] || damage <= 0.0
        || !BalanceIsClass(victim, TFClass_Pyro) || !IsPlayerAlive(victim)
        || inflictor <= MaxClients || !IsValidEntity(inflictor))
        return Plugin_Continue;
    int weapon = EntRefToEntIndex(g_WeaponRef[victim]);
    if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon)
        || GetEntPropEnt(victim, Prop_Send, "m_hActiveWeapon") != weapon)
        return Plugin_Continue;
    char classname[64];
    GetEntityClassname(inflictor, classname, sizeof(classname));
    // TF2's sentry resistance attribute handles bullets; rockets are separate inflictors.
    if (!StrEqual(classname, "tf_projectile_sentryrocket"))
        return Plugin_Continue;
    damage *= SENTRY_DAMAGE_SCALE;
    return Plugin_Changed;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client))
        return;
    RestoreClient(client);
    RequestFrame(ClampAmmo, userid);
    if (!BalanceIsClass(client, TFClass_Pyro) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!IsHomewrecker(weapon))
        return;

    g_WeaponRef[client] = EntIndexToEntRef(weapon);
    if (!BalanceDisableAttribute(weapon, SAPPER_ATTRIBUTE, "sapper")
        || !BalanceApplyAttributeMultiplier(weapon, AMMO_ATTRIBUTE, "ammo", AMMO_SCALE))
    {
        RestoreClient(client);
        return;
    }
    UpdateResistance(client, GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon"));
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Pyro) && IsHomewrecker(weapon))
    {
        char ammo[24], sentry[24], knockback[24];
        BalanceFormatPercentChange(ammo, sizeof(ammo), AMMO_SCALE);
        BalanceFormatPercentChange(sentry, sizeof(sentry), SENTRY_DAMAGE_SCALE);
        BalanceFormatPercentChange(knockback, sizeof(knockback), RESISTANCE_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Homewrecker: %s primary ammo; no sapper removal; %s sentry damage taken and %s knockback while active.", ammo, sentry, knockback);
    }
}
