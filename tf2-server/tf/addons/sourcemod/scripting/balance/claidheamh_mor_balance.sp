#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define CLAIDHEAMH_MOR_INDEX 327
#define VULNERABILITY_ATTRIBUTE "mult_dmgtaken_active"

public Plugin myinfo =
{
    name = "Claidheamh Mor Balance",
    author = "TF2 balance mod",
    description = "Remove the Claidheamh Mor's damage vulnerability",
    version = "1.0"
};

ArrayList g_Swords;

public void OnPluginStart()
{
    g_Swords = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Swords.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Swords.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Swords.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, VULNERABILITY_ATTRIBUTE, "vulnerability");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsClaidheamhMor(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_sword")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == CLAIDHEAMH_MOR_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_DemoMan) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!IsClaidheamhMor(weapon))
        return;
    BalancePruneEntityRefs(g_Swords);

    int reference = EntIndexToEntRef(weapon);
    if (g_Swords.FindValue(reference) == -1)
        g_Swords.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, VULNERABILITY_ATTRIBUTE, "vulnerability"))
        return;

    BalanceSetAttribute(weapon, VULNERABILITY_ATTRIBUTE, "vulnerability", 1.0);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_DemoMan) && IsClaidheamhMor(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Claidheamh Mor: no damage vulnerability while active.");
}
