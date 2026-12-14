#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define FAN_INDEX 355
#define DAMAGE_ATTRIBUTE "damage penalty"
#define DAMAGE_SCALE 0.75
#define MINICRIT_ATTRIBUTE "minicrits become crits"

public Plugin myinfo =
{
    name = "Fan O'War Balance",
    author = "TF2 balance mod",
    description = "Reduce the Fan O'War's damage penalty and remove mini-crit conversion",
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
            BalanceRestoreAttribute(weapon, DAMAGE_ATTRIBUTE, "damage");
            BalanceRestoreDisabledAttribute(weapon, MINICRIT_ATTRIBUTE, "minicrit");
        }
    }
    BalanceAttributesShutdown();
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
    else
    {
        bool damageRestored = BalanceRestoreAttribute(weapon, DAMAGE_ATTRIBUTE, "damage");
        bool minicritRestored = BalanceRestoreDisabledAttribute(weapon, MINICRIT_ATTRIBUTE, "minicrit");
        if (!damageRestored || !minicritRestored)
            return;
    }

    BalanceSetAttribute(weapon, DAMAGE_ATTRIBUTE, "damage", DAMAGE_SCALE);
    BalanceDisableAttribute(weapon, MINICRIT_ATTRIBUTE, "minicrit");
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Scout) && IsFan(weapon))
    {
        char damage[24];
        BalanceFormatPercentChange(damage, sizeof(damage), DAMAGE_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Fan O'War: %s damage; mini-crits no longer become critical hits.", damage);
    }
}
