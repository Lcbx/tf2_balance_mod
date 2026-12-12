#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define DEPLOY_TIME_SCALE 1.35
#define DEPLOY_ATTRIBUTE "single wep deploy time increased"

public Plugin myinfo =
{
    name = "Crusader's Crossbow Balance",
    author = "TF2 balance mod",
    description = "Increase the Crusader's Crossbow deploy time",
    version = "1.0"
};

ArrayList g_Crossbows;

public void OnPluginStart()
{
    g_Crossbows = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Crossbows.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Crossbows.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Crossbows.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, DEPLOY_ATTRIBUTE, "deploy");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsCrossbow(int weapon)
{
    char classname[64];
    if (!BalanceWeaponClassname(weapon, classname, sizeof(classname))
        || !StrEqual(classname, "tf_weapon_crossbow"))
        return false;
    int item = GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex");
    return item == 305 || item == 1079;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Medic) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsCrossbow(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    int index = g_Crossbows.FindValue(reference);
    if (index != -1 && !BalanceRestoreAttribute(weapon, DEPLOY_ATTRIBUTE, "deploy"))
        return;
    if (!BalanceApplyAttributeMultiplier(weapon, DEPLOY_ATTRIBUTE, "deploy", DEPLOY_TIME_SCALE))
        return;
    if (index == -1)
        g_Crossbows.Push(reference);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Medic) && IsCrossbow(weapon))
    {
        char deploy[24];
        BalanceFormatPercentChange(deploy, sizeof(deploy), DEPLOY_TIME_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Crusader's Crossbow: %s deploy time.", deploy);
    }
}
