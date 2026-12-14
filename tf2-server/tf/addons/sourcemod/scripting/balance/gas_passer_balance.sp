#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define GAS_PASSER_INDEX 1180
#define RECHARGE_SECONDS 20.0
#define RECHARGE_ATTRIBUTE "item_meter_charge_rate"

public Plugin myinfo =
{
    name = "Gas Passer Balance",
    author = "TF2 balance mod",
    description = "Reduce the Gas Passer's passive recharge time to 20 seconds",
    version = "1.0"
};

ArrayList g_GasPassers;

public void OnPluginStart()
{
    g_GasPassers = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_GasPassers.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_GasPassers.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_GasPassers.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, RECHARGE_ATTRIBUTE, "recharge");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsGasPasser(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_jar_gas")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == GAS_PASSER_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Pyro) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsGasPasser(weapon))
        return;
    BalancePruneEntityRefs(g_GasPassers);

    int reference = EntIndexToEntRef(weapon);
    if (g_GasPassers.FindValue(reference) == -1)
        g_GasPassers.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, RECHARGE_ATTRIBUTE, "recharge"))
        return;

    BalanceSetAttribute(weapon, RECHARGE_ATTRIBUTE, "recharge", RECHARGE_SECONDS);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Pyro) && IsGasPasser(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Gas Passer: %.0f-second passive recharge.", RECHARGE_SECONDS);
}
