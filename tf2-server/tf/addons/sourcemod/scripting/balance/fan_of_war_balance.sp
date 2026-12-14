#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define FAN_INDEX 355
#define SWORD_ATTRIBUTE "is_a_sword"
#define SWORD_REACH 72.0
#define FIRE_ATTRIBUTE "fire rate penalty"
#define FIRE_DELAY_SCALE 1.30

public Plugin myinfo =
{
    name = "Fan O'War Balance",
    author = "TF2 balance mod",
    description = "Give the Fan O'War sword reach and a slower swing",
    version = "1.0"
};

ArrayList g_Fans;

public void OnPluginStart()
{
    g_Fans = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Fans.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Fans.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Fans.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
        {
            RestoreFan(weapon);
        }
    }
    BalanceAttributesShutdown();
}

bool RestoreFan(int weapon)
{
    bool swordRestored = BalanceRestoreAttribute(weapon, SWORD_ATTRIBUTE, "sword");
    bool fireRestored = BalanceRestoreAttribute(weapon, FIRE_ATTRIBUTE, "fire");
    return swordRestored && fireRestored;
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsFan(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_bat")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == FAN_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Scout) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Melee);
    if (!IsFan(weapon))
        return;
    BalancePruneEntityRefs(g_Fans);

    int reference = EntIndexToEntRef(weapon);
    if (g_Fans.FindValue(reference) == -1)
        g_Fans.Push(reference);
    else if (!RestoreFan(weapon))
        return;

    BalanceSetAttribute(weapon, SWORD_ATTRIBUTE, "sword", SWORD_REACH);
    BalanceSetAttribute(weapon, FIRE_ATTRIBUTE, "fire", FIRE_DELAY_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsFan(weapon))
    {
        char delay[24];
        BalanceFormatPercentChange(delay, sizeof(delay), FIRE_DELAY_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Fan O'War: sword melee range; %s swing delay.", delay);
    }
}
