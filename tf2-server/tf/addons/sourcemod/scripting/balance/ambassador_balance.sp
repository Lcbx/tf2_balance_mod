#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define CRIT_FALLOFF_ATTRIBUTE "crit_dmg_falloff"

public Plugin myinfo =
{
    name = "Ambassador Balance",
    author = "TF2 balance mod",
    description = "Remove the Ambassador's critical damage falloff",
    version = "1.0"
};

ArrayList g_Ambassadors;

public void OnPluginStart()
{
    g_Ambassadors = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Ambassadors.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Ambassadors.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Ambassadors.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreDisabledAttribute(weapon, CRIT_FALLOFF_ATTRIBUTE, "crit_falloff");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsAmbassador(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_revolver"))
        return false;
    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return item == 61 || item == 1006;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Spy) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsAmbassador(weapon))
        return;

    BalancePruneEntityRefs(g_Ambassadors);
    int reference = EntIndexToEntRef(weapon);
    int index = g_Ambassadors.FindValue(reference);
    if (index != -1)
    {
        if (!BalanceRestoreDisabledAttribute(weapon, CRIT_FALLOFF_ATTRIBUTE, "crit_falloff"))
            return;
        g_Ambassadors.Erase(index);
    }
    if (BalanceDisableAttribute(weapon, CRIT_FALLOFF_ATTRIBUTE, "crit_falloff"))
        g_Ambassadors.Push(reference);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Spy) && IsAmbassador(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Ambassador: critical damage no longer falls off with distance.");
}
