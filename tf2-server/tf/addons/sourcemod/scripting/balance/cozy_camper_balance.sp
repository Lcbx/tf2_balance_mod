#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define CAMPER_INDEX 642
#define FLINCH_ATTRIBUTE "aiming no flinch"

public Plugin myinfo =
{
    name = "Cozy Camper Balance",
    author = "TF2 balance mod",
    description = "Remove aiming flinch immunity from the Cozy Camper",
    version = "1.0"
};

ArrayList g_Campers;

public void OnPluginStart()
{
    g_Campers = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Campers.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Campers.Length; i++)
    {
        int wearable = EntRefToEntIndex(g_Campers.Get(i));
        if (wearable != INVALID_ENT_REFERENCE && IsValidEntity(wearable))
            BalanceRestoreAttribute(wearable, FLINCH_ATTRIBUTE, "flinch");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;

    int wearable = -1;
    while ((wearable = FindEntityByClassname(wearable, "tf_wearable*")) != -1)
    {
        if (GetEntPropEnt(wearable, Prop_Send, "m_hOwnerEntity") != client
            || !HasEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex")
            || GetEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex") != CAMPER_INDEX)
            continue;

        BalancePruneEntityRefs(g_Campers);
        int reference = EntIndexToEntRef(wearable);
        int index = g_Campers.FindValue(reference);
        if (index != -1)
        {
            if (!BalanceRestoreAttribute(wearable, FLINCH_ATTRIBUTE, "flinch"))
                continue;
            g_Campers.Erase(index);
        }
        if (BalanceSetAttribute(wearable, FLINCH_ATTRIBUTE, "flinch", 0.0))
            g_Campers.Push(reference);
    }
}

public void BalanceOnLoadoutItem(int client, int wearable)
{
    if (BalanceIsClass(client, TFClass_Sniper) && IsValidEntity(wearable)
        && HasEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex") == CAMPER_INDEX)
        PrintToChat(client, "\x04[Balance]\x01 Cozy Camper: no longer prevents flinching while aiming with a fully charged sniper rifle.");
}
