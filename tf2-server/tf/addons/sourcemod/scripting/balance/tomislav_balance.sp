#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define TOMISLAV_INDEX 424
#define FIRE_ATTRIBUTE "fire rate penalty"
#define FIRE_DELAY_SCALE 1.25

public Plugin myinfo =
{
    name = "Tomislav Balance",
    author = "TF2 balance mod",
    description = "Increase the Tomislav's firing speed penalty to 25%",
    version = "1.0"
};

ArrayList g_Tomislavs;

public void OnPluginStart()
{
    g_Tomislavs = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Tomislavs.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Tomislavs.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Tomislavs.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, FIRE_ATTRIBUTE, "fire");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsTomislav(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_minigun")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == TOMISLAV_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Heavy) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsTomislav(weapon))
        return;
    BalancePruneEntityRefs(g_Tomislavs);

    int reference = EntIndexToEntRef(weapon);
    if (g_Tomislavs.FindValue(reference) == -1)
        g_Tomislavs.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, FIRE_ATTRIBUTE, "fire"))
        return;

    BalanceSetAttribute(weapon, FIRE_ATTRIBUTE, "fire", FIRE_DELAY_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Heavy) && IsTomislav(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Tomislav: 25%% slower firing speed.");
}
