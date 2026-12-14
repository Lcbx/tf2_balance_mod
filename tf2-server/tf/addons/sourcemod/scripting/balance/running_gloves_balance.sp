#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define HEALTH_DRAIN_ATTRIBUTE "mod_maxhealth_drain_rate"
#define MARK_ATTRIBUTE "self mark for death"

public Plugin myinfo =
{
    name = "Running Gloves Balance",
    author = "TF2 balance mod",
    description = "Replace running gloves' maximum health drain with self mark for death",
    version = "1.0"
};

ArrayList g_Gloves;

public void OnPluginStart()
{
    g_Gloves = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Gloves.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Gloves.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Gloves.Get(i));
        if (weapon == INVALID_ENT_REFERENCE || !IsValidEntity(weapon))
            continue;
        BalanceRestoreAttribute(weapon, HEALTH_DRAIN_ATTRIBUTE, "health_drain");
        BalanceRestoreAttribute(weapon, MARK_ATTRIBUTE, "self_mark");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsRunningGloves(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_fists"))
        return false;
    int index = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    // GRU, Eviction Notice, Festive GRU and Bread Bite.
    return index == 239 || index == 426 || index == 1084 || index == 1100;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Heavy) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, 2);
    if (!IsRunningGloves(weapon))
        return;
    BalancePruneEntityRefs(g_Gloves);

    int reference = EntIndexToEntRef(weapon);
    if (g_Gloves.FindValue(reference) == -1)
        g_Gloves.Push(reference);
    else
    {
        bool restoredDrain = BalanceRestoreAttribute(weapon, HEALTH_DRAIN_ATTRIBUTE, "health_drain");
        bool restoredMark = BalanceRestoreAttribute(weapon, MARK_ATTRIBUTE, "self_mark");
        if (!restoredDrain || !restoredMark)
            return;
    }
    BalanceSetAttribute(weapon, HEALTH_DRAIN_ATTRIBUTE, "health_drain", 0.0);
    BalanceSetAttribute(weapon, MARK_ATTRIBUTE, "self_mark", 1.0);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Heavy) && IsRunningGloves(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Running gloves: no maximum health drain; marked for death while active and briefly after switching.");
}
