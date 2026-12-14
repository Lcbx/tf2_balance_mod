#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define VACCINATOR_INDEX 998
#define UBER_RATE_ATTRIBUTE "ubercharge rate bonus"

public Plugin myinfo =
{
    name = "Vaccinator Balance",
    author = "TF2 balance mod",
    description = "Remove the Vaccinator's UberCharge rate bonus",
    version = "1.0"
};

ArrayList g_Vaccinators;

public void OnPluginStart()
{
    g_Vaccinators = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Vaccinators.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Vaccinators.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Vaccinators.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, UBER_RATE_ATTRIBUTE, "uber_rate");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsVaccinator(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_medigun")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == VACCINATOR_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Medic) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsVaccinator(weapon))
        return;

    BalancePruneEntityRefs(g_Vaccinators);
    int reference = EntIndexToEntRef(weapon);
    int index = g_Vaccinators.FindValue(reference);
    if (index != -1)
    {
        if (!BalanceRestoreAttribute(weapon, UBER_RATE_ATTRIBUTE, "uber_rate"))
            return;
        g_Vaccinators.Erase(index);
    }
    if (BalanceSetAttribute(weapon, UBER_RATE_ATTRIBUTE, "uber_rate", 1.0))
        g_Vaccinators.Push(reference);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Medic) && IsVaccinator(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Vaccinator: no UberCharge rate bonus.");
}
