#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define CLASSIC_INDEX 1098
#define BODYSHOT_ATTRIBUTE "damage penalty on bodyshot"

public Plugin myinfo =
{
    name = "Classic Balance",
    author = "TF2 balance mod",
    description = "Remove the Classic's bodyshot damage penalty",
    version = "1.0"
};

ArrayList g_Classics;

public void OnPluginStart()
{
    g_Classics = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Classics.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Classics.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Classics.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, BODYSHOT_ATTRIBUTE, "bodyshot");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsClassic(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_sniperrifle_classic")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == CLASSIC_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsClassic(weapon))
        return;
    BalancePruneEntityRefs(g_Classics);

    int reference = EntIndexToEntRef(weapon);
    if (g_Classics.FindValue(reference) == -1)
        g_Classics.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, BODYSHOT_ATTRIBUTE, "bodyshot"))
        return;

    BalanceSetAttribute(weapon, BODYSHOT_ATTRIBUTE, "bodyshot", 1.0);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Sniper) && IsClassic(weapon))
        PrintToChat(client, "\x04[Balance]\x01 The Classic: no bodyshot damage penalty.");
}
