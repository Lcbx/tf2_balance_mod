#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <tf2_stocks>
#include "balance_common.spinc"

#define CABER_INDEX 307
#define MIN_CABER_DAMAGE 100

public Plugin myinfo =
{
    name = "Caber Balance",
    author = "TF2 balance mod",
    description = "Undetonated Caber direct hit damage scales with current health",
    version = "1.0"
};

int g_DirectVictim[MAXPLAYERS + 1];
int g_DirectTick[MAXPLAYERS + 1];

public void OnPluginStart()
{
    HookEvent("player_death", OnPlayerDeath, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            OnClientPutInServer(client);

    int entity = -1;
    while ((entity = FindEntityByClassname(entity, "obj_*")) != -1)
        SDKHook(entity, SDKHook_OnTakeDamage, OnTakeDamage);
}

public void OnPlayerDeath(Event event, const char[] name, bool dontBroadcast)
{
    int attacker = BalanceKillAttacker(event);
    if (!BalanceIsClass(attacker, TFClass_DemoMan)
        || event.GetInt("weapon_def_index") == CABER_INDEX
        || event.GetInt("weaponid") == view_as<int>(TF_WEAPON_STICKBOMB))
        return;

    int caber = GetPlayerWeaponSlot(attacker, TFWeaponSlot_Melee);
    if (!IsCaber(caber))
        return;

    SetEntProp(caber, Prop_Send, "m_bBroken", 0);
    SetEntProp(caber, Prop_Send, "m_iDetonated", 0);
}

public void OnClientPutInServer(int client)
{
    g_DirectVictim[client] = INVALID_ENT_REFERENCE;
    g_DirectTick[client] = -1;
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrContains(classname, "obj_") == 0)
        SDKHook(entity, SDKHook_OnTakeDamage, OnTakeDamage);
}

bool IsCaber(int weapon)
{
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return false;
    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));
    return StrEqual(classname, "tf_weapon_stickbomb")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == CABER_INDEX;
}

public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage,
    int &damageType, int &weapon, float damageForce[3], float damagePosition[3])
{
    if (attacker <= 0 || attacker > MaxClients || !IsClientInGame(attacker)
        || TF2_GetPlayerClass(attacker) != TFClass_DemoMan || !IsPlayerAlive(attacker)
        || inflictor != attacker || !IsCaber(weapon) || damage <= 0.0)
        return Plugin_Continue;

    // The explosion follows the melee hit in the same tick. The direct target
    // receives the health-based melee damage only; splash and self-damage stay normal.
    if ((damageType & DMG_BLAST) != 0)
    {
        if (victim != attacker && g_DirectTick[attacker] == GetGameTickCount()
            && g_DirectVictim[attacker] == EntIndexToEntRef(victim))
            return Plugin_Handled;
        return Plugin_Continue;
    }
    // Smack applies the direct hit before setting m_iDetonated, so only an
    // intact Caber should replace its melee damage and track the blast target.
    if (victim == attacker || GetEntProp(weapon, Prop_Send, "m_iDetonated") != 0)
        return Plugin_Continue;

    g_DirectVictim[attacker] = EntIndexToEntRef(victim);
    g_DirectTick[attacker] = GetGameTickCount();
    int health = GetClientHealth(attacker);
    damage = float(health > MIN_CABER_DAMAGE ? health : MIN_CABER_DAMAGE);
    return Plugin_Changed;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (client > 0 && client <= MaxClients && IsClientInGame(client)
        && TF2_GetPlayerClass(client) == TFClass_DemoMan && IsCaber(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Ullapool Caber: explosive direct hit base damage equals your current health (minimum %d); non-Caber kills restore the explosion.", MIN_CABER_DAMAGE);
}
