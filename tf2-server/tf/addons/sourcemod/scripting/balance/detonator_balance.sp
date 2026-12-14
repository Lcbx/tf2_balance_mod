#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define DETONATOR_INDEX 351
#define SELF_DAMAGE_ATTRIBUTE "blast dmg to self increased"
#define BURN_TIME_ATTRIBUTE "weapon burn time reduced"
#define BURN_TIME_SCALE 0.50

public Plugin myinfo =
{
    name = "Detonator Balance",
    author = "TF2 balance mod",
    description = "Remove increased self damage and reduce afterburn duration",
    version = "1.0"
};

ArrayList g_Detonators;

public void OnPluginStart()
{
    g_Detonators = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Detonators.Clear();
}

bool RestoreDetonator(int weapon)
{
    bool selfDamage = BalanceRestoreAttribute(weapon, SELF_DAMAGE_ATTRIBUTE, "self_damage");
    bool burnTime = BalanceRestoreAttribute(weapon, BURN_TIME_ATTRIBUTE, "burn_time");
    return selfDamage && burnTime;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Detonators.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Detonators.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestoreDetonator(weapon);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsDetonator(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_flaregun")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == DETONATOR_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Pyro) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsDetonator(weapon))
        return;
    BalancePruneEntityRefs(g_Detonators);

    int reference = EntIndexToEntRef(weapon);
    if (g_Detonators.FindValue(reference) == -1)
        g_Detonators.Push(reference);
    else if (!RestoreDetonator(weapon))
        return;

    // Replace the built-in 1.5 multiplier with the neutral value.
    BalanceSetAttribute(weapon, SELF_DAMAGE_ATTRIBUTE, "self_damage", 1.0);
    BalanceApplyAttributeMultiplier(weapon, BURN_TIME_ATTRIBUTE, "burn_time", BURN_TIME_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Pyro) && IsDetonator(weapon))
    {
        char burnTime[24];
        BalanceFormatPercentChange(burnTime, sizeof(burnTime), BURN_TIME_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Detonator: increased self damage removed; %s afterburn duration.", burnTime);
    }
}
