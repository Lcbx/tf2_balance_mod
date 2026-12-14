#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define SPEED_ATTRIBUTE "mult_player_movespeed_active"
#define SPY_BASE_SPEED 320.0

public Plugin myinfo =
{
    name = "Spy Sapper Balance",
    author = "TF2 balance mod",
    description = "Remove disguise movement slowdown while holding a sapper",
    version = "1.0"
};

int g_SapperRef[MAXPLAYERS + 1];
float g_Scale[MAXPLAYERS + 1];
float g_RetryAfter[MAXPLAYERS + 1];

public void OnPluginStart()
{
    for (int client = 1; client <= MaxClients; client++)
        ResetTracking(client);
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    for (int client = 1; client <= MaxClients; client++)
        ResetTracking(client);
}

public void OnClientDisconnect(int client)
{
    ResetTracking(client);
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
        RestoreSapper(client);
    BalanceAttributesShutdown();
}

void ResetTracking(int client)
{
    g_SapperRef[client] = INVALID_ENT_REFERENCE;
    g_Scale[client] = 1.0;
    g_RetryAfter[client] = 0.0;
}

bool IsSapper(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && (StrEqual(classname, "tf_weapon_sapper") || StrEqual(classname, "tf_weapon_builder"));
}

// TF2 caps an uncloaked Spy's base speed to the disguised class's base speed.
// Faster disguises already move at Spy speed, so they do not need a bonus.
float DisguiseScale(int client)
{
    if (!TF2_IsPlayerInCondition(client, TFCond_Disguised)
        || TF2_IsPlayerInCondition(client, TFCond_DisguisedAsDispenser)
        || TF2_IsPlayerInCondition(client, TFCond_Cloaked)
        || TF2_IsPlayerInCondition(client, TFCond_Stealthed)
        || TF2_IsPlayerInCondition(client, TFCond_StealthedUserBuffFade))
        return 1.0;

    TFClassType disguise = view_as<TFClassType>(GetEntProp(client, Prop_Send, "m_nDisguiseClass"));
    switch (disguise)
    {
        case TFClass_Soldier: return SPY_BASE_SPEED / 240.0;
        // The Heavy plugin changes Heavy players, not TF2's class data. TF2
        // still calculates a Heavy disguise from the original 230 base speed.
        case TFClass_Heavy: return SPY_BASE_SPEED / 230.0;
        case TFClass_DemoMan: return SPY_BASE_SPEED / 280.0;
        case TFClass_Pyro, TFClass_Engineer, TFClass_Sniper: return SPY_BASE_SPEED / 300.0;
    }
    return 1.0;
}

// Changing a weapon attribute does not itself refresh TF2's cached speed.
void AdjustActiveSpeed(int client, int weapon, float scale)
{
    if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client)
        || GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") != weapon)
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * scale);
}

bool RestoreSapper(int client)
{
    int weapon = EntRefToEntIndex(g_SapperRef[client]);
    if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
    {
        if (!BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "disguise_speed"))
            return false;
        AdjustActiveSpeed(client, weapon, 1.0 / g_Scale[client]);
    }
    ResetTracking(client);
    return true;
}

public void OnGameFrame()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        int weapon = -1;
        float desired = 1.0;
        if (BalanceIsClass(client, TFClass_Spy) && IsPlayerAlive(client))
        {
            float scale = DisguiseScale(client);
            if (scale != 1.0)
            {
                weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
                if (IsSapper(weapon))
                    desired = scale;
            }
        }

        int tracked = EntRefToEntIndex(g_SapperRef[client]);
        if (tracked == weapon && FloatAbs(g_Scale[client] - desired) < 0.0001)
            continue;
        if (g_SapperRef[client] == INVALID_ENT_REFERENCE && desired == 1.0)
            continue;
        if (GetGameTime() < g_RetryAfter[client])
            continue;

        if (!RestoreSapper(client))
        {
            g_RetryAfter[client] = GetGameTime() + 5.0;
            continue;
        }
        if (desired != 1.0)
        {
            if (BalanceApplyAttributeMultiplier(weapon, SPEED_ATTRIBUTE, "disguise_speed", desired))
            {
                g_SapperRef[client] = EntIndexToEntRef(weapon);
                g_Scale[client] = desired;
                AdjustActiveSpeed(client, weapon, desired);
            }
            else
                g_RetryAfter[client] = GetGameTime() + 5.0;
        }
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Spy) && IsSapper(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Sapper: removes disguise speed penalty while active and uncloaked; other speed modifiers still apply.");
}
