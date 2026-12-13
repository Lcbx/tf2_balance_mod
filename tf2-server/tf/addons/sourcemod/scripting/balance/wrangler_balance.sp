#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define HEALTH_PER_SECOND 8
#define NORMAL_SHIELD_LEVEL 1
#define STOCK_SHIELD_DAMAGE 0.33
#define WRANGLER_SHIELD_DAMAGE 0.65
#define SENTRY_DAMAGE_SCALE 0.50

public Plugin myinfo =
{
    name = "Wrangler Balance",
    author = "TF2 balance mod",
    description = "Adjust the Wrangler shield and drain health while active",
    version = "1.0"
};

float g_NextDrain[MAXPLAYERS + 1];

public void OnPluginStart()
{
    int sentry = -1;
    while ((sentry = FindEntityByClassname(sentry, "obj_sentrygun")) != -1)
        SDKHook(sentry, SDKHook_OnTakeDamage, OnSentryDamage);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            SDKHook(client, SDKHook_OnTakeDamage, OnPlayerDamage);
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    for (int client = 1; client <= MaxClients; client++)
        g_NextDrain[client] = 0.0;
}

public void OnPluginEnd()
{
    BalanceAttributesShutdown();
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrEqual(classname, "obj_sentrygun"))
        SDKHook(entity, SDKHook_OnTakeDamage, OnSentryDamage);
}

// VScript reads both static and runtime attributes, including integer-backed ones.
bool ShieldBlocksWeapon(int weapon)
{
    if (weapon <= MaxClients || !IsValidEntity(weapon)
        || !HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex"))
        return true;

    char code[256];
    Format(code, sizeof(code),
        "local w=EntIndexToHScript(%d);if(w!=null && w.GetAttribute(\"dmg pierces resists absorbs\",0.0)==0.0)self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");",
        weapon);
    return BalanceAttributesRun(code);
}

public Action OnSentryDamage(int sentry, int &attacker, int &inflictor, float &damage,
    int &damageType, int &weapon, float damageForce[3], float damagePosition[3])
{
    // TF2 applies its own 0.33 shield multiplier after this hook. Leave other
    // shield levels, disabled shields and resistance-piercing attacks alone.
    if (GetEntProp(sentry, Prop_Send, "m_nShieldLevel") != NORMAL_SHIELD_LEVEL
        || GetEntProp(sentry, Prop_Send, "m_bHasSapper")
        || GetEntProp(sentry, Prop_Send, "m_bPlasmaDisable")
        || !ShieldBlocksWeapon(weapon))
        return Plugin_Continue;

    damage *= WRANGLER_SHIELD_DAMAGE / STOCK_SHIELD_DAMAGE;
    return Plugin_Changed;
}

public void OnClientDisconnect(int client)
{
    g_NextDrain[client] = 0.0;
}

public void OnClientPutInServer(int client)
{
    SDKHook(client, SDKHook_OnTakeDamage, OnPlayerDamage);
}

bool IsWrangler(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_laser_pointer");
}

public Action OnPlayerDamage(int victim, int &attacker, int &inflictor, float &damage, int &damageType)
{
    if (damage <= 0.0 || !BalanceIsClass(victim, TFClass_Engineer) || !IsPlayerAlive(victim)
        || !IsWrangler(GetEntPropEnt(victim, Prop_Send, "m_hActiveWeapon"))
        || inflictor <= MaxClients || !IsValidEntity(inflictor))
        return Plugin_Continue;

    char classname[64];
    GetEntityClassname(inflictor, classname, sizeof(classname));
    if (!StrEqual(classname, "obj_sentrygun") && !StrEqual(classname, "tf_projectile_sentryrocket"))
        return Plugin_Continue;

    damage *= SENTRY_DAMAGE_SCALE;
    return Plugin_Changed;
}

public void OnGameFrame()
{
    float now = GetGameTime();
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!BalanceIsClass(client, TFClass_Engineer) || !IsPlayerAlive(client)
            || !IsWrangler(GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon")))
        {
            g_NextDrain[client] = 0.0;
            continue;
        }

        if (g_NextDrain[client] == 0.0)
            g_NextDrain[client] = now + 1.0;
        else if (now >= g_NextDrain[client])
        {
            int health = GetClientHealth(client);
            if (health > 1)
                SetEntityHealth(client, health > HEALTH_PER_SECOND ? health - HEALTH_PER_SECOND : 1);
            g_NextDrain[client] = now + 1.0;
        }
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Engineer) && IsWrangler(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Wrangler: 35%% sentry shield resistance; 50%% resistance to sentry damage while active; loses %d health per second while active (minimum 1 health).", HEALTH_PER_SECOND);
}
