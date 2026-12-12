#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <tf2_stocks>
#include "balance_attributes.spinc"

#define RAZORBACK_INDEX 57
#define HEALTH_PENALTY 40
#define HEALTH_ATTRIBUTE "max health additive penalty"

public Plugin myinfo =
{
    name = "Razorback Balance",
    author = "TF2 balance mod",
    description = "The Razorback reduces maximum health",
    version = "1.0"
};

ArrayList g_Razorbacks;
int g_LastRazorback[MAXPLAYERS + 1];

public void OnPluginStart()
{
    g_Razorbacks = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    HookEvent("player_spawn", OnPlayerSpawn, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
    {
        g_LastRazorback[client] = INVALID_ENT_REFERENCE;
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
    }
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Razorbacks.Clear();
    for (int client = 1; client <= MaxClients; client++)
        g_LastRazorback[client] = INVALID_ENT_REFERENCE;
}

public void OnClientDisconnect(int client)
{
    g_LastRazorback[client] = INVALID_ENT_REFERENCE;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Razorbacks.Length; i++)
    {
        int wearable = EntRefToEntIndex(g_Razorbacks.Get(i));
        if (wearable != INVALID_ENT_REFERENCE && IsValidEntity(wearable))
            BalanceRestoreAttribute(wearable, HEALTH_ATTRIBUTE, "health");
    }
    BalanceAttributesShutdown();
}

public void OnPlayerSpawn(Event event, const char[] name, bool dontBroadcast)
{
    int client = GetClientOfUserId(event.GetInt("userid"));
    if (client > 0)
        g_LastRazorback[client] = INVALID_ENT_REFERENCE;
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!client || !IsClientInGame(client) || !IsPlayerAlive(client)
        || TF2_GetPlayerClass(client) != TFClass_Sniper)
        return;

    int wearable = -1;
    while ((wearable = FindEntityByClassname(wearable, "tf_wearable_razorback")) != -1)
    {
        if (GetEntPropEnt(wearable, Prop_Send, "m_hOwnerEntity") != client
            || GetEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex") != RAZORBACK_INDEX)
            continue;

        int reference = EntIndexToEntRef(wearable);
        int index = g_Razorbacks.FindValue(reference);
        if (index != -1 && !BalanceRestoreAttribute(wearable, HEALTH_ATTRIBUTE, "health"))
            return;
        if (!BalanceSetAttribute(wearable, HEALTH_ATTRIBUTE, "health", float(-HEALTH_PENALTY)))
            return;
        if (index == -1)
            g_Razorbacks.Push(reference);

        // Clamp only when first equipping the penalty, not on resupply.
        if (g_LastRazorback[client] == INVALID_ENT_REFERENCE)
        {
            char code[384];
            Format(code, sizeof(code),
                "local p=EntIndexToHScript(%d);if(p!=null){local max=p.GetMaxHealth();if(p.GetHealth()>max)p.SetHealth(max);self.__KeyValueFromString(\"targetname\",\"balance_attribute_ok\");}",
                client);
            if (!BalanceAttributesRun(code))
                LogError("Could not clamp health after applying the Razorback penalty to client %d", client);
        }

        g_LastRazorback[client] = reference;
        return;
    }
    g_LastRazorback[client] = INVALID_ENT_REFERENCE;
}

public void BalanceOnLoadoutItem(int client, int wearable)
{
    if (TF2_GetPlayerClass(client) == TFClass_Sniper && IsValidEntity(wearable)
        && HasEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex") == RAZORBACK_INDEX)
        PrintToChat(client, "\x04[Balance]\x01 Razorback: -%d maximum health.", HEALTH_PENALTY);
}
