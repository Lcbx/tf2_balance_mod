#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define SHORT_CIRCUIT_INDEX 528
#define METAL_AMMO_INDEX 3
#define METAL_LIMIT 65
#define METAL_SCALE (65.0 / 200.0)
#define METAL_ATTRIBUTE "maxammo metal reduced"

public Plugin myinfo =
{
    name = "Short Circuit Balance",
    author = "TF2 balance mod",
    description = "The Short Circuit reduces maximum metal",
    version = "1.0"
};

ArrayList g_ShortCircuits;

public void OnPluginStart()
{
    g_ShortCircuits = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    BalanceHookConnectedClients();
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_ShortCircuits.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_ShortCircuits.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_ShortCircuits.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, METAL_ATTRIBUTE, "metal");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsShortCircuit(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_mechanical_arm")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == SHORT_CIRCUIT_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Engineer) || !IsPlayerAlive(client))
        return;

    int weapon = GetPlayerWeaponSlot(client, 1);
    if (!IsShortCircuit(weapon))
        return;

    int reference = EntIndexToEntRef(weapon);
    if (g_ShortCircuits.FindValue(reference) == -1)
        g_ShortCircuits.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, METAL_ATTRIBUTE, "metal"))
        return;

    if (BalanceApplyAttributeMultiplier(weapon, METAL_ATTRIBUTE, "metal", METAL_SCALE)
        && GetEntProp(client, Prop_Send, "m_iAmmo", _, METAL_AMMO_INDEX) > METAL_LIMIT)
        SetEntProp(client, Prop_Send, "m_iAmmo", METAL_LIMIT, _, METAL_AMMO_INDEX);
}

public void BalanceOnWeaponSwitch(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Engineer) && IsShortCircuit(weapon))
        PrintToChat(client, "\x04[Balance]\x01 Short Circuit: %d maximum metal.", METAL_LIMIT);
}
