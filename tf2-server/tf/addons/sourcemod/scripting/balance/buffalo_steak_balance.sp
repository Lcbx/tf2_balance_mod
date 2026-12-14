#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define BUFFALO_STEAK_INDEX 311
#define VULNERABILITY_ATTRIBUTE "energy buff dmg taken multiplier"

public Plugin myinfo =
{
    name = "Buffalo Steak Balance",
    author = "TF2 balance mod",
    description = "Remove the Buffalo Steak's damage vulnerability",
    version = "1.0"
};

ArrayList g_Steaks;

public void OnPluginStart()
{
    g_Steaks = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Steaks.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Steaks.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Steaks.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, VULNERABILITY_ATTRIBUTE, "vulnerability");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsBuffaloSteak(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_lunchbox")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == BUFFALO_STEAK_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Heavy) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsBuffaloSteak(weapon))
        return;
    BalancePruneEntityRefs(g_Steaks);

    int reference = EntIndexToEntRef(weapon);
    if (g_Steaks.FindValue(reference) == -1)
        g_Steaks.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, VULNERABILITY_ATTRIBUTE, "vulnerability"))
        return;
    BalanceSetAttribute(weapon, VULNERABILITY_ATTRIBUTE, "vulnerability", 1.0);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Heavy) && IsBuffaloSteak(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Buffalo Steak Sandvich: no damage vulnerability.");
}
