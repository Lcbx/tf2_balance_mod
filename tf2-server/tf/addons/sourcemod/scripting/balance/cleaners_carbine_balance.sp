#pragma semicolon 1
#pragma newdecls required

#include <sourcemod>
#include "balance_common.spinc"

#define CARBINE_INDEX 751
#define CHARGE_ATTRIBUTE "minicrit_boost_charge_rate"
#define BOOST_ATTRIBUTE "minicrit_boost_when_charged"
#define CRIT_ATTRIBUTE "minicrits become crits"
#define FIRE_ATTRIBUTE "fire rate penalty"
#define FIRE_DELAY_SCALE 1.35

public Plugin myinfo =
{
    name = "Cleaner's Carbine Balance",
    author = "TF2 balance mod",
    description = "Replace CRIKEY with mini-crit conversion and increase firing delay",
    version = "1.0"
};

ArrayList g_Carbines;

public void OnPluginStart()
{
    g_Carbines = new ArrayList();
    HookEvent("post_inventory_application", OnInventoryApplied, EventHookMode_Post);
    for (int client = 1; client <= MaxClients; client++)
        if (IsClientInGame(client))
            RequestFrame(ApplyToClient, GetClientUserId(client));
}

public void OnMapStart()
{
    BalanceAttributesOnMapStart();
    g_Carbines.Clear();
}

bool RestoreCarbine(int weapon)
{
    bool charge = BalanceRestoreAttribute(weapon, CHARGE_ATTRIBUTE, "charge");
    bool boost = BalanceRestoreAttribute(weapon, BOOST_ATTRIBUTE, "boost");
    bool crit = BalanceRestoreAttribute(weapon, CRIT_ATTRIBUTE, "crit");
    bool fire = BalanceRestoreAttribute(weapon, FIRE_ATTRIBUTE, "fire");
    return charge && boost && crit && fire;
}

public void OnPluginEnd()
{
    for (int i = 0; i < g_Carbines.Length; i++)
    {
        int weapon = EntRefToEntIndex(g_Carbines.Get(i));
        if (weapon != INVALID_ENT_REFERENCE && IsValidEntity(weapon))
            RestoreCarbine(weapon);
    }
    BalanceAttributesShutdown();
}

public void OnInventoryApplied(Event event, const char[] name, bool dontBroadcast)
{
    RequestFrame(ApplyToClient, event.GetInt("userid"));
}

bool IsCarbine(int weapon)
{
    char classname[64];
    return BalanceWeaponClassname(weapon, classname, sizeof(classname))
        && StrEqual(classname, "tf_weapon_charged_smg")
        && HasEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex")
        && GetEntProp(weapon, Prop_Send, "m_iItemDefinitionIndex") == CARBINE_INDEX;
}

public void ApplyToClient(any userid)
{
    int client = GetClientOfUserId(userid);
    if (!BalanceIsClass(client, TFClass_Sniper) || !IsPlayerAlive(client))
        return;
    int weapon = GetPlayerWeaponSlot(client, TFWeaponSlot_Secondary);
    if (!IsCarbine(weapon))
        return;
    BalancePruneEntityRefs(g_Carbines);

    int reference = EntIndexToEntRef(weapon);
    if (g_Carbines.FindValue(reference) == -1)
        g_Carbines.Push(reference);
    else if (!RestoreCarbine(weapon))
        return;

    BalanceSetAttribute(weapon, CHARGE_ATTRIBUTE, "charge", 0.0);
    BalanceSetAttribute(weapon, BOOST_ATTRIBUTE, "boost", 0.0);
    BalanceSetAttribute(weapon, CRIT_ATTRIBUTE, "crit", 1.0);
    BalanceSetAttribute(weapon, FIRE_ATTRIBUTE, "fire", FIRE_DELAY_SCALE);
}

public void BalanceOnLoadoutItem(int client, int weapon)
{
    if (BalanceIsClass(client, TFClass_Sniper) && IsCarbine(weapon))
    {
        char delay[24];
        BalanceFormatPercentChange(delay, sizeof(delay), FIRE_DELAY_SCALE);
        PrintToChat(client, "\x04[Balance]\x01 Cleaner's Carbine: no CRIKEY boost; crits whenever it would mini-crit; %s firing delay.", delay);
    }
}
