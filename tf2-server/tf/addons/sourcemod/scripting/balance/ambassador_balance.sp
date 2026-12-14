#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdkhooks>
#include "balance_common.spinc"

#define MIN_CRIT_DAMAGE 70.0

public Plugin myinfo =
{
    name = "Ambassador Balance",
    author = "TF2 balance mod",
    description = "Set a minimum for Ambassador critical damage",
    version = "1.0"
};

ArrayList g_DamageCritStack[MAXPLAYERS + 1];

public void OnPluginStart()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        g_DamageCritStack[client] = new ArrayList();
        if (IsClientInGame(client))
            HookClient(client);
    }
}

public void OnClientPutInServer(int client)
{
    g_DamageCritStack[client].Clear();
    HookClient(client);
}

void HookClient(int client)
{
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
    SDKHook(client, SDKHook_OnTakeDamagePost, OnTakeDamagePost);
    SDKHook(client, SDKHook_OnTakeDamageAlive, OnTakeDamageAlive);
}

bool IsAmbassador(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_revolver"))
        return false;
    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return item == 61 || item == 1006;
}

public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damageType)
{
    // The game adds DMG_CRIT to mini-crits during damage calculation too.
    // Capture the original flag so mini-crits do not get the full-crit floor.
    g_DamageCritStack[victim].Push((damageType & DMG_CRIT) != 0);
    return Plugin_Continue;
}

public void OnTakeDamagePost(int victim, int attacker, int inflictor, float damage, int damageType)
{
    int length = g_DamageCritStack[victim].Length;
    if (length > 0)
        g_DamageCritStack[victim].Erase(length - 1);
}

public Action OnTakeDamageAlive(int victim, int &attacker, int &inflictor, float &damage,
    int &damageType, int &weapon, float damageForce[3], float damagePosition[3])
{
    int length = g_DamageCritStack[victim].Length;
    if (length == 0 || !g_DamageCritStack[victim].Get(length - 1)
        || !(damageType & DMG_CRIT) || damage <= 0.0 || damage >= MIN_CRIT_DAMAGE
        || !IsAmbassador(weapon))
        return Plugin_Continue;

    // Falloff and the crit multiplier have already been applied; the game's
    // resistance and invulnerability rules still run after this hook.
    damage = MIN_CRIT_DAMAGE;
    return Plugin_Changed;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Spy) && IsAmbassador(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Ambassador: critical damage falls off with distance, to a minimum of 70 before resistance.");
}
