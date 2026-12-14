#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define AIR_STRIKE_INDEX 1104
#define SELF_DAMAGE_SCALE 0.70
#define SELF_DAMAGE_ATTRIBUTE "rocket jump damage reduction"

public Plugin myinfo =
{
    name = "Air Strike Balance",
    author = "TF2 balance mod",
    description = "Reduce Air Strike rocket-jump self damage by 30 percent",
    version = "1.0"
};

ArrayList g_AirStrikes;

public void OnPluginStart()
{
    g_AirStrikes = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_AirStrikes.Clear();
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_AirStrikes.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_AirStrikes.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            BalanceRestoreAttribute(weapon, SELF_DAMAGE_ATTRIBUTE, "self_damage");
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsAirStrike(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_rocketlauncher_airstrike")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == AIR_STRIKE_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Soldier) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Primary);
    if (!IsAirStrike(weapon))
        return;
    BalancePruneEntityRefs(g_AirStrikes);

    int reference = EntIndexToEntRef(weapon);
    if (g_AirStrikes.FindValue(reference) == -1)
        g_AirStrikes.Push(reference);
    else if (!BalanceRestoreAttribute(weapon, SELF_DAMAGE_ATTRIBUTE, "self_damage"))
        return;

    BalanceSetAttribute(weapon, SELF_DAMAGE_ATTRIBUTE, "self_damage", SELF_DAMAGE_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Soldier) && IsAirStrike(weapon))
    {
        char damage[24];
        BalanceFormatPercentChange(damage, sizeof(damage), SELF_DAMAGE_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Air Strike: %s rocket-jump self damage.", damage);
    }
}
