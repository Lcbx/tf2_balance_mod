#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define ETERNAL_REWARD_INDEX 225
#define WANGA_PRICK_INDEX 574
#define CLOAK_DRAIN_ATTRIBUTE "mult cloak meter consume rate"

public Plugin myinfo =
{
    name = "Your Eternal Reward Balance",
    author = "TF2 balance mod",
    description = "Remove the increased cloak drain rate",
    version = "1.0"
};

ArrayList g_Knives;

public void OnPluginStart()
{
    g_Knives = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Knives.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Knives.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Knives.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, CLOAK_DRAIN_ATTRIBUTE, "cloak_drain");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsEternalReward(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname)) || !StrEqual(classname, "tf_weapon_knife"))
        return false;
    int index = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return index == ETERNAL_REWARD_INDEX || index == WANGA_PRICK_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Spy) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, 2);
    if (!IsEternalReward(weapon))
        return;
    BalancePruneEntityRefs(g_Knives);

    int reference = EntIndexToEntRef(weapon);
    if (g_Knives.FindValue(reference) == -1)
        g_Knives.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, CLOAK_DRAIN_ATTRIBUTE, "cloak_drain"))
        return;
    BalanceSetAttribute(weapon, CLOAK_DRAIN_ATTRIBUTE, "cloak_drain", 1.0);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Spy) && IsEternalReward(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Your Eternal Reward: no increased cloak drain rate.");
}
