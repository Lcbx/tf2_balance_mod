#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include <sdkhooks>
#include <tf2_stocks>
#include "balance_common.spinc"

#define FRAGMENT_INDEX 348
// At zero health, the damage multiplier approaches 1.0 plus this bonus. Unlike the
// Equalizer, the Fragment does not receive a new full-health damage penalty.
#define MAX_MISSING_HEALTH_DAMAGE_BONUS 0.5
#define SPEED_ATTRIBUTE "move speed bonus"

public Plugin myinfo =
{
    name = "Volcano Fragment Balance",
    author = "TF2 balance mod",
    description = "Missing health increases Fragment damage and movement speed",
    version = "1.0"
};

int g_SpeedTier[MAXPLAYERS + 1];
float g_RetryAfter[MAXPLAYERS + 1];

public void OnPluginStart()
{
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            OnClientPutInServer(client);
    int entity = -1;
    while ((entity = FindEntityByClassname(entity, "obj_*")) != -1)
        SDKHook(entity, SDKHook_OnTakeDamage, OnTakeDamage);
    CreateTimer(0.1, UpdateSpeeds, _, TIMER_REPEAT);
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    for (int client = 1; client <= MaxClients; client++)
    {
        g_SpeedTier[client] = -1;
        g_RetryAfter[client] = 0.0;
    }
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            SetSpeedTier(client, 0);
    BalanceAttributesShutdown();
}

public void OnClientPutInServer(int client)
{
    g_SpeedTier[client] = -1;
    g_RetryAfter[client] = 0.0;
    SDKHook(client, SDKHook_OnTakeDamage, OnTakeDamage);
}

public void OnEntityCreated(int entity, const char[] classname)
{
    if (StrContains(classname, "obj_") == 0)
        SDKHook(entity, SDKHook_OnTakeDamage, OnTakeDamage);
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client && IsClientInGame(client))
    {
        // Respawn can clear custom attributes independently of plugin state.
        g_SpeedTier[client] = -1;
        g_RetryAfter[client] = 0.0;
    }
}

bool IsFragment(int weapon)
{
    if (weapon <= MaxClients || !IsValidEntity(weapon))
        return false;
    char classname[64];
    GetEntityClassname(weapon, classname, sizeof(classname));
    return StrEqual(classname, "tf_weapon_fireaxe")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == FRAGMENT_INDEX;
}

float HealthFraction(int client)
{
    int resource = GetPlayerResourceEntity();
    int maxHealth = resource > 0 ? GetEntProp(resource, Prop_Send, "m_iMaxHealth", _, client) : 0;
    if (maxHealth <= 0)
        return 1.0;
    float fraction = float(GetClientHealth(client)) / float(maxHealth);
    if (fraction < 0.0) return 0.0;
    if (fraction > 1.0) return 1.0;
    return fraction;
}

int SpeedTier(float health)
{
    if (health > 0.8) return 0;
    if (health > 0.6) return 1;
    if (health > 0.4) return 2;
    if (health > 0.2) return 3;
    return 4;
}

float SpeedMultiplier(int tier)
{
    switch (tier)
    {
        case 1: return 1.15;
        case 2: return 1.25;
        case 3: return 1.3;
        case 4: return 1.4;
    }
    return 1.0;
}

public Action OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage,
    int &damageType, int &weapon, float damageForce[3], float damagePosition[3])
{
    // Afterburn also uses the player as inflictor, so exclude burn damage.
    if (attacker <= 0 || attacker > MaxClients || !IsClientInGame(attacker)
        || !IsPlayerAlive(attacker) || TF2_GetPlayerClass(attacker) != TFClass_Pyro
        || inflictor != attacker || (damageType & DMG_BURN) != 0
        || !IsFragment(weapon) || damage <= 0.0)
        return Plugin_Continue;
    damage *= 1.0 + MAX_MISSING_HEALTH_DAMAGE_BONUS * (1.0 - HealthFraction(attacker));
    return Plugin_Changed;
}

public Action UpdateSpeeds(Handle timer)
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (!IsClientInGame(client) || GetGameTime() < g_RetryAfter[client])
            continue;
        int tier = 0;
        if (IsPlayerAlive(client) && TF2_GetPlayerClass(client) == TFClass_Pyro
            && IsFragment(GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon")))
            tier = SpeedTier(HealthFraction(client));
        if (tier != g_SpeedTier[client])
        {
            if (SetSpeedTier(client, tier))
            {
                g_SpeedTier[client] = tier;
                g_RetryAfter[client] = 0.0;
            }
            else
                g_RetryAfter[client] = GetGameTime() + 5.0;
        }
    }
    return Plugin_Continue;
}

// Keep the speed attribute on the player, never on a droppable weapon. Verify
// ownership so another plugin's custom move speed bonus is not overwritten.
bool SetSpeedTier(int client, int tier)
{
    float value = SpeedMultiplier(tier);
    char code[1100];
    Format(code, sizeof(code),
        "local p=EntIndexToHScript(%d);if(p!=null){p.ValidateScriptScope();local s=p.GetScriptScope();local k=\"balance_volcano_speed\";local a=\"%s\";local v=p.GetCustomAttribute(a,-999.0);if((k in s && (v==s[k] || v==-999.0)) || (!(k in s) && v==-999.0)){if(%d){p.AddCustomAttribute(a,%.8f,-1.0);if(p.GetCustomAttribute(a,-999.0)==%.8f){s[k]<-%.8f;self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}else{if(k in s){if(v==s[k])p.RemoveCustomAttribute(a);delete s[k];}self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}}}",
        client, SPEED_ATTRIBUTE, tier, value, value, value);
    if (BalanceAttributesRun(code))
        return true;
    LogError("Could not update Volcano Fragment speed for client %d; the custom attribute may be in use", client);
    return false;
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (TF2_GetPlayerClass(client) == TFClass_Pyro && IsFragment(weapon))
    {
        char damage[24], speed[24];
        BalanceFormatPercentChange(damage, sizeof(damage), 1.0 + MAX_MISSING_HEALTH_DAMAGE_BONUS);
        BalanceFormatPercentChange(speed, sizeof(speed), SpeedMultiplier(4));
        PrintToChat(client, "\x04[Balance]\x01 Volcano Fragment: missing health increases melee damage (up to %s) and movement speed (up to %s while held).", damage, speed);
    }
}
