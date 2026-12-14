#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define DEGREASER_INDEX 215
#define AIRBLAST_COST_ATTRIBUTE "airblast cost increased"
#define AIRBLAST_COST_SCALE 1.0

public Plugin myinfo =
{
    name = "Degreaser Balance",
    author = "TF2 balance mod",
    description = "Remove the Degreaser's airblast ammo cost penalty",
    version = "1.0"
};

ArrayList g_Degreasers;

public void OnPluginStart()
{
    g_Degreasers = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Degreasers.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Degreasers.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Degreasers.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, AIRBLAST_COST_ATTRIBUTE, "airblast_cost");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsDegreaser(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_flamethrower")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == DEGREASER_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Pyro) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsDegreaser(weapon))
        return;
    BalancePruneEntityRefs(g_Degreasers);

    int reference = EntIndexToEntRef(weapon);
    if (g_Degreasers.FindValue(reference) == -1)
        g_Degreasers.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, AIRBLAST_COST_ATTRIBUTE, "airblast_cost"))
        return;

    BalanceSetAttribute(weapon, AIRBLAST_COST_ATTRIBUTE, "airblast_cost", AIRBLAST_COST_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Pyro) && IsDegreaser(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Degreaser: no extra airblast ammo cost.");
}
