#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define FISTS_OF_STEEL_INDEX 331
#define OVERHEAL_ATTRIBUTE "patient overheal penalty"
#define OVERHEAL_SCALE 0.0

public Plugin myinfo =
{
    name = "Fists of Steel Balance",
    author = "TF2 balance mod",
    description = "Remove maximum overheal while carrying the Fists of Steel",
    version = "1.0"
};

ArrayList g_Fists;

public void OnPluginStart()
{
    g_Fists = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Fists.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Fists.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Fists.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, OVERHEAL_ATTRIBUTE, "overheal");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsFistsOfSteel(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_fists")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == FISTS_OF_STEEL_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Heavy) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!IsFistsOfSteel(weapon))
        return;
    BalancePruneEntityRefs(g_Fists);

    int reference = EntIndexToEntRef(weapon);
    if (g_Fists.FindValue(reference) == -1)
        g_Fists.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, OVERHEAL_ATTRIBUTE, "overheal"))
        return;

    BalanceSetAttribute(weapon, OVERHEAL_ATTRIBUTE, "overheal", OVERHEAL_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Heavy) && IsFistsOfSteel(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Fists of Steel: -100% maximum overheal on wearer.");
}
