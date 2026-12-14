#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"
#include "balance_pushback.spinc"

#define SHIV_INDEX 171
#define PUSH_UPWARD 0.1
#define SCORCH_SLOW_DURATION 0.5

public Plugin myinfo =
{
    name = "Tribalman's Shiv Balance",
    author = "TF2 balance mod",
    description = "Give the Tribalman's Shiv knockback on hit",
    version = "1.0"
};

public void OnPluginStart()
{
    BalanceInitPushback();

    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            OnClientPutInServer(client);
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
}

public void OnPluginEnd()
{
    BalanceAttributesShutdown();
}

public void OnClientPutInServer(int client)
{
    SDKHook(client, SDKHook_OnTakeDamagePost, OnTakeDamagePost);
}

bool IsShiv(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_club")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SHIV_INDEX;
}

public void OnTakeDamagePost(int victim, int attacker, int inflictor, float damage,
    int damageType, int weapon, const float damageForce[3], const float damagePosition[3])
{
    if (inflictor != attacker || damage <= 0.0 || (damageType & DMG_CLUB) == 0
        || victim <= 0 || victim > MaxClients || !IsClientInGame(victim) || !IsPlayerAlive(victim)
        || attacker <= 0 || attacker > MaxClients || !IsClientInGame(attacker)
        || !IsPlayerAlive(attacker) || victim == attacker || GetClientTeam(victim) == GetClientTeam(attacker)
        || !BalanceIsClass(attacker, TFClass_Sniper) || !IsShiv(weapon))
        return;
    BalancePushEnemy(victim, attacker, PUSH_UPWARD, SCORCH_SLOW_DURATION);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Sniper) && IsShiv(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Tribalman's Shiv: melee hits knock enemies away and briefly slow them.");
}
