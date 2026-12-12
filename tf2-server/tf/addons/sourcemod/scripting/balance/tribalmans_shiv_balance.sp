#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include <sdktools>
#include "balance_common.spinc"

#define SHIV_INDEX 171
#define SPEED_ATTRIBUTE "speed_boost_on_hit"
#define SPEED_DURATION 3.0

public Plugin myinfo =
{
    name = "Tribalman's Shiv Balance",
    author = "TF2 balance mod",
    description = "Give the Tribalman's Shiv a speed boost on hit",
    version = "1.0"
};

ArrayList g_Shivs;

public void OnPluginStart()
{
    g_Shivs = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Shivs.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Shivs.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Shivs.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsShiv(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_club")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SHIV_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, 2);
    if (!IsShiv(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    if (g_Shivs.FindValue(reference) == -1)
        g_Shivs.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, SPEED_ATTRIBUTE, "speed"))
        return;
    BalanceSetAttribute(weapon, SPEED_ATTRIBUTE, "speed", SPEED_DURATION);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Sniper) && IsShiv(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Tribalman's Shiv: gain a speed boost for %.0f seconds on hitting an enemy player.", SPEED_DURATION);
}
