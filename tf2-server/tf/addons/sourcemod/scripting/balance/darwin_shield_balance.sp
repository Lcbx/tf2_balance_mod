#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define DARWIN_INDEX 231
#define FLINCH_ATTRIBUTE "aiming no flinch"
#define AFTERBURN_ATTRIBUTE "afterburn immunity"
#define FIRE_ATTRIBUTE "dmg taken from fire reduced"

public Plugin myinfo =
{
    name = "Darwin's Danger Shield Balance",
    author = "TF2 balance mod",
    description = "Replace fire protection with aiming flinch immunity",
    version = "1.0"
};

ArrayList g_Wearables;

public void OnPluginStart()
{
    g_Wearables = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Wearables.Clear();
}

bool RestoreWearable(int wearable)
{
    bool flinch = BalanceRestoreAttribute(wearable, FLINCH_ATTRIBUTE, "flinch");
    bool afterburn = BalanceRestoreAttribute(wearable, AFTERBURN_ATTRIBUTE, "afterburn");
    bool fire = BalanceRestoreAttribute(wearable, FIRE_ATTRIBUTE, "fire");
    return flinch && afterburn && fire;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Wearables.Length; i++)
    {
        int wearable = EntRefToEntIndex(g_Wearables.Get(i));
        if (wearable != INVALID_ENT_REFERENCE && IsValidEntity(wearable))
            RestoreWearable(wearable);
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
            || !HasEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex"))
            continue;
        int definition = GetEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex");
        if (definition != DARWIN_INDEX)
            continue;
        BalancePruneEntityRefs(g_Wearables);

        int reference = EntIndexToEntRef(wearable);
        if (g_Wearables.FindValue(reference) == -1)
            g_Wearables.Push(reference);
        else if (!RestoreWearable(wearable))
            continue;

        BalanceSetAttribute(wearable, FLINCH_ATTRIBUTE, "flinch", 1.0);
        BalanceSetAttribute(wearable, AFTERBURN_ATTRIBUTE, "afterburn", 0.0);
        BalanceSetAttribute(wearable, FIRE_ATTRIBUTE, "fire", 1.0);
    }
}

public void BalanceOnLoadoutItem(int client, int wearable)
{
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsValidEntity(wearable)
        || !HasEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex"))
        return;
    int definition = GetEntProp(wearable, Prop_Send, "m_iItemDefinitionIndex");
    if (definition == DARWIN_INDEX)
        PrintToChat(client, "\x04[Balance]\x01 Darwin's Danger Shield: no flinch while aiming with a fully charged sniper rifle; no fire resistance or afterburn immunity.");
}
