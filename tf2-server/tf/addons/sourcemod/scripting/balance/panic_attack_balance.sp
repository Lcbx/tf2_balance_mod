#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define PANIC_ATTACK_INDEX 1153
#define CONSECUTIVE_ATTRIBUTE "mult_spread_scales_consecutive"
#define SPREAD_ATTRIBUTE "spread penalty"
#define SPREAD_SCALE 1.10

public Plugin myinfo =
{
    name = "Panic Attack Balance",
    author = "TF2 balance mod",
    description = "Replace increasing spread with a fixed accuracy penalty",
    version = "1.0"
};

ArrayList g_PanicAttacks;

public void OnPluginStart()
{
    g_PanicAttacks = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_PanicAttacks.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_PanicAttacks.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_PanicAttacks.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
        {
            BalanceRestoreAttribute(weapon, CONSECUTIVE_ATTRIBUTE, "consecutive");
            BalanceRestoreAttribute(weapon, SPREAD_ATTRIBUTE, "spread");
        }
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsPanicAttack(int weapon)
{
    return weapon > MaxClients && IsValidEntity(weapon)
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == PANIC_ATTACK_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (client <= 0 || !IsClientInGame(client) || !IsPlayerAlive(client))
        return;

    TFClassType class = TF2_GetPlayerClass(client);
    if (class != TFClass_Soldier && class != TFClass_Pyro
        && class != TFClass_Heavy && class != TFClass_Engineer)
        return;

    int slot = class == TFClass_Engineer ? TFWeaponSlot_Primary : TFWeaponSlot_Secondary;
    int weapon = GetPlayerWeaponSlot(client, slot);
    if (!IsPanicAttack(weapon))
        return;
    BalancePruneEntityRefs(g_PanicAttacks);

    int reference = EntIndexToEntRef(weapon);
    if (g_PanicAttacks.FindValue(reference) == -1)
        g_PanicAttacks.Push(reference);
    else
    {
        bool restoredConsecutive = BalanceRestoreAttribute(weapon, CONSECUTIVE_ATTRIBUTE, "consecutive");
        bool restoredSpread = BalanceRestoreAttribute(weapon, SPREAD_ATTRIBUTE, "spread");
        if (!restoredConsecutive || !restoredSpread)
            return;
    }

    // The consecutive-shot attribute is additive; zero disables its spread scaling.
    BalanceSetAttribute(weapon, CONSECUTIVE_ATTRIBUTE, "consecutive", 0.0);
    BalanceSetAttribute(weapon, SPREAD_ATTRIBUTE, "spread", SPREAD_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (IsPanicAttack(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Panic Attack: 10%% less accurate; no consecutive-shot spread increase.");
}
