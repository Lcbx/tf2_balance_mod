#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define BACK_SCATTER_INDEX 1103
#define SPREAD_ATTRIBUTE "spread penalty"
#define SPREAD_SCALE 1.0

public Plugin myinfo =
{
    name = "Back Scatter Balance",
    author = "TF2 balance mod",
    description = "Remove the Back Scatter's accuracy penalty",
    version = "1.0"
};

ArrayList g_BackScatters;

public void OnPluginStart()
{
    g_BackScatters = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_BackScatters.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_BackScatters.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_BackScatters.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, SPREAD_ATTRIBUTE, "spread");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsBackScatter(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_scattergun")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == BACK_SCATTER_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsBackScatter(weapon))
        return;
    BalancePruneEntityRefs(g_BackScatters);

    int reference = EntIndexToEntRef(weapon);
    if (g_BackScatters.FindValue(reference) == -1)
        g_BackScatters.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, SPREAD_ATTRIBUTE, "spread"))
        return;

    BalanceSetAttribute(weapon, SPREAD_ATTRIBUTE, "spread", SPREAD_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsBackScatter(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Back Scatter: no accuracy penalty.");
}
