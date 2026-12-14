#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <tf2_stocks>
#include "balance_common.spinc"

#define CLOAK_SPEED_SCALE 1.2
#define SPEED_ATTRIBUTE "move speed bonus"

public Plugin myinfo =
{
    name = "Invisibility Watch Balance",
    author = "TF2 balance mod",
    description = "The regular Invisibility Watch increases speed while cloaked",
    version = "1.0"
};

int g_Watch[MAXPLAYERS + 1];
int g_AppliedWatch[MAXPLAYERS + 1];
float g_RetryAfter[MAXPLAYERS + 1];

public void OnPluginStart()
{
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        ResetClient(client);
        if (IsClientInGame(client))
            RequestFrame(RefreshWatch, GetClientUserId(client));
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    for (int client = 1; client <= MaxClients; client++)
        ResetClient(client);
}

public void OnClientPutInServer(int client)
{
    ResetClient(client);
}

public void OnClientDisconnect(int client)
{
    ResetClient(client);
}

public void OnPluginEnd()
{
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RemoveBonus(client);
    BalanceAttributesShutdown();
}

void ResetClient(int client)
{
    g_Watch[client] = INVALID_ENT_REFERENCE;
    g_AppliedWatch[client] = INVALID_ENT_REFERENCE;
    g_RetryAfter[client] = 0.0;
}

bool IsStockWatchDefinition(int definition)
{
    // Stock, both Enthusiast's Timepieces, Quackenbirdt and MvM stock watch.
    return definition == 30 || definition == 297 || definition == 1205
        || definition == 947 || definition == 212;
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(RefreshWatch, event.GetInt("userid"));
}

public void RefreshWatch(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client))
        return;
    if (!RemoveBonus(client))
        return;

    g_Watch[client] = INVALID_ENT_REFERENCE;
    if (!IsPlayerAlive(client) || TF2_GetPlayerClass(client) != TFClass_Spy)
        return;

    int watch = -1;
    while ((watch = FindEntityByClassname(watch, "tf_weapon_invis")) != -1)
    {
        if (GetEntPropEnt(watch, Prop_Send, "m_hOwnerEntity") != client)
            continue;
        int definition = GetEntProp(watch, Prop_Send, "m_iItemDefinitionIndex");
        if (!IsStockWatchDefinition(definition))
            return;
        g_Watch[client] = EntIndexToEntRef(watch);
        return;
    }
}

public void BalanceOnLoadoutItem(int client, int watch)
{
    if (TF2_GetPlayerClass(client) != TFClass_Spy || !IsValidEntity(watch)
        || !HasEntProp(watch, Prop_Send, "m_iItemDefinitionIndex"))
        return;
    int definition = GetEntProp(watch, Prop_Send, "m_iItemDefinitionIndex");
    if (IsStockWatchDefinition(definition))
    {
        char speed[24];
        BalanceFormatPercentChange(speed, sizeof(speed), CLOAK_SPEED_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Invisibility Watch: %s movement speed while cloaked.", speed);
    }
}

void AdjustSpeed(int client, float scale)
{
    if (!IsPlayerAlive(client))
        return;
    float speed = GetEntPropFloat(client, Prop_Send, "m_flMaxspeed");
    if (speed > 1.0)
        SetEntPropFloat(client, Prop_Send, "m_flMaxspeed", speed * scale);
}

bool RemoveBonus(int client)
{
    if (g_AppliedWatch[client] == INVALID_ENT_REFERENCE)
        return true;
    int watch = EntRefToEntIndex(g_AppliedWatch[client]);
    if (watch != INVALID_ENT_REFERENCE && IsValidEntity(watch))
    {
        if (!BalanceRestoreAttribute(watch, SPEED_ATTRIBUTE, "cloak_speed"))
            return false;
        AdjustSpeed(client, 1.0 / CLOAK_SPEED_SCALE);
    }
    g_AppliedWatch[client] = INVALID_ENT_REFERENCE;
    return true;
}

public void OnGameFrame()
{
    for (int client = 1; client <= MaxClients; client++)
    {
        if (g_Watch[client] == INVALID_ENT_REFERENCE && g_AppliedWatch[client] == INVALID_ENT_REFERENCE)
            continue;
        if (!IsClientInGame(client))
            continue;
        int watch = EntRefToEntIndex(g_Watch[client]);
        bool active = IsPlayerAlive(client) && TF2_GetPlayerClass(client) == TFClass_Spy
            && watch != INVALID_ENT_REFERENCE && IsValidEntity(watch)
            && GetEntPropEnt(watch, Prop_Send, "m_hOwnerEntity") == client
            && TF2_IsPlayerInCondition(client, TFCond_Cloaked);
        if (active == (g_AppliedWatch[client] != INVALID_ENT_REFERENCE)
            || GetGameTime() < g_RetryAfter[client])
            continue;

        g_RetryAfter[client] = GetGameTime() + 5.0;
        if (active)
        {
            if (!BalanceApplyAttributeMultiplier(watch, SPEED_ATTRIBUTE, "cloak_speed", CLOAK_SPEED_SCALE))
                continue;
            g_AppliedWatch[client] = g_Watch[client];
            AdjustSpeed(client, CLOAK_SPEED_SCALE);
        }
        else if (!RemoveBonus(client))
            continue;
        g_RetryAfter[client] = 0.0;
    }
}
