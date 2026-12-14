#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define SPEED_ATTRIBUTE "move speed penalty"
#define DOUBLE_JUMP_ATTRIBUTE "no double jump"
#define BUILTIN_SPEED_SCALE 0.90
#define NATIVE_FULL_BOOST 1.45
#define RETRY_DELAY 5.0
// Preserve the original full-boost speed after removing the base penalty.
#define TARGET_FULL_BOOST (BUILTIN_SPEED_SCALE * NATIVE_FULL_BOOST)

public Plugin myinfo =
{
    name = "Baby Face's Blaster Balance",
    author = "TF2 balance mod",
    description = "Remove the base speed penalty and disable double jumping",
    version = "1.0"
};

int g_WeaponRef[MAXPLAYERS + 1];
float g_Scale[MAXPLAYERS + 1];
float g_RetryAfter[MAXPLAYERS + 1];

public void OnPluginStart()
{
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    for (int client = 1; client <= MaxClients; client++)
    {
        g_WeaponRef[client] = INVALID_ENT_REFERENCE;
        g_RetryAfter[client] = 0.0;
    }
}

void AdjustSpeed(int client, float multiplier)
{
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client))
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * multiplier);
}

void RestoreClient(int client)
{
    int weapon = EntRefToEntIndex(g_WeaponRef[client]);
    if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
    {
        bool speedRestored = BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed");
        BalanceRestoreAttribute(weapon, DOUBLE_JUMP_ATTRIBUTE, "double_jump");
        if (speedRestored && IsClientInGame(client)
            && GetPlayerWeaponSlot(client, TFWeaponSlot_Primary) == weapon)
            AdjustSpeed(client, BUILTIN_SPEED_SCALE / g_Scale[client]);
    }
    g_WeaponRef[client] = INVALID_ENT_REFERENCE;
    g_RetryAfter[client] = 0.0;
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
        RestoreClient(client);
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

bool IsBabyFace(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_pep_brawler_blaster")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == 772;
}

float SpeedScale(int client)
{
    float hype = GetEntPropFloat(client, Prop_Send, "m_flHypeMeter") / 100.0;
    if (hype < 0.0) hype = 0.0;
    if (hype > 1.0) hype = 1.0;
    return (1.0 + (TARGET_FULL_BOOST - 1.0) * hype)
        / (1.0 + (NATIVE_FULL_BOOST - 1.0) * hype);
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client) || !IsBabyFace(weapon))
    {
        RestoreClient(client);
        return;
    }
    int reference = EntIndexToEntRef(weapon);
    if (g_WeaponRef[client] == reference)
        return;
    RestoreClient(client);
    float scale = SpeedScale(client);
    if (!BalanceSetAttribute(weapon, DOUBLE_JUMP_ATTRIBUTE, "double_jump", 1.0))
        return;
    if (BalanceSetAttribute(weapon, SPEED_ATTRIBUTE, "speed", scale))
    {
        g_WeaponRef[client] = reference;
        g_Scale[client] = scale;
        AdjustSpeed(client, scale / BUILTIN_SPEED_SCALE);
    }
    else
        BalanceRestoreAttribute(weapon, DOUBLE_JUMP_ATTRIBUTE, "double_jump");
}

public void OnGameFrame()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (g_WeaponRef[client] == INVALID_ENT_REFERENCE)
            continue;
        if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client))
            continue;
        int weapon = EntRefToEntIndex(g_WeaponRef[client]);
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon)
            || GetPlayerWeaponSlot(client, TFWeaponSlot_Primary) != weapon)
            continue;
        float scale = SpeedScale(client);
        float previous = g_Scale[client];
        if (FloatAbs(scale - previous) < 0.00001)
            continue;
        if (GetGameTime() < g_RetryAfter[client])
            continue;
        if (!BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed"))
        {
            g_RetryAfter[client] = GetGameTime() + RETRY_DELAY;
            continue;
        }
        if (BalanceSetAttribute(weapon, SPEED_ATTRIBUTE, "speed", scale))
        {
            g_RetryAfter[client] = 0.0;
            g_Scale[client] = scale;
            AdjustSpeed(client, scale / previous);
        }
        else
        {
            BalanceRestoreAttribute(weapon, DOUBLE_JUMP_ATTRIBUTE, "double_jump");
            AdjustSpeed(client, BUILTIN_SPEED_SCALE / previous);
            g_WeaponRef[client] = INVALID_ENT_REFERENCE;
        }
    }
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsBabyFace(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Baby Face's Blaster: double jump disabled; no base speed penalty; original maximum boost speed.");
}
